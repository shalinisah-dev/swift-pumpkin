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
          "Goals: first content on screen in under 1s from cold start (cached), smooth 120 Hz scrolling (~8 ms/frame budget), offline readability.",
          "Non-goals: post creation/editing, feed ranking ML on device, live video streaming, and cross-device read-position sync.",
          "Pages of about 20 items; prefetch one or two pages ahead, not more, to bound memory and cellular data.",
        ]),
      .init(
        title: "API and data model",
        points: [
          "GET /feed?cursor=…&limit=20 returns { items, nextCursor }. Use an opaque server cursor, not offsets: new posts at the top don't shift pages and cause duplicates or gaps.",
          "Each item carries a stable id and layout hints such as image aspect ratio, so cells size correctly before images arrive.",
        ]),
      .init(
        title: "Client architecture",
        points: [
          "FeedRepository (an actor) owns pages, cursors and the cache. FeedViewModel on the main actor exposes value snapshots of item view state.",
          "A diffable data source or List keyed by item id, so updates animate and never reload the whole list.",
          "A router owns navigation to detail screens; cells only report taps.",
        ]),
      .init(
        title: "Storage and caching",
        points: [
          "Persist the first page or two in a local database for an instant cold start. Stale-while-revalidate: render the cache, fetch fresh, merge by id.",
          "Images live in their own pipeline (memory plus disk cache, downsampled to display size). See the image pipeline walkthrough.",
          "Cancel in-flight feed tasks and URLSession on logout, and partition user-specific disk caches by accountID so stale writes can't leak across accounts.",
        ]),
      .init(
        title: "Failure handling",
        points: [
          "One request in flight per cursor; ignore duplicate \"load more\" triggers.",
          "Next-page failure shows an inline retry row; backoff with jitter on automatic retries.",
          "De-duplicate items by id across pages, since ranking can move items between requests.",
          "Offline shows a banner over cached content, never a blank error screen.",
        ]),
      .init(
        title: "What makes it staff-level",
        points: [
          "Name the metrics you'd ship with: time to first content, hitch rate, pagination error rate, image cache hit rate, and OOM-free sessions.",
          "Instrument scroll hitches and main-thread hangs with MetricKit and OSSignposter so regressions show up in telemetry before users complain.",
          "Discuss server-driven layout versus client templates, and what that does to release velocity and experimentation.",
          "Decide what may be cached on disk and for how long, and how that interacts with privacy and logout.",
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
          "Goals: instant optimistic sends online or offline, exactly-once effect despite retries, per-conversation ordering, survives termination mid-send.",
          "Non-goals: voice/video calling, server-side fan-out architecture, search indexing across encrypted history, and multi-device key exchange details.",
          "Conversations with tens of thousands of messages must still scroll at 120 Hz using windowed database reads.",
        ]),
      .init(
        title: "Data model",
        points: [
          "Message: clientID (UUID made on device), serverID (optional until acked), conversationID, body, createdAt, status (pending, sending, sent, delivered, read, failed).",
          "The local database is the source of truth. The UI observes queries on it, never network responses directly.",
        ]),
      .init(
        title: "Send path",
        points: [
          "In one transaction: insert the message as pending and append it to a durable outbox. The UI shows it immediately.",
          "An outbox worker (an actor) sends in order per conversation, using clientID as the idempotency key.",
          "The server ack maps clientID to serverID and a sequence number; the message becomes sent.",
          "Retry with exponential backoff and jitter. After N failures mark it failed, with tap to retry. On relaunch, the worker resumes from the outbox.",
        ]),
      .init(
        title: "Receive path",
        points: [
          "A socket or push signals new data; the client fetches everything since its last seen sequence number for that conversation.",
          "Gaps in sequence numbers trigger a backfill fetch. Upsert by serverID so replays are harmless.",
          "Order by server sequence. Pending messages sit at the bottom in local order until acked.",
        ]),
      .init(
        title: "Failure modes to name",
        points: [
          "Duplicate sends from retries: solved by the idempotency key.",
          "Out-of-order delivery: solved by sequence numbers and gap detection.",
          "Edits and deletes racing: the server is the authority; deletes are tombstones so they propagate.",
          "Attachments: upload first with a resumable background session, then send a message that references the uploaded media id.",
          "SQLite WAL contention and Data Protection: enable WAL mode with a busy timeout, and use AfterFirstUnlock (not Complete) on the outbox database so background wakes while locked don't crash.",
          "Background expiration and Jetsam: wrap outbox drains in beginBackgroundTask or BGTaskScheduler with an expiration handler, and bound batch size so iOS doesn't kill the process for memory.",
        ]),
      .init(
        title: "What makes it staff-level",
        points: [
          "State the delivery contract plainly: at-least-once transport, exactly-once effect through idempotency.",
          "Window the message list from the database (load around the visible range) instead of holding the whole history in memory.",
          "Ship with send latency p50/p95, failure rate and outbox depth as metrics, and note how end-to-end encryption would change the design.",
          "Even with three engineers, keep sockets, the database and vendor models out of view models, and make ordering and retries one component's job. If contractors rotate through, back that with narrow APIs, written invariants and contract tests. What not to build yet: a package per feature or a use-case type per call.",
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
          "Goals: fast memory + disk hits, bounded memory peaks, off-main decoding, and never flashing the wrong image in a reused cell.",
          "Non-goals: image editing/filters, CDN/server transcoding pipeline, and video playback.",
          "A decoded sRGB bitmap costs width × height × 4 bytes (about 48 MB for a 4000 × 3000 photo); Wide Color (Display P3) and 16-bit HDR can double that to 8 bytes per pixel.",
          "Downsampled to a 300 × 300 pt thumbnail at 3x (900 × 900 px), sRGB drops to about 3.2 MB. Downsampling is the single biggest win.",
        ]),
      .init(
        title: "Pipeline",
        points: [
          "Request: URL plus target size.",
          "Memory cache of decoded, downsampled images keyed by URL and size, cleared on memory warnings.",
          "Disk cache of the original bytes in Caches with a size cap and LRU eviction, honoring HTTP cache headers and tolerating iOS purging storage under pressure.",
          "Network via URLSession, coalescing duplicate in-flight requests for the same URL (track waiter counts if you want fast-scroll cancellation when every caller disappears).",
          "Decode and downsample off the main thread with ImageIO thumbnails or UIImage.preparingForDisplay(), then deliver on the main actor.",
        ]),
      .init(
        title: "Cell reuse and cancellation",
        points: [
          "Tie each load to the cell's current item id. Cancel it in prepareForReuse or when a SwiftUI view disappears.",
          "Before setting the image, check the cell still shows the same item; otherwise a late load flashes the wrong picture.",
          "Prefetch upcoming rows at low priority and cancel when the user scrolls away.",
        ]),
      .init(
        title: "Failure handling",
        points: [
          "Retry transient errors with backoff; show a placeholder, never a broken layout.",
          "Offline serves from disk; missing images keep their placeholder and reserved size.",
        ]),
      .init(
        title: "What makes it staff-level",
        points: [
          "Build versus buy: an established library is usually right unless you have special needs such as custom formats or strict size limits.",
          "One shared pipeline owned by one team, so features don't each grow a cache and multiply memory use.",
          "Measure cache hit rate, time to image and memory peaks, and set an app-wide memory budget.",
        ]),
    ],
    study: [.facadeModules, .promisesAsync])

  static let sync = DesignWalkthrough(
    id: "sync", title: "Offline-first sync",
    prompt:
      "Design sync for a notes app used offline on several devices: edits must converge and nothing may be lost.",
    sections: [
      .init(
        title: "Goals, non-goals and data model",
        points: [
          "Goals: offline reads/writes on multiple devices, eventual per-record convergence with zero silent data loss, and safe background catch-up.",
          "Non-goals: real-time collaborative cursor editing (Google Docs), multi-user permissions/ACLs, and cross-account sharing.",
          "The local database is the source of truth. Each record has a UUID, a server version, an updatedAt, a dirty flag, and a deleted tombstone.",
          "Never trust device clocks for ordering; use server versions or hybrid logical clocks.",
        ]),
      .init(
        title: "Protocol",
        points: [
          "Pull: fetch changes since the last server change token, apply them, store the new token.",
          "Push: send dirty records with the version they were based on. The server accepts or rejects stale versions with a conflict.",
          "Per-record acks and idempotent upserts by id, so a partial push is safe to retry.",
        ]),
      .init(
        title: "Conflicts",
        points: [
          "Last-writer-wins by server order: simple, but silently loses edits.",
          "Field-level merge: keeps non-overlapping edits, which covers most real conflicts.",
          "CRDTs for text: no conflicts by construction, at the cost of complexity and payload size.",
          "Or surface the conflict to the user. Pick per data type, not one rule for everything.",
        ]),
      .init(
        title: "When sync runs",
        points: [
          "On launch and on returning to the foreground, after local edits (debounced), on a silent push, and opportunistically in background refresh.",
          "Deletes propagate as tombstones, garbage-collected only after every device has synced past them.",
          "Handle iOS background constraints: checkpoint change tokens per page inside BGTaskScheduler expiration handlers, bound batch memory against Jetsam kills, and avoid NSFileProtectionComplete on databases accessed during locked background sync.",
        ]),
      .init(
        title: "What makes it staff-level",
        points: [
          "State the consistency guarantee: eventual, per record, with a defined conflict rule.",
          "Plan schema evolution: versioned payloads that older app versions can still read.",
          "Make deletion complete: a delete must reach the server, other devices, caches and indexes.",
          "Measure sync lag, conflict rate and failed pushes.",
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
