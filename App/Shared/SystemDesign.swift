import SwiftUI

/// A full mobile system design answer, section by section.
struct DesignWalkthrough: Identifiable, Hashable {
  struct Section: Hashable {
    let title: String
    let points: [String]
  }

  let id: String
  let title: String
  let prompt: String
  let sections: [Section]
  let study: [PatternID]
}

extension DesignWalkthrough {
  static let all: [DesignWalkthrough] = [feed, chat, images, sync]

  static let feed = DesignWalkthrough(
    id: "feed", title: "Infinite feed",
    prompt:
      "Design the home feed of a social app: an endless, image-heavy list that loads fast and scrolls smoothly.",
    sections: [
      .init(
        title: "Goals, non-goals and numbers",
        points: [
          "Goals: fast time to first meaningful content (<1s from cold start using cached pages), smooth 120 Hz scrolling (~8 ms/frame budget), and offline readability.",
          "Non-goals: post creation/editing, on-device ranking ML, live video streaming, and cross-device read-position sync.",
          "Pages of ~20 items; adapt prefetch depth to scroll velocity, network quality and memory pressure rather than using a fixed constant.",
        ]),
      .init(
        title: "API and data model",
        points: [
          "GET /feed?cursor=…&limit=20 returns { items, nextCursor }. Cursor opacity alone doesn't prevent gaps—the server must anchor pagination on a stable keyset or snapshot.",
          "Each item carries a stable id and layout hints such as image aspect ratio, so cells size correctly before images arrive.",
        ]),
      .init(
        title: "Client architecture",
        points: [
          "FeedRepository (an actor) owns pages, cursors, refresh generations and the cache. FeedViewModel on @MainActor exposes immutable item snapshots.",
          "Diffable data sources avoid full reloads via stable IDs, but large diffs, self-sizing layout and rendering still cost main-thread time—keep cells cheap.",
          "A router owns navigation to detail screens; cells only report taps.",
        ]),
      .init(
        title: "Storage and caching",
        points: [
          "Persist the first page or two in a local database for an instant cold start. Stale-while-revalidate: render cached items, fetch fresh, merge by id while preserving scroll position.",
          "Images live in their own shared pipeline (memory + disk cache, downsampled to display size). See the image pipeline walkthrough.",
          "On logout, cancel in-flight tasks/URLSession, fence late writes with a session generation (since cancellation is cooperative), and partition disk caches by accountID.",
        ]),
      .init(
        title: "Failure handling",
        points: [
          "Track a refresh generation token so a pull-to-refresh invalidates and drops any stale in-flight pagination response.",
          "One request in flight per cursor; ignore duplicate load-more triggers, and deduplicate items by id across pages when ranking shifts.",
          "Next-page failure shows an inline retry row with exponential backoff + jitter; offline shows a banner over cached content.",
        ]),
      .init(
        title: "Beyond the baseline design",
        points: [
          "Separate app launch time from time to first meaningful content; instrument scroll hitches, hangs and impression tracking with MetricKit and OSSignposter without blocking the main thread.",
          "Evolution: introducing a new feed architecture across 8+ teams contributing heterogeneous card types requires strict card protocols, memory/render budgets, and incremental rollout gates.",
          "Exercise: Product wants a personalized feed assembled from eight independently owned features—and you have six weeks without replacing persistence. What changes, and what do you compromise on?",
        ]),
    ],
    study: [.repository, .mvvm, .coordinator])

  static let chat = DesignWalkthrough(
    id: "chat", title: "Chat with an offline outbox",
    prompt:
      "Design one-to-one and group chat that lets you send while offline, never shows duplicates, and keeps order.",
    sections: [
      .init(
        title: "Goals, non-goals and numbers",
        points: [
          "Goals: instant optimistic sends online or offline, exactly-once effect despite retries (backed by server idempotency), per-conversation ordering, survives termination mid-send.",
          "Non-goals: voice/video calling, server-side fan-out architecture, encrypted full-text search indexing, and multi-device key-exchange protocol details.",
          "Conversations with tens of thousands of messages must still scroll at 120 Hz using windowed database reads.",
        ]),
      .init(
        title: "Data model and ordering",
        points: [
          "Distinguish four orderings: local creation, client submission, server acceptance (canonical sequence), and presentation—they are not automatically equivalent.",
          "Separate transport state (queued, uploading, retrying, failed) from user-visible status (sent, delivered, read); group receipts require per-participant state and monotonic processing.",
          "The local database is the source of truth. The UI observes windowed queries on it, never network responses directly.",
        ]),
      .init(
        title: "Send path and idempotency contract",
        points: [
          "In one SQLite transaction: insert the message as pending and append it to a durable outbox. Reconcile ack and outbox removal atomically too.",
          "Actor isolation does NOT guarantee FIFO completion across await points: serialize sends per conversation with an explicit drain loop while allowing concurrency across conversations.",
          "Server idempotency contract: scope clientID to the authenticated sender, atomically persist dedup state + message, return the original serverID on retry, define a retention window, and reject mismatched payloads.",
          "Handle a socket echo for your own message arriving before the HTTP send ack by reconciling on clientID so optimistic and server rows never coexist.",
        ]),
      .init(
        title: "Receive path",
        points: [
          "Treat push notifications as best-effort wake-up signals; fetch deltas since the last seen server sequence number for that conversation.",
          "Gaps in sequence numbers trigger a backfill fetch. Upsert by serverID (and reconcile clientID) so replays and multi-device echoes are harmless.",
          "Order acked messages by server sequence; pending messages sit at the bottom in local order until acked.",
        ]),
      .init(
        title: "Failure modes to name",
        points: [
          "Head-of-line blocking: upload attachments asynchronously in a resumable background session so a stalled video doesn't block text messages behind it; distinguish retryable vs. terminal failures.",
          "Edits and deletes racing: the server is the authority; deletes propagate as tombstones.",
          "SQLite WAL + Data Protection: enable WAL with a busy timeout; choosing AfterFirstUnlock vs. Complete is a security-versus-availability trade-off for locked background sends.",
          "Background expiration & Jetsam: persist progress during normal execution and treat beginBackgroundTask / BGTaskScheduler expiration as a cancellation signal; bound batch sizes against Jetsam.",
        ]),
      .init(
        title: "Beyond the baseline design",
        points: [
          "State the contract plainly: at-least-once transport, exactly-once effect via client + server idempotency, and multi-device reconciliation.",
          "Track send latency p50/p95, retry/terminal failure rate, outbox depth and OOM-free sessions; note how end-to-end encryption constrains server-side features.",
          "Exercise: Delivery failures spiked after introducing parallel outbox processing across conversations. How do you investigate and isolate the regression?",
        ]),
    ],
    study: [.repository, .pubSub, .promisesAsync])

  static let images = DesignWalkthrough(
    id: "images", title: "Image loading pipeline",
    prompt:
      "Design the image loading used by every list in the app: fast, memory-safe, and never showing the wrong image in a reused cell.",
    sections: [
      .init(
        title: "Goals, non-goals and the numbers",
        points: [
          "Goals: fast memory + disk hits, bounded memory peaks, off-main downsampling, fair resource sharing across features, and zero wrong-image flashes in reused cells.",
          "Non-goals: image editing/filters, server/CDN transcoding, and video playback.",
          "An 8-bit-per-channel RGBA bitmap costs width × height × 4 bytes (~48 MB for 4000 × 3000 px); 16-bit HDR formats double that to 8 bytes/px (Display P3 color gamut alone does not require 8 bytes/px).",
          "Downsampling to a 300 × 300 pt thumbnail at 3x (900 × 900 px) drops 4-byte-per-pixel memory to ~3.24 MB (~93% savings). Downsampling is the single biggest win.",
        ]),
      .init(
        title: "Pipeline and resource scheduling",
        points: [
          "Cache keys must include URL, target pixel dimensions, transformations, and account scope (for authenticated/signed URLs).",
          "Memory cache uses cost-based LRU eviction (by decoded byte size, not just memory warnings); disk cache stores raw bytes in Caches with LRU caps and HTTP revalidation.",
          "Coalesce network downloads and decoded-image work separately (track waiter counts for fast-scroll cancellation), bound concurrent decoders, and promote priority when a prefetched image becomes visible.",
          "Downsample off the main thread with ImageIO thumbnails (CGImageSourceCreateThumbnailAtIndex). Use UIImage.preparingForDisplay() only for display pre-decoding—it does NOT resize large images.",
        ]),
      .init(
        title: "Cell reuse and cancellation",
        points: [
          "Tie each load to both the cell's item ID and the active image request identity (the same item can receive a new URL). Cancel in prepareForReuse or on disappearance.",
          "Before assigning the image on @MainActor, verify the cell's current request token still matches; otherwise a late decode flashes a stale picture.",
          "Prefetch upcoming rows at low priority and cancel when the user scrolls away.",
        ]),
      .init(
        title: "Failure handling",
        points: [
          "Retry transient errors with backoff; show a placeholder with reserved dimensions so layouts never jump.",
          "Offline serves from disk; tolerate iOS purging Caches under storage pressure without crashing.",
        ]),
      .init(
        title: "Beyond the baseline design",
        points: [
          "Build vs. buy: an established library fits most apps unless you need custom codecs, strict binary-size limits, or cross-team resource quotas.",
          "One shared pipeline with per-feature prefetch budgets stops one aggressive feature from starving every other screen's decoders and memory.",
          "Exercise: App memory doubles while image cache hit rate stays unchanged. What hypotheses do you test first?",
        ]),
    ],
    study: [.facadeModules, .promisesAsync])

  static let sync = DesignWalkthrough(
    id: "sync", title: "Offline-first sync",
    prompt:
      "Design sync for a notes app used offline on several devices: edits must converge and nothing may be lost.",
    sections: [
      .init(
        title: "Goals, non-goals and state model",
        points: [
          "Goals: offline reads/writes across devices, eventual per-record convergence with zero silent data loss, and resumable background catch-up.",
          "Non-goals: real-time collaborative cursors, multi-user ACLs, and cross-account sharing.",
          "Conceptually separate three states: last-acked server baseline, local pending mutations (each with a durable operation ID / mutation generation), and the resolved UI view.",
          "A single dirty flag + serverVersion loses concurrent local edits made while a push is in flight: an ack must clear ONLY the exact mutation generation it acknowledged.",
          "Never trust device clocks for ordering; use server versions or hybrid logical clocks.",
        ]),
      .init(
        title: "Protocol",
        points: [
          "Pull: fetch deltas since the last changeToken, apply each batch and its new token atomically during normal execution, and handle expired tokens via full resync.",
          "Push: send pending mutations with their baseVersion and idempotent operation ID so lost acks (server accepted, client crashed) reconcile safely on retry.",
          "Handle delete-vs-edit conflicts and schema migrations while local mutations are still pending.",
        ]),
      .init(
        title: "Conflicts",
        points: [
          "Zero silent data loss is incompatible with silent last-writer-wins: either preserve conflicting versions, apply field-level merge for non-overlapping fields, or surface conflicts to the user.",
          "CRDTs give deterministic convergence under defined semantics for collaborative text, at the cost of complexity and payload size—they do not eliminate semantic conflicts.",
          "Pick the conflict rule per data type rather than one rule for everything.",
        ]),
      .init(
        title: "When sync runs and tombstone lifecycle",
        points: [
          "Run on launch, foreground resume, debounced after local edits, on silent push, and opportunistically via BGTaskScheduler.",
          "Persist each applied batch + changeToken atomically as it completes; treat BGTaskScheduler expiration strictly as a cancellation signal, never as a checkpointing window.",
          "Bound tombstone retention windows (don't wait forever for abandoned devices); clients returning past the retention window get an expired-token error and run a full resync.",
          "Choosing AfterFirstUnlock vs. Complete for the sync database is an explicit security-versus-availability trade-off; fence writes by session generation on logout.",
        ]),
      .init(
        title: "Beyond the baseline design",
        points: [
          "State the consistency guarantee explicitly: eventual, per-record, with defined conflict rules and versioned payloads readable by older app versions.",
          "Make deletion complete across server, other devices, caches and search indexes; track sync lag, conflict rate, expired-token resyncs and failed pushes.",
          "Exercise: The server ships a new note schema while older app versions still hold unsynced local mutations. How do you migrate safely without data loss?",
        ]),
    ],
    study: [.repository, .decoupledLayers, .featureModules])
}

struct WalkthroughScreen: View {
  let walkthrough: DesignWalkthrough

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        Text(walkthrough.prompt)
          .font(.title3.weight(.semibold))
          .padding(.horizontal, 4)
        ForEach(Array(walkthrough.sections.enumerated()), id: \.element.title) { index, section in
          InfoCard(number: index + 1, title: section.title) {
            BulletList(section.points)
          }
        }
        HStack(spacing: 6) {
          Text("Lessons:").font(.caption.bold()).foregroundStyle(.secondary)
          ForEach(walkthrough.study, id: \.self) { pattern in
            NavigationLink(value: pattern) {
              Text(pattern.info.title)
                .font(.caption.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.orange.opacity(0.15), in: Capsule())
            }
            .buttonStyle(.plain)
          }
        }
      }
      .padding()
    }
    .background(Color(.systemGroupedBackground))
    .navigationTitle(walkthrough.title)
    .navigationBarTitleDisplayMode(.inline)
    .accessibilityIdentifier("walkthrough.\(walkthrough.id)")
  }
}
