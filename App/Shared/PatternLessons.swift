import SwiftUI

// The written lesson for every pattern. Voice: a staff iOS engineer explaining what
// the pattern is, where it hurts in real codebases, and how they'd actually choose.

private typealias Col = PatternLesson.Comparison.Column
private typealias Row = PatternLesson.Comparison.Row

extension PatternID {
  var lesson: PatternLesson {
    switch self {
    case .mvc:
      PatternLesson(
        definition:
          "MVC (Model–View–Controller) is an architectural pattern that separates an application's data, presentation, and coordination logic. It is the traditional architectural pattern in UIKit-based iOS development.",
        scaleTitle: "Why MVC becomes problematic at scale",
        scaleBody: [
          "MVC is the starting pattern. Every other UI pattern here is a refinement of it: MVVM pulls presentation out of the controller, a router pulls out navigation, and VIPER splits business orchestration from presentation.",
          "Massive View Controller symptoms: 1,500-line controllers, logic tied to viewDidLoad and viewWillAppear timing, code untestable without UIKit, and constant merge conflicts.",
          "UIKit already gives the controller a full job: lifecycle, its view hierarchy, layout, user input, and presenting other screens.",
          "As a feature grows, more piles on: networking, persistence, business rules, formatting, loading and error states, navigation decisions, analytics.",
          "This leads to tightly coupled dependencies, slow code reviews, difficult unit testing, poor reusability and expensive migrations.",
          "It also makes AI edits less correct and more expensive. To change one thing, an agent has to read the whole class, and a change to one concern easily breaks another. The more complex the feature, the worse it gets.",
          "However, Massive View Controller is not an inherent requirement of MVC. It's a consequence of poor responsibility boundaries.",
          "Good dependency boundaries (protocol-oriented dependencies, facades, dependency injection, feature modularization) keep an MVC codebase healthier, but they don't stop responsibilities piling into the controller. That's what MVVM and routers are for.",
        ],
        comparison: .progression,
        whenTitle: "My decision rule",
        whenBullets: [
          (
            "Thin static screens (About, Licenses, simple Settings)",
            "MVC: no presentation logic worth extracting."
          ),
          (
            "Interactive screens with async state or validation (feeds, forms, search, detail views)",
            "MVVM with a Router: keeps state and formatting testable without UIKit."
          ),
          (
            "Complex flows where business rules and UI evolve independently (checkout, pricing, contact picker)",
            "MVVM + Interactor, or VIPER for that flow."
          ),
          (
            "Multi-team hierarchical business trees (ride-hailing states, logged-out vs logged-in graphs)",
            "Consider RIBs."
          ),
        ],
        closing: [
          "UI architecture is not just about organizing UI code. It's about controlling state, responsibility, coupling and the cost of change.",
          "In UIKit this matters because UIViewController already owns lifecycle, view hierarchy, layout and interaction handling. Adding presentation logic, business orchestration and navigation makes it an architectural bottleneck.",
          "These techniques solve different dimensions of complexity. You can't compensate for poor UI architecture with protocols and dependency injection: a 3,000-line view controller with perfectly injected dependencies is still a poorly structured view controller.",
          "Why: injection makes its dependencies swappable, but the class still does every job. It still changes for every reason, and its logic still only runs inside UIKit.",
          "Use MVVM from day one, even on your own, for messaging, social feeds, sign-in and onboarding, search, checkout, offline support, or any screen fed by several async sources. Their state is complex and keeps changing.",
          "A few simple screens can stay MVC inside an MVVM app, as long as they get their dependencies and navigate the same way as every other screen. Just don't make MVC the default for a large UIKit app.",
          "Team size is a multiplier, not the deciding factor. Two people building encrypted messaging may need stronger boundaries than twenty people maintaining simple CRUD screens.",
          "Don't add a ViewModel that only forwards calls between a view controller and a service. That's indirection without a real separation of responsibilities.",
          "Standardize boundaries more than patterns. One app can have MVC screens, MVVM features and state machines for complex flows. What must stay consistent is where business logic lives, who owns state, how dependencies are resolved and how behavior is tested.",
          "MVVM is cheap to adopt: no binding framework, just a class the view reads from. MVC costs even less, which is why it only wins on screens with no logic to move.",
        ],
        example: .init(
          title: "A thin controller is fine",
          intro: "Nothing to extract: data comes in and is rendered.",
          parts: [
            .init(
              heading: "AboutViewController",
              note: "An AboutViewModel, a protocol and mocks would add indirection, not value.",
              code: #"""
                final class AboutViewController: UIViewController {
                  @IBOutlet private var versionLabel: UILabel!

                  override func viewDidLoad() {
                    super.viewDidLoad()
                    title = "About"
                    versionLabel.text =
                      Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
                  }
                }
                """#)
          ],
          footnote: "MVC is reasonable when the controller is genuinely thin."),
        executionFlows: [
          .init(
            title: "Moving a team off plain MVC",
            steps: [
              (
                "Find the pain",
                "Use regression history, testing friction, dependency graphs and upcoming product work."
              ),
              (
                "Set principles",
                "State ownership, dependency direction, lifecycle and module responsibilities, before choosing a pattern."
              ),
              (
                "Pilot",
                "One representative feature: complex enough to prove the approach, contained enough to limit risk."
              ),
              (
                "Migrate gradually",
                "MVC and the new structure coexist. Extract services, inject dependencies, move presentation logic where it pays."
              ),
              (
                "Pave the road",
                "Reference implementations, templates, test utilities and clear guidelines, so nobody has to be an architecture expert."
              ),
              (
                "Measure",
                "Regression rate, testability, onboarding friction, implementation effort and build time."
              ),
            ])
        ],
        moreComparisons: [.mvcIsEnough, .moveOffMVC, .extractionOrder]
      )
    case .mvvm:
      PatternLesson(
        definition:
          "MVVM with a Router: the ViewModel owns presentation state and logic, the Router owns navigation, and the view controller just binds and forwards.",
        scaleTitle: "Trade-offs, and what experts watch for",
        scaleBody: [
          "＋ Presentation logic is testable without UIKit.",
          "＋ The view renders one state instead of receiving commands like `setSaveEnabled` (the older MVP style), so rotation, restoration and cell reuse never mean replaying calls. Tests assert on state instead of recording calls.",
          "＋ Screens stay reusable across flows because they report intent instead of constructing and pushing the next screen.",
          "－ A ViewModel that only forwards calls to a service is indirection without real separation, so thin screens stay MVC.",
          "－ One more object per flow, and its lifetime to manage.",
          "Massive ViewModel symptoms: tests needing five or more mocks (DB, network, analytics, flags), merge conflicts between unrelated edits, or backend rule changes forcing UI re-tests. It matters only on actively changing screens; leave a stable ViewModel alone.",
          "An interactor (also called a use case or domain service) is a plain, UI-free type that owns business rules and data orchestration, such as eligibility checks or multi-step saves. The ViewModel calls it and maps results to UI state.",
          "How `@Observable` works: it is a Swift compiler macro that tracks reads and writes on stored `var`s at runtime. Only properties whose getters actually execute during a render trigger updates; mark internal mutable state (like a `Task` handle) `@ObservationIgnored`.",
          "UIKit bindings: view controllers observe `@Observable` ViewModels with `withObservationTracking` on iOS 17–18, or automatically inside `updateProperties()` on iOS 26 (both shown below), replacing Combine and hand-rolled closures.",
          "Keep ViewModels `@MainActor` and their outputs value types. Async work lives in services; the ViewModel awaits and updates state.",
        ],
        comparison: nil,
        whenTitle: "When I'd use it",
        whenBullets: [
          (
            "Interactive UIKit screens with async state or validation (forms, feeds, search, detail views)",
            "MVVM with a Router: keeps loading, errors and enable/disable rules testable without UIKit."
          ),
          (
            "Complex flows where business rules and UI evolve independently (checkout, pricing, contact picker)",
            "Pull out an Interactor or UseCase, or use VIPER for that flow."
          ),
          (
            "Multi-step flows with branching or deep links (onboarding, payment wizard)",
            "Add a Coordinator above the screens to own flow order and back-stack restoration."
          ),
          (
            "Thin static screens with no async or derived state (About, Licenses, simple Settings)",
            "Plain MVC: a ViewModel here would only forward properties one-to-one."
          ),
        ],
        closing: ["MVC → MVVM-R → VIPER, each step only where complexity earns it."],
        example: .init(
          title: "MVVM-R in Swift",
          intro: "One save-a-note screen. Read it top to bottom: the arrows point inward.",
          parts: [
            .init(
              heading: "Contracts",
              note: "The ViewModel depends on these, never on concrete types.",
              code: #"""
                protocol NoteStoring: Sendable {  // crosses actors, so Sendable
                  func save(_ note: ThankYouNote) async throws
                }

                @MainActor
                protocol NoteRouting {
                  func showSaved()
                }
                """#),
            .init(
              heading: "ViewModel",
              note: "State and decisions. No UIKit import.",
              code: #"""
                @MainActor @Observable
                final class NoteViewModel {
                  var recipient = ""
                  var message = ""
                  private(set) var error: String?
                  private(set) var isSaving = false

                  var canSave: Bool {
                    !isSaving && NoteRules.canSave(recipient: recipient, message: message)
                  }

                  private let notes: any NoteStoring
                  private let router: any NoteRouting

                  init(notes: any NoteStoring, router: any NoteRouting) {
                    self.notes = notes
                    self.router = router
                  }

                  func save() async {
                    guard !isSaving else { return }  // a double tap must not save twice
                    error = nil  // clear any stale error from a prior attempt
                    isSaving = true
                    defer { isSaving = false }
                    do {
                      try await notes.save(ThankYouNote(recipient: recipient, message: message))
                      router.showSaved()  // navigation is the router's job
                    } catch {
                      self.error = "Couldn't save. Try again."
                    }
                  }
                }
                """#),
            .init(
              heading: "Router",
              note:
                "If Screen A pushes Screen B directly, Screen A must carry Screen B's dependencies, can't be reused in another flow without flags, and can't be navigation-tested without UIKit. A Router keeps screens flow-agnostic.",
              code: #"""
                @MainActor
                final class NoteRouter: NoteRouting {
                  weak var navigation: UINavigationController?

                  func showSaved() {
                    navigation?.popViewController(animated: true)
                  }
                }
                """#),
            .init(
              heading: "View controller (UIKit, iOS 17–18)",
              note:
                "UIKit can observe `@Observable` directly via `withObservationTracking`—no Combine or closure boilerplate needed.",
              code: #"""
                final class NoteViewController: UIViewController {
                  private let viewModel: NoteViewModel

                  override func viewDidLoad() {
                    super.viewDidLoad()
                    render()
                  }

                  // Re-runs when any @Observable property read inside changes.
                  // onChange fires on willSet; gate re-renders on view visibility.
                  private func render() {
                    withObservationTracking {
                      saveButton.isEnabled = viewModel.canSave
                      errorLabel.text = viewModel.error
                    } onChange: { [weak self] in
                      Task { @MainActor in
                        guard let self, self.viewIfLoaded?.window != nil else { return }
                        self.render()
                      }
                    }
                  }

                  @objc private func saveTapped() {
                    Task { await viewModel.save() }
                  }
                }
                """#),
            .init(
              heading: "View controller (UIKit, iOS 26+)",
              note:
                "On iOS 26, UIKit tracks `@Observable` reads inside `updateProperties()` automatically—just read the properties and UIKit re-invokes it on change.",
              code: #"""
                final class ModernNoteViewController: UIViewController {
                  private let viewModel: NoteViewModel

                  override func updateProperties() {
                    super.updateProperties()
                    // UIKit records reads of canSave and error and schedules
                    // updateProperties() again whenever either changes.
                    saveButton.isEnabled = viewModel.canSave
                    errorLabel.text = viewModel.error
                  }

                  @objc private func saveTapped() {
                    Task { await viewModel.save() }
                  }
                }
                """#),
            .init(
              heading: "Assembly and test",
              note: "One place wires concrete types; the test needs no UIKit.",
              code: #"""
                @MainActor
                func makeNoteScreen(notes: any NoteStoring, nav: UINavigationController) -> UIViewController {
                  let router = NoteRouter()
                  router.navigation = nav
                  return NoteViewController(viewModel: NoteViewModel(notes: notes, router: router))
                }

                @Test @MainActor
                func savingRoutesBack() async {
                  let router = RouterSpy()
                  let viewModel = NoteViewModel(notes: InMemoryNotes(), router: router)
                  viewModel.recipient = "Mom"
                  viewModel.message = "Thanks for dinner"
                  await viewModel.save()
                  #expect(router.didShowSaved)
                }
                """#),
          ],
          footnote: ""
        ))

    case .viper:
      PatternLesson(
        definition:
          "VIPER splits a screen into View, Interactor, Presenter, Entity and Router, connected by protocols.",
        scaleTitle: "Why VIPER is valuable at scale",
        scaleBody: [
          "Just as MVC suffers from Massive View Controllers, poorly structured MVVM can suffer from Massive ViewModels.",
          "A ViewModel can gradually accumulate database queries, network orchestration, caching, eligibility rules, analytics, presentation transformations and navigation.",
          "VIPER provides explicit architectural homes for these responsibilities, though repositories and other domain services are still needed.",
          "It pays off when business rules and data implementations need to evolve independently of the UI. An identity or privacy migration, for example, should change behind the Interactor's dependencies without leaking into the presentation layer.",
        ],
        comparison: nil,
        whenTitle: "When to choose VIPER",
        whenBullets: [
          (
            "Independent business-rule churn (pricing, eligibility, privacy rules)",
            "VIPER isolates rules in the Interactor so UI tweaks never risk domain regressions."
          ),
          (
            "Multi-source orchestration (contacts + blocklist + server lookup)",
            "Interactor coordinates repositories while Presenter only formats display rows."
          ),
          (
            "Long-lived shared flows owned by multiple engineers (contact picker, checkout)",
            "Explicit protocols let teams work on business rules and UI without merge conflicts."
          ),
          (
            "Simple CRUD or display screen",
            "Skip VIPER: use MVVM + Router so five layers don't tax trivial changes."
          ),
        ],
        closing: [
          "Default to MVVM with a router. Reach for VIPER when a component has several independent reasons to change, not when a class is long.",
          "You can add interactors to MVVM without going full VIPER.",
        ],
        example: .init(
          title: "Swift example: contact picker",
          intro:
            "A messaging app's contact picker: a user searches for contacts and selects someone to open a conversation.",
          parts: [
            .init(
              heading: "Entity",
              note: "Pure domain data. No UIKit, presentation or database-specific dependencies.",
              code: #"""
                struct Contact: Sendable {
                  let id: String
                  let name: String
                  let phoneNumber: String
                  let isBlocked: Bool
                }
                """#),
            .init(
              heading: "Interactor",
              note:
                "Owns business logic and accesses data through abstract dependencies. It decides which contacts are eligible; it doesn't know how they'll be displayed.",
              code: #"""
                protocol ContactRepository: Sendable {
                  func fetchContacts() async throws -> [Contact]
                }

                protocol ContactInteractorProtocol: Sendable {
                  func searchContacts(_ query: String) async throws -> [Contact]
                }

                final class ContactInteractor: ContactInteractorProtocol {
                  private let repository: ContactRepository

                  init(repository: ContactRepository) {
                    self.repository = repository
                  }

                  func searchContacts(_ query: String) async throws -> [Contact] {
                    let contacts = try await repository.fetchContacts()
                    return contacts.filter {
                      !$0.isBlocked
                        && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query))
                    }
                  }
                }
                """#),
            .init(
              heading: "Presenter",
              note:
                "Transforms domain data into presentation-ready information and handles user intent. It decides how contacts are represented, not which are eligible or how they're retrieved.",
              code: #"""
                struct ContactRow {
                  let id: String
                  let title: String
                  let subtitle: String
                }

                @MainActor
                protocol ContactViewProtocol: AnyObject {
                  func showContacts(_ rows: [ContactRow])
                  func showError(_ message: String)
                }

                @MainActor
                final class ContactPresenter {
                  weak var view: ContactViewProtocol?
                  private let interactor: ContactInteractorProtocol
                  private let router: ContactRouterProtocol
                  private var searchTask: Task<Void, Never>?

                  init(interactor: ContactInteractorProtocol, router: ContactRouterProtocol) {
                    self.interactor = interactor
                    self.router = router
                  }

                  /// One search in flight at a time: a new keystroke cancels the last
                  /// search, so a slow old result can never overwrite a newer one.
                  func didSearch(_ query: String) {
                    searchTask?.cancel()
                    searchTask = Task {
                      try? await Task.sleep(for: .milliseconds(250))  // debounce typing
                      guard !Task.isCancelled else { return }
                      do {
                        let contacts = try await interactor.searchContacts(query)
                        guard !Task.isCancelled else { return }  // superseded while awaiting
                        let rows = contacts.map {
                          ContactRow(id: $0.id, title: $0.name, subtitle: $0.phoneNumber)
                        }
                        view?.showContacts(rows)
                      } catch is CancellationError {
                        // Superseded: stay quiet.
                      } catch {
                        view?.showError("Unable to load contacts")
                      }
                    }
                  }

                  func didSelectContact(_ id: String) {
                    router.openChat(contactID: id)
                  }
                }
                """#),
            .init(
              heading: "View",
              note: "The view controller becomes a thin UIKit adapter.",
              code: #"""
                final class ContactViewController: UIViewController, ContactViewProtocol {
                  private let presenter: ContactPresenter
                  private var rows: [ContactRow] = []

                  init(presenter: ContactPresenter) {
                    self.presenter = presenter
                    super.init(nibName: nil, bundle: nil)
                  }

                  @available(*, unavailable)
                  required init?(coder: NSCoder) { fatalError() }

                  func searchTextDidChange(_ text: String) {
                    presenter.didSearch(text)  // the presenter owns cancellation
                  }

                  func showContacts(_ rows: [ContactRow]) {
                    self.rows = rows
                    // Reload table view
                  }

                  func showError(_ message: String) {
                    // Present error UI
                  }

                  func didSelectRow(at index: Int) {
                    presenter.didSelectContact(rows[index].id)
                  }
                }
                """#),
            .init(
              heading: "Router",
              note: "Encapsulates navigation and destination construction.",
              code: #"""
                @MainActor
                protocol ContactRouterProtocol {
                  func openChat(contactID: String)
                }

                @MainActor
                final class ContactRouter: ContactRouterProtocol {
                  weak var navigationController: UINavigationController?

                  func openChat(contactID: String) {
                    let controller = ChatViewController(contactID: contactID)
                    navigationController?.pushViewController(controller, animated: true)
                  }
                }
                """#),
          ],
          footnote:
            "Cancel the previous search before starting the next one. Otherwise a slow early response lands after a fast later one and the list shows the wrong results."
        ),
        executionFlows: [
          .init(
            title: "Contact search",
            steps: [
              ("View", "Forwards search text to the Presenter."),
              (
                "Presenter",
                "Cancels any search in flight, waits 250 ms for typing to settle, then asks the Interactor."
              ),
              ("Interactor", "Queries the repository and applies business rules."),
              ("Presenter", "Transforms Contact entities into ContactRow values."),
              ("View", "Renders the contact list."),
            ]),
          .init(
            title: "Contact selection",
            steps: [
              ("View", "Forwards the selected row."),
              ("Presenter", "Asks the Router to open the conversation."),
              ("Router", "Builds and pushes the chat screen."),
            ]),
        ],
        moreComparisons: [
          .init(
            title: "A contact picker in VIPER",
            columns: [Col(name: "Responsibility", flow: [], note: "")],
            rows: [
              Row(
                label: "Entity", values: ["Contact identity, phone numbers, eligibility attributes"]
              ),
              Row(
                label: "Interactor",
                values: ["Retrieval, search, privacy rules, filtering, identity resolution"]),
              Row(
                label: "Presenter",
                values: [
                  "Section grouping, display names, search highlights, empty states, selection state"
                ]),
              Row(
                label: "View / ViewController",
                values: ["List rendering, scrolling, search input, UIKit lifecycle"]),
              Row(
                label: "Router",
                values: ["Opening conversations, group creation flows, contact details"]),
            ])
        ])

    case .coordinator:
      PatternLesson(
        definition:
          "A coordinator is an object that owns navigation for a flow. Screens report what happened (\"user picked a pumpkin\") and the coordinator decides what comes next, so view controllers never create or push each other.",
        scaleTitle: "Why pull navigation out, and what makes coordinators hard",
        scaleBody: [
          "Why not navigate from the ViewModel? First, transitive dependencies: if FeedViewModel builds ProfileScreen, which builds ChatScreen, FeedViewModel's init must carry ChatScreen's dependencies even though it never uses them.",
          "Second, flow coupling and lifetime: reusing a ContactPicker from New Chat versus Add to Group forces EntryPoint switches inside the ViewModel, and multi-step flow state (checkout, onboarding) outlives any single screen.",
          "Lifetime. A parent must retain its child coordinators and release them when a child finishes. Back-swipe and interactive modal dismissal bypass your finish callback, so you also need UINavigationControllerDelegate or the presentation controller's delegate, or the child leaks.",
          "Single-delegate contention. UINavigationController has only one delegate, so a child setting navigation.delegate = self silently overwrites its parent's delegate. Route callbacks through one root nav delegate or multiplexer instead.",
          "Modal and transition collisions. UIKit silently drops present(_:) when another modal is active—including sheets pushed by third-party SDKs or first-party libraries without notifying your coordinator—and pushing mid-animation corrupts the stack. Check the live presentation hierarchy before presenting.",
          "Flow vs. execution. Coordinators or stateless Routers decide what comes next; in large UIKit apps, put a central Presentation Queue underneath to serialize animations, catch third-party SDK modals, and enforce priority and staleness so an expired promo doesn't appear after checkout.",
          "Deep links. Navigation becomes \"set state, then start\": build any valid stack from a route, and handle links arriving while logged out (deferred until post-auth), over an active modal, or requiring an async lookup first.",
          "In SwiftUI, NavigationStack(path:) makes navigation a value. The coordinator becomes an @Observable router that owns the path, which is easy to unit test and restore.",
        ],
        comparison: .init(
          title: "Segues vs coordinator vs SwiftUI path",
          columns: [
            Col(
              name: "Segues", flow: [],
              note: "Source screen decides and configures the destination."),
            Col(
              name: "Coordinator", flow: [], note: "A flow object decides; screens report intent."),
            Col(name: "Path", flow: [], note: "Navigation is an array of values you mutate."),
          ],
          rows: [
            Row(
              label: "Who picks the next screen",
              values: ["Source VC", "Coordinator", "Code mutating path"]),
            Row(label: "Reuse a screen in another flow", values: ["Hard", "Easy", "Easy"]),
            Row(
              label: "Deep links",
              values: ["Manual chains", "Build stack from route", "Assign the path"]),
            Row(label: "Testing navigation", values: ["UI tests", "Unit tests", "Unit tests"]),
          ]),
        whenTitle: "When I'd use a coordinator",
        whenBullets: [
          ("Multi-step flows", "Onboarding, checkout, this thank-you wizard."),
          ("Screens reused from several places", "A coordinator per flow, the screen unchanged."),
          (
            "One list and one detail",
            "Skip it: child-lifecycle bookkeeping only pays back once flows branch, reuse screens, or restore deep links."
          ),
        ],
        closing: [
          "A good interview signal: a screen should be usable from two flows without edits. If it can't be, something is pushing it from the wrong place."
        ],
        example: .init(
          title: "Swift example: why navigation leaves the ViewModel, plus UIKit pitfalls",
          intro:
            "First, see why a ViewModel shouldn't push the next screen; then see the two UIKit coordinator bugs that ship most often (back-swipe leaks and modal collisions).",
          parts: [
            .init(
              heading: "Before vs. after: decoupling a reused screen from its flow",
              note:
                "With navigation in the ViewModel, reusing ContactPicker forces EntryPoint branching and drags downstream dependencies (MessageStore, GroupService) into a picker that doesn't use them.",
              code: #"""
                // ❌ Navigation inside ViewModel: coupled to every caller and its dependencies.
                @MainActor
                final class CoupledContactPickerVM {
                  enum EntryPoint { case newChat, addToGroup(groupID: String) }
                  private let entryPoint: EntryPoint
                  private let messages: MessageStore   // only needed to build ChatVC!
                  private let groups: GroupService     // only needed to add to a group!

                  func didSelect(_ contact: Contact) {
                    switch entryPoint {
                    case .newChat:
                      nav.pushViewController(ChatVC(contact: contact, messages: messages), animated: true)
                    case .addToGroup(let id):
                      groups.add(contact, to: id)
                      nav.dismiss(animated: true)
                    }
                  }
                }

                // ✅ Report intent only: the owning coordinator decides what happens next.
                @MainActor
                final class ContactPickerVM {
                  private let onSelect: (Contact) -> Void
                  init(onSelect: @escaping (Contact) -> Void) { self.onSelect = onSelect }

                  func didSelect(_ contact: Contact) { onSelect(contact) }
                }

                // NewChatCoordinator passes: { self.showChat(with: $0) }
                // AddToGroupCoordinator passes: { self.addMember($0) }
                """#),
            .init(
              heading: "Child lifecycle + safe modal presentation",
              note:
                "Observe UINavigationControllerDelegate so a user back-swipe releases the child coordinator, and dismiss or queue when a modal is already presented.",
              code: #"""
                @MainActor
                final class CheckoutCoordinator: NSObject, UINavigationControllerDelegate {
                  private let navigation: UINavigationController
                  private var children: [ObjectIdentifier: AnyObject] = [:]
                  private var onFinish: (() -> Void)?

                  init(navigation: UINavigationController, onFinish: @escaping () -> Void) {
                    self.navigation = navigation
                    self.onFinish = onFinish
                    super.init()
                    navigation.delegate = self
                  }

                  func presentSheet(_ sheet: UIViewController) {
                    // UIKit silently drops present(_:) if another modal is already active.
                    if let active = navigation.presentedViewController {
                      active.dismiss(animated: false) { [weak self] in
                        self?.navigation.present(sheet, animated: true)
                      }
                    } else {
                      navigation.present(sheet, animated: true)
                    }
                  }

                  func navigationController(
                    _ nav: UINavigationController,
                    didShow viewController: UIViewController,
                    animated: Bool
                  ) {
                    guard let from = nav.transitionCoordinator?.viewController(forKey: .from),
                          !nav.viewControllers.contains(from)
                    else { return }
                    // Back-swipe popped a child's root VC: release its coordinator so it doesn't leak.
                    children.removeValue(forKey: ObjectIdentifier(from))
                  }
                }
                """#),
          ],
          footnote:
            "In production, a parent coordinator typically multiplexes UINavigationControllerDelegate across all active children."
        ))

    case .dependencyInjection:
      PatternLesson(
        definition:
          "Dependency injection means an object receives what it depends on, usually through its initializer, instead of creating or looking it up itself. Concrete types are chosen in one place: the composition root.",
        scaleTitle: "What matters at scale",
        scaleBody: [
          "Investigate DI friction before switching patterns: 15-parameter initializers signal a class doing too much, dependency drilling signals construction at the wrong boundary, and slow launch signals eager init (use lazy providers).",
          "Typed dependency contexts (such as ChatDependencies or protocol composition like HasMessaging & HasAnalytics) sit between granular init and a global locator: they cut drilling while staying compile-time safe and session-scoped.",
          "Runtime global DI is notorious to debug: launch-order races, silent registration overwrites, opaque jump-to-definition, and runtime circular-dependency crashes. Restrict any container (like Swinject) to the composition root or feature factories.",
          "Static DI (hand-written AppContainer or generated Needle) catches missing dependencies and cycles at compile time, at the cost of wiring boilerplate, composition-root rebuild bottlenecks, or a code-gen step. Often those cons are acceptable for the safety.",
          "Framework adoption is a people decision too: before bringing in Needle, Swinject or swift-dependencies, check team buy-in and verify at least one engineer knows it deeply enough to unblock upgrades and subtle failures.",
          "Scopes matter more than mechanism: app-wide (transport, logging), account/session (caches, user DB), and feature. On logout, cancel the session's tasks and URLSession and partition disk paths by accountID so stale writes can't leak.",
        ],
        comparison: .init(
          title: "Ways to inject",
          columns: [
            Col(name: "Initializer", flow: [], note: "Default choice."),
            Col(name: "Typed context", flow: [], note: "Protocol composition."),
            Col(name: "Locator", flow: [], note: "Global lookup."),
            Col(name: "Environment", flow: [], note: "SwiftUI tree."),
          ],
          rows: [
            Row(label: "Compile-time safe", values: ["Yes", "Yes", "No", "Partly"]),
            Row(
              label: "Dependencies visible",
              values: ["In signature", "Via protocols", "Hidden", "Per view"]),
            Row(
              label: "Use for",
              values: [
                "Focused types", "Features / migration", "Avoid globally", "SwiftUI subtree",
              ]),
          ]),
        whenTitle: "How I choose (accepting the right cons)",
        whenBullets: [
          (
            "Focused components (ViewModels, repositories)",
            "Granular initializer injection: explicit, compile-time safe, trivial parallel tests."
          ),
          (
            "Cohesive features or migrating off a global locator",
            "Typed scoped context with protocol composition (HasMessaging & HasAnalytics): cuts drilling while staying compile-time safe."
          ),
          (
            "100+ engineer apps with deep hierarchies",
            "Generated static DI (like Needle): accept the code-gen build step to eliminate manual factory threading."
          ),
          (
            "Small apps or legacy Storyboard/Obj-C boundaries",
            "A constrained container at the root or property injection: pragmatic when full init wiring costs more than it saves."
          ),
        ],
        closing: [
          "Centralize dependency construction, not dependency access. Every DI approach has trade-offs—pick the cons your team and app stage can afford."
        ],
        example: .init(
          title: "Swift example: static vs typed context vs runtime DI",
          intro:
            "The same ComposerModel wired from compile-time static DI through typed protocol-composition contexts to runtime containers.",
          parts: [
            .init(
              heading: "Static: initializer injection at a composition root",
              note:
                "No library. The compiler proves every dependency exists. This is what SwiftPumpkin's AppContainer does.",
              code: #"""
                @MainActor
                final class ComposerModel {
                  private let notes: any NoteStoring
                  init(notes: any NoteStoring) { self.notes = notes }
                }

                // Composition root: the only place concrete types appear.
                let notes = ThanksVault.onDisk()
                let composer = ComposerModel(notes: notes)

                // Test: pass a fake. No container, no global state.
                let testComposer = ComposerModel(notes: ThanksVault.inMemory())
                """#),
            .init(
              heading: "Static middle ground: typed context + protocol composition",
              note:
                "Avoids dependency drilling across a feature or migration while keeping exact dependencies visible and compile-time checked.",
              code: #"""
                protocol HasNotes: Sendable { var notes: any NoteStoring { get } }
                protocol HasAnalytics: Sendable { var analytics: any AnalyticsTracking { get } }

                // AccountContext or FeatureDeps conforms to all capability protocols.
                // Each consumer declares ONLY the narrow slice it actually uses.
                @MainActor
                final class ScopedComposerModel {
                  typealias Dependencies = HasNotes & HasAnalytics
                  private let deps: any Dependencies

                  init(deps: any Dependencies) { self.deps = deps }
                }
                """#),
            .init(
              heading: "Static, generated: Needle",
              note:
                "Components declare what they need; a code generator checks at build time that an ancestor provides it. Scales to very large dependency trees without hand-threading initializers.",
              code: #"""
                import NeedleFoundation

                protocol ComposerDependency: Dependency {
                  var notes: any NoteStoring { get }
                }

                final class ComposerComponent: Component<ComposerDependency> {
                  var model: ComposerModel { ComposerModel(notes: dependency.notes) }
                }

                final class RootComponent: BootstrapComponent {
                  var notes: any NoteStoring { shared { ThanksVault.onDisk() } }
                  var composer: ComposerComponent { ComposerComponent(parent: self) }
                }
                // If no ancestor provides `notes`, the generator fails the build.
                """#),
            .init(
              heading: "Runtime: container with Swinject",
              note:
                "Register factories, resolve on demand. Flexible and familiar from other platforms, but dependencies are hidden and a missing registration only shows up at runtime.",
              code: #"""
                import Swinject

                let container = Container()
                container.register((any NoteStoring).self) { _ in ThanksVault.onDisk() }
                  .inObjectScope(.container)  // one shared instance
                container.register(ComposerModel.self) { resolver in
                  ComposerModel(notes: resolver.resolve((any NoteStoring).self)!)
                }

                let composer = container.resolve(ComposerModel.self)!  // crashes if not registered
                """#),
            .init(
              heading: "Runtime, keyed: swift-dependencies",
              note:
                "Dependencies are looked up by key with a live default. No passing them through every initializer: a type deep in the tree reads what it needs, and tests or previews override it in one place. The trade is that what a type depends on isn't in its initializer.",
              code: #"""
                import Dependencies

                // NoteStoring is Sendable (see the Contracts above), as DependencyKey requires.
                private enum NotesKey: DependencyKey {
                  static let liveValue: any NoteStoring = ThanksVault.onDisk()
                  static let testValue: any NoteStoring = ThanksVault.inMemory()
                }

                extension DependencyValues {
                  var notes: any NoteStoring {
                    get { self[NotesKey.self] }
                    set { self[NotesKey.self] = newValue }
                  }
                }

                @MainActor
                final class ComposerModel {
                  @Dependency(\.notes) var notes
                }

                // Test override, scoped to this operation only:
                let model = withDependencies { $0.notes = ThanksVault.inMemory() } operation: {
                  ComposerModel()
                }
                """#),
          ],
          footnote:
            ""
        ),
        moreComparisons: [
          .init(
            title: "Static vs runtime DI",
            columns: [
              Col(name: "Static", flow: [], note: "Init injection, Needle"),
              Col(name: "Runtime", flow: [], note: "Swinject, swift-dependencies"),
            ],
            rows: [
              Row(label: "Missing dependency", values: ["Build error", "Crash or silent default"]),
              Row(
                label: "Dependencies visible",
                values: ["In initializers / components", "Inside the container or key"]),
              Row(label: "Plumbing", values: ["More (or generated)", "Less"]),
              Row(
                label: "Test overrides",
                values: ["Pass fakes to init", "Re-register or override keys"]),
              Row(
                label: "Fits",
                values: [
                  "Large apps wanting safety at scale", "Fast iteration, SwiftUI-heavy code",
                ]),
            ])
        ])
    case .protocolOriented:
      PatternLesson(
        definition:
          "Protocol-oriented programming models shared behavior as protocols with default implementations in extensions, so value types gain behavior by conformance instead of inheriting from a base class.",
        scaleTitle: "Where it gets subtle",
        scaleBody: [
          "Dispatch: a method declared only in an extension, not in the protocol, dispatches statically. Calling it through the protocol type ignores a conformer's own version. It's a classic bug.",
          "some P is one concrete type fixed at compile time: specialized and fast. any P is an existential box (a runtime wrapper holding the value, type metadata and witness table) with dynamic dispatch and possible heap allocation. Default to some.",
          "Associated types make protocols powerful and awkward as values. Reach for generics or primary associated types (any Collection<Int>) before writing type erasers.",
          "Don't create a protocol per class \"for testing\". If there's one implementation and no seam is needed, skip the protocol.",
        ],
        comparison: .init(
          title: "Inheritance vs some P vs any P",
          columns: [
            Col(name: "Inheritance", flow: [], note: "class Base, override."),
            Col(name: "some P", flow: [], note: "Opaque, one type."),
            Col(name: "any P", flow: [], note: "Existential box."),
          ],
          rows: [
            Row(
              label: "Dispatch",
              values: [
                "Dynamic (vtable)", "Static when specialized, else witness table",
                "Dynamic (witness table)",
              ]),
            Row(label: "Mixed types in one array", values: ["Yes", "No", "Yes"]),
            Row(label: "Value types", values: ["No", "Yes", "Yes"]),
            Row(
              label: "Runtime cost", values: ["Reference semantics", "Lowest", "Box + indirection"]),
          ]),
        whenTitle: "When I reach for protocols",
        whenBullets: [
          ("A real seam", "Swapping storage, network or clock in tests and features."),
          ("Shared behavior across unrelated types", "Protocol plus extension defaults."),
          ("One implementation, no seam", "A concrete type. No protocol."),
        ],
        closing: [
          "Protocols are seams. Put them where you need to swap or test something, and nowhere else."
        ],
        example: .init(
          title: "Swift example: static dispatch trap and some vs any",
          intro: "Two protocol behaviors that surprise even experienced Swift engineers.",
          parts: [
            .init(
              heading: "Extension-only method trap + some vs any",
              note:
                "Methods missing from the protocol declaration dispatch statically through the existential, ignoring the concrete override.",
              code: #"""
                protocol NoteFormatting: Sendable {
                  func title(for note: ThankYouNote) -> String
                }

                extension NoteFormatting {
                  // Not declared in the protocol: dispatched STATICALLY when called via `any NoteFormatting`.
                  func badge() -> String { "default" }
                }

                struct WarmFormatter: NoteFormatting {
                  func title(for note: ThankYouNote) -> String { "Thanks, \(note.recipient)" }
                  func badge() -> String { "warm" }
                }

                // Prefer `some`: specialized at compile time, no existential heap box.
                func render<F: NoteFormatting>(_ note: ThankYouNote, with formatter: F) -> String {
                  formatter.title(for: note)
                }

                // Use `any` only when you genuinely need heterogeneous storage.
                let formatters: [any NoteFormatting] = [WarmFormatter()]
                // formatters[0].badge() returns "default", NOT "warm"!
                """#)
          ],
          footnote:
            "If a method should be customizable by conformers, declare it in the protocol itself."
        ))

    case .facadeModules:
      PatternLesson(
        definition:
          "A facade is a small public API in front of a complex subsystem. Putting the subsystem in its own module makes the facade the only thing outsiders can reach, so the compiler enforces the boundary.",
        scaleTitle: "What matters in practice",
        scaleBody: [
          "Without a module boundary a facade is a suggestion. Under deadline, someone imports the transport directly.",
          "DI frameworks alone (Swinject, Needle) can't hide internals inside the same module; real encapsulation comes from Swift module boundaries (`internal` or `package` access) and build-system visibility rules restricting Implementation targets to the composition root.",
          "Facades grow into god objects. Split by capability (notes, sync, catalog) instead of one API client with 80 methods.",
          "The facade is what you version. Behind it you can swap HTTP for gRPC, JSON for protobuf, one analytics SDK for another, or add caching without touching a single caller.",
        ],
        comparison: .init(
          title: "Facade vs adapter",
          columns: [
            Col(name: "Facade", flow: [], note: "Simplifies many types behind one."),
            Col(name: "Adapter", flow: [], note: "Converts one interface to another."),
          ],
          rows: [
            Row(label: "Purpose", values: ["Hide a subsystem", "Make incompatible types fit"]),
            Row(
              label: "In this app",
              values: ["PumpkinPatchClient, ThanksVault", "UIKitScreen (representable)"]),
          ]),
        whenTitle: "When I'd put a facade in a module",
        whenBullets: [
          (
            "Networking, persistence, analytics, payments",
            "Anything with more than one moving part."
          ),
          ("A subsystem another team owns", "The facade is the contract between teams."),
        ],
        closing: ["Make the boundary a compiler error, not a code-review comment."],
        example: .init(
          title: "Swift example: raw subsystem calls vs. a module facade",
          intro:
            "Without a facade, every caller knows about permissions, SQL, caches and framework errors.",
          parts: [
            .init(
              heading: "Before vs. after: hiding Contacts behind a facade",
              note:
                "Internal types (CNContactStore, SQLite cache, privacy filters) stay internal to the module; callers only see domain types and domain errors.",
              code: #"""
                // ❌ Before: every feature touches CNContactStore, cache and error mapping directly.
                // Changing privacy rules or storage means editing 15 callers.
                let store = CNContactStore()
                let keys = [CNContactGivenNameKey as CNKeyDescriptor]
                let raw = try store.unifiedContacts(matching: predicate, keysToFetch: keys)

                // ✅ After: one narrow public facade inside a ContactsModule.
                public struct ContactSummary: Sendable, Identifiable {
                  public let id: String
                  public let displayName: String
                }

                public enum ContactsError: Error, Sendable {
                  case permissionDenied
                  case unavailable
                }

                public protocol ContactsFacade: Sendable {
                  func search(_ query: String) async throws(ContactsError) -> [ContactSummary]
                }
                // CNContactStore, caches, and privacy rules stay `internal` inside ContactsModule.
                """#)
          ],
          footnote:
            "Split facades by capability (contacts, sync, billing) so no single facade grows into an 80-method god object."
        ))

    case .repository:
      PatternLesson(
        definition:
          "A repository gives the rest of the app a collection-like API for domain objects, such as notes() and save(_:), and hides where the data comes from: memory, disk or network. iOS code often calls it a store, service or client.",
        scaleTitle: "The questions it has to answer",
        scaleBody: [
          "Source of truth. Offline-first: local is truth and the network is sync. Online-first: the server is truth and local is a cache. Mixing both without a stated policy produces conflicting writes.",
          "Staleness. Pick an invalidation policy: TTL, server ETags, or push invalidation.",
          "Conflicts. Two devices edit the same note. Last-write-wins is simple and loses data; per-field merges or server versioning cost more.",
          "Concurrency. An actor serializes access, but awaits interleave: two saves can reach disk in one order and the cache in another. Track in-flight writes per id, or version each record and keep the newest.",
          "Don't leak storage types (managed objects, DTOs) through it. Return domain structs.",
        ],
        comparison: .init(
          title: "Online-first vs offline-first",
          columns: [
            Col(name: "Online-first", flow: [], note: "Server is the source of truth."),
            Col(name: "Offline-first", flow: [], note: "Device is the source of truth."),
          ],
          rows: [
            Row(
              label: "Write path",
              values: ["Request, then update cache", "Local write, then sync queue"]),
            Row(label: "Failure mode", values: ["Errors on bad network", "Conflicts to resolve"]),
            Row(label: "Fits", values: ["Feeds, search", "Notes, drafts, messages"]),
          ]),
        whenTitle: "When I'd add a repository",
        whenBullets: [
          ("Data from more than one source", "Cache plus disk plus network."),
          ("Offline support", "The repository owns the sync queue and the policy."),
          ("One API call, no caching", "A plain service is enough."),
        ],
        closing: [
          "In a system design round, the repository is where you answer the offline, caching and conflict questions. Say the policy out loud."
        ],
        example: .init(
          title: "Swift example: atomic local write + durable outbox",
          intro:
            "Offline-first repositories must keep the local record and its sync job in one transaction so a crash never leaves them out of sync.",
          parts: [
            .init(
              heading: "Actor repository with transactional outbox",
              note:
                "Separate NoteRepository and OutboxRepository break atomicity unless they share a transaction boundary.",
              code: #"""
                protocol DatabaseTransaction: Sendable {
                  func upsertNote(_ note: ThankYouNote) throws
                  func enqueueOutbox(noteID: UUID) throws
                }

                protocol LocalDatabase: Sendable {
                  func write(_ block: @Sendable (DatabaseTransaction) throws -> Void) async throws
                }

                actor OfflineNoteRepository {
                  private let db: any LocalDatabase

                  init(db: any LocalDatabase) {
                    self.db = db
                  }

                  func save(_ note: ThankYouNote) async throws {
                    try Task.checkCancellation()
                    // Both writes succeed or both roll back: a crash mid-save can't lose the outbox entry.
                    try await db.write { tx in
                      try tx.upsertNote(note)
                      try tx.enqueueOutbox(noteID: note.id)
                    }
                  }
                }
                """#)
          ],
          footnote:
            "A separate background worker drains the outbox with an idempotency key and exponential backoff."
        ))

    case .factory:
      PatternLesson(
        definition:
          "A factory creates objects so callers don't name the concrete type or know its dependencies.",
        scaleTitle: "What it buys you",
        scaleBody: [
          "Callers ask for a kind, not a type, so a new kind is one new type plus one line in the factory.",
          "One place knows how to build a screen and what it needs, so adding a dependency doesn't ripple through every call site.",
          "Return a fresh instance per call to avoid shared mutable state between screens or requests.",
          "Static factory methods (.onDisk(), .inMemory()) name intent better than overloaded initializers.",
          "A factory with one giant switch over every screen becomes a dumping ground. Split factories per feature.",
        ],
        comparison: .init(
          title: "Static factory vs factory type vs enum",
          columns: [
            Col(name: "Static factory", flow: [], note: "NoteStore.onDisk()"),
            Col(name: "Factory type", flow: [], note: "identifiers.make(from:)"),
            Col(name: "Enum", flow: [], note: "switch identifier"),
          ],
          rows: [
            Row(
              label: "Hides the concrete type",
              values: ["Sometimes", "Yes", "No, callers switch on it"]),
            Row(label: "Holds dependencies", values: ["No", "Yes", "No"]),
            Row(
              label: "Adding a kind",
              values: [
                "One method", "One type, one factory line", "Every switch, found by the compiler",
              ]),
          ]),
        whenTitle: "When I'd use each",
        whenBullets: [
          ("Several ways to configure one type", "Static factory methods."),
          ("Kinds only the service cares about", "A protocol plus a factory."),
          ("A small, fixed set callers branch on", "An enum."),
          ("Screens needing dependencies callers shouldn't see", "A factory per feature."),
        ],
        closing: [
          "Construction is where coupling hides. Centralize it and the rest of the code stays dumb."
        ],
        example: .init(
          title: "Swift example: an identifier factory and a checkout factory",
          intro:
            "The identifier factory hides which concrete type callers get. The checkout factory hides what a screen depends on.",
          parts: [
            .init(
              heading: "Callers never name the identifier type",
              note:
                "Login, invite and search only need an identifier the account service can look up. If each screen picks the type, each also picks its own parsing, and (415) 555-0100 typed on one screen and +14155550100 on another look up two different accounts. I use a protocol plus factory when only the service cares about the kind, and an enum when callers must branch on it.",
              code: #"""
                // ❌ Before: every caller parses input and names the concrete type.
                // Login, invite and search each copy this, each normalizing a little differently.
                let id: any UserIdentifier
                if input.contains("@") {
                  id = EmailIdentifier(input.lowercased())
                } else if input.allSatisfy({ $0.isNumber || $0 == "+" }) {
                  id = PhoneIdentifier(input)  // not E.164, so lookups miss
                } else {
                  id = UsernameIdentifier(input)
                }

                // ✅ After: the Accounts module exposes the protocol and the factory only.
                public protocol UserIdentifier: Sendable {
                  var lookupKey: String { get }  // what AccountService sends to the server
                }

                public struct UserIdentifierFactory {
                  let region: String  // turns local phone numbers into E.164

                  public func make(from raw: String) throws -> any UserIdentifier {
                    let input = raw.trimmingCharacters(in: .whitespaces)
                    if input.contains("@") { return try EmailIdentifier(input) }
                    if let phone = PhoneIdentifier(input, region: region) { return phone }
                    return try UsernameIdentifier(input)
                  }
                }

                // Internal: no screen can name or construct these.
                struct EmailIdentifier: UserIdentifier {
                  let lookupKey: String
                  init(_ raw: String) throws {
                    guard raw.contains(".") else { throw IdentifierError.invalid }
                    lookupKey = "email:" + raw.lowercased()
                  }
                }

                // Login, invite and search all read the same:
                let id = try identifiers.make(from: textField.text ?? "")
                let account = try await accounts.lookup(id)

                // ＋ A new kind (say, a passkey handle) is one new type plus one factory line; no screen changes.
                // ＋ Normalization lives in one place, so login and invite can't disagree about a number.
                // ＋ Tests feed raw strings to the factory; screen tests never need the concrete kinds.
                // － Kind-specific UI ("we texted you a code" vs "check your email") needs a `kind` on the
                //    protocol or a downcast, and either one leaks the types back to callers.
                // － With two or three fixed kinds that callers branch on, an enum is simpler and the
                //    compiler checks every switch.
                """#),
            .init(
              heading: "Callers pass only the cart ID",
              note:
                "Callers pass only runtime parameters (cartID); the factory supplies shared services and returns a fresh screen every time.",
              code: #"""
                // ❌ Before: every caller must hold and pass every downstream dependency.
                let vc = CheckoutViewController(
                  viewModel: CheckoutViewModel(
                    cartID: id, api: api, store: store, analytics: analytics, flags: flags
                  )
                )

                // ✅ After: feature factory owns shared dependencies; callers pass only runtime input.
                @MainActor
                final class CheckoutFactory {
                  private let api: any CheckoutAPI
                  private let store: any CartStoring
                  private let analytics: any AnalyticsTracking

                  init(api: any CheckoutAPI, store: any CartStoring, analytics: any AnalyticsTracking) {
                    self.api = api
                    self.store = store
                    self.analytics = analytics
                  }

                  func makeCheckout(cartID: String) -> UIViewController {
                    let vm = CheckoutViewModel(cartID: cartID, api: api, store: store, analytics: analytics)
                    return CheckoutViewController(viewModel: vm)
                  }
                }
                """#),
          ],
          footnote:
            "Keep factories focused on construction. A factory that hands out services has become a service locator."
        ))

    case .builder:
      PatternLesson(
        definition:
          "A builder assembles an object step by step and checks the combination once, at build().",
        scaleTitle: "When it earns its place",
        scaleBody: [
          "Rules that span settings: a POST needs an idempotency key, a custom host needs a pinned certificate. build() is the one moment to check them.",
          "Public SDKs read settings once at setup, so a property changed later is silently ignored. A builder makes the order explicit and returns an immutable result.",
          "Wrapping Objective-C APIs built on mutable objects: build into a private mutable copy and hand out an immutable one.",
          "In app code, a struct with default values covers most cases. Memberwise init already lets callers set only what they care about.",
          "A missing step fails at runtime in build(), not at compile time. Values that are always required belong in init.",
        ],
        comparison: .init(
          title: "Struct with defaults vs builder",
          columns: [
            Col(name: "Struct with defaults", flow: [], note: "Request(path:method:)"),
            Col(name: "Builder", flow: [], note: ".post().auth().build()"),
          ],
          rows: [
            Row(
              label: "Checks combinations", values: ["In init, all at once", "Once, at build()"]),
            Row(label: "Extra type to maintain", values: ["No", "Yes"]),
            Row(label: "Internals free to change", values: ["No, every property is API", "Yes"]),
          ]),
        whenTitle: "When I'd use each",
        whenBullets: [
          ("Few optional settings, no cross-field rules", "A struct with default values."),
          (
            "Rules that depend on a combination of settings",
            "A builder that checks them in build()."
          ),
          ("Public SDK configuration", "A builder that returns an immutable result."),
        ],
        closing: [
          "A builder is worth its second type only when build() has something to check."
        ],
        example: .init(
          title: "Swift example: an order request builder",
          intro:
            "The checkout screen sends this request when the user places the order.",
          parts: [
            .init(
              heading: "Every order request gets auth and an idempotency key",
              note:
                "The rules depend on the combination: any POST needs an idempotency key, so a retry after a timeout can't charge the card twice. build() checks them once, so no call site can skip one.",
              code: #"""
                // ❌ Before: each call site assembles the request and forgets a different step.
                var request = URLRequest(url: baseURL.appending(path: "orders"))
                request.httpMethod = "POST"
                request.httpBody = try JSONEncoder().encode(order)
                // No auth header, no Content-Type, no idempotency key.

                // ✅ After: callers say what they need; build() enforces the rules.
                struct RequestBuilder {
                  enum BuildError: Error { case missingAuth, missingIdempotencyKey }

                  private let path: String
                  private var method = "GET"
                  private var body: Data?
                  private var headers: [String: String] = [:]

                  init(_ path: String) { self.path = path }

                  func post(_ value: some Encodable) throws -> Self {
                    var copy = self
                    copy.method = "POST"
                    copy.body = try JSONEncoder().encode(value)
                    copy.headers["Content-Type"] = "application/json"
                    return copy
                  }

                  func auth(_ token: String) -> Self {
                    var copy = self
                    copy.headers["Authorization"] = "Bearer \(token)"
                    return copy
                  }

                  func idempotencyKey(_ key: UUID) -> Self {
                    var copy = self
                    copy.headers["Idempotency-Key"] = key.uuidString
                    return copy
                  }

                  func build(baseURL: URL) throws -> URLRequest {
                    guard headers["Authorization"] != nil else { throw BuildError.missingAuth }
                    if method == "POST", headers["Idempotency-Key"] == nil {
                      throw BuildError.missingIdempotencyKey
                    }
                    var request = URLRequest(url: baseURL.appending(path: path))
                    request.httpMethod = method
                    request.httpBody = body
                    request.allHTTPHeaderFields = headers
                    return request
                  }
                }

                // In CheckoutViewModel.placeOrder(): the call site reads like the request it sends.
                let request = try RequestBuilder("orders")
                  .post(order)
                  .auth(session.token)
                  .idempotencyKey(order.id)
                  .build(baseURL: api.baseURL)
                """#)
          ],
          footnote:
            "The path goes in init, so the compiler catches a missing one. build() checks only the rules that depend on a combination."
        ))

    case .serviceVsSingleton:
      PatternLesson(
        definition:
          "A singleton is a type with one globally reachable instance (static let shared). A service is a capability behind a protocol that's passed to whoever needs it. You can have exactly one instance of a service without making it global.",
        scaleTitle: "Why .shared hurts at scale",
        scaleBody: [
          "Hidden dependencies: a function that calls .shared hides its needs from its signature—the same issue hits dynamic DI when resolved inside feature classes (though TaskLocal tools like swift-dependencies isolate parallel tests, unlike a global container). Confine containers to the composition root.",
          "Test pollution: shared state survives between tests and makes them order-dependent. Parallel test execution makes it worse.",
          "Lifetime: a singleton lives forever. Clearing a global cache at logout can race a background save, and user A's data lands in user B's session. Scope user data to a session object that is dropped on logout.",
          "Scoped singletons via DI: containers like Needle (shared {} on LoggedInComponent) or Swinject (.container on an AccountContainer) give you one shared instance per scope with protocol decoupling. Drop the account scope on logout and every scoped singleton deallocates together.",
          "Dependency direction: .shared lets infrastructure quietly reach up into product singletons (NetworkClient calling UserSession.shared), creating dependency cycles. With DI, dependencies stay unidirectional—infra defines a tiny protocol like AuthTokenProviding, and the composition root injects the product implementation.",
          "Migration doesn't need a rewrite: add a protocol, conform the singleton, inject it with a default argument, then move call sites one at a time. Pair default arguments with a SwiftLint rule or deprecation warning so new callers don't reintroduce .shared.",
        ],
        comparison: .init(
          title: "Singleton vs injected service vs session scope",
          columns: [
            Col(name: "Singleton", flow: [], note: "static let shared"),
            Col(name: "Injected", flow: [], note: "init(counter:)"),
            Col(name: "Session scope", flow: [], note: "Per-user graph"),
          ],
          rows: [
            Row(label: "Testable in isolation", values: ["No", "Yes", "Yes"]),
            Row(label: "Lifetime", values: ["Process", "Owner's choice", "Login to logout"]),
            Row(label: "Multiple accounts", values: ["Breaks", "Possible", "Natural"]),
          ]),
        whenTitle: "When a singleton is fine",
        whenBullets: [
          (
            "System-owned services at the edges",
            "FileManager.default. URLSession.shared is fine for simple fetches, but it shares cookies, cache and credentials, so give user-scoped traffic its own configured session."
          ),
          ("Anything holding user data", "Session-scoped, injected."),
        ],
        closing: ["One instance is fine. Global access is the problem."],
        example: .init(
          title: "Swift example: global singleton race vs. session scope",
          intro:
            "A singleton lives as long as the process, so logout can race a background save and leak user A's data into user B's session.",
          parts: [
            .init(
              heading: "Before vs. after: session-scoped service + migration ratchet",
              note:
                "Scoping services to a UserSession object makes logout clean by construction: drop the session and its graph is gone.",
              code: #"""
                // ❌ Before: hidden dependency, global mutable state, breaks parallel tests & logout.
                final class DraftCache {
                  static let shared = DraftCache()
                  var drafts: [String] = []
                }

                // ✅ After: protocol + session-scoped instance (one per login, dropped on logout).
                protocol DraftStoring: Sendable {
                  func save(_ draft: String) async
                }

                actor UserDraftStore: DraftStoring {
                  private var drafts: [String] = []
                  func save(_ draft: String) { drafts.append(draft) }
                }

                // Incremental migration: default argument + deprecation ratchet so new callers don't add .shared.
                final class ComposerVM {
                  private let store: any DraftStoring
                  init(store: any DraftStoring) { self.store = store }
                }
                """#)
          ],
          footnote:
            "Pair default-argument migrations with a SwiftLint rule or @available(*, deprecated) on .shared so the migration actually finishes."
        ))

    case .decoupledLayers:
      PatternLesson(
        definition:
          "Decoupled layers split a large iOS app into three unidirectional tiers—Features → ProductPlatform (Product Infra) → Platform (Core Infra)—wired together only at the Composition Root via DI and facades.",
        scaleTitle: "How the three layers stay clean at scale",
        scaleBody: [
          "Platform / Core Infra (bottom) has zero product knowledge: networking, SQLite/Core Data, analytics SDK wrappers, logging, media and feature flags. It never imports a Feature or calls a product singleton.",
          "ProductPlatform / Product Infra (middle) holds shared product code used by 2+ features: design system, shared UI components, domain models and service protocols (AnalyticsTracking, MessageStoring). Features depend on this layer only.",
          "Features (top) never import Platform directly—no raw URLSession, SQLite or Firebase SDK inside feature code. If Infra needs product data (like an auth token), Infra defines a tiny protocol (AuthTokenProviding) injected from the root.",
          "Map storage and transport types at the boundary: Core Data NSManagedObject or JSON DTOs become plain Sendable domain structs before reaching ViewModels.",
          "Enforce layer direction with SwiftPM or Bazel modules (not folders) so an illegal import from Feature to Infra fails to compile, while skipping formal packages on a tiny prototype.",
        ],
        comparison: .init(
          title: "The three app layers",
          columns: [
            Col(name: "Features", flow: [], note: "Product flows (top)."),
            Col(name: "ProductPlatform", flow: [], note: "Product infra (middle)."),
            Col(name: "Platform / Infra", flow: [], note: "Core infra (bottom)."),
          ],
          rows: [
            Row(
              label: "Contains",
              values: [
                "Chat, Feed, Checkout screens",
                "Design system, domain models, ports",
                "Networking, SQLite, Analytics SDK, logging",
              ]),
            Row(
              label: "May import",
              values: [
                "ProductPlatform + feature interfaces",
                "Foundation, UIKit/SwiftUI",
                "Foundation, OS frameworks, vendor SDKs",
              ]),
            Row(
              label: "Forbidden",
              values: [
                "Importing Platform or sibling Impls",
                "Importing any Feature",
                "Product logic or product .shared calls",
              ]),
          ]),
        whenTitle: "When I'd layer formally",
        whenBullets: [
          (
            "Production apps with 2+ features sharing networking, DB, analytics and design system",
            "Three-tier modules (Features → ProductPlatform → Platform) wired at one Composition Root."
          ),
          (
            "Multi-team apps swapping vendors or backends (analytics, SQLite/Core Data, HTTP/gRPC)",
            "Strict module boundaries + facades so swaps never touch feature code."
          ),
          (
            "Early prototypes or 2-screen apps",
            "Logical folders first; promote to SwiftPM modules when build times or team boundaries earn it."
          ),
        ],
        closing: [
          "Layers aren't about neatness. They enforce one-way dependencies so infra and features evolve independently without circular breakage."
        ],
        example: .init(
          title: "Swift example: 3-tier layering with Facades + DI at the Composition Root",
          intro:
            "Features talk only to ProductPlatform protocols; Platform/Infra implements them with zero product imports, and CompositionRoot wires everything.",
          parts: [
            .init(
              heading: "ProductPlatform (ports) + Platform/Infra (adapters) + CompositionRoot",
              note:
                "Notice how Infra stays unidirectional: when NetworkClient needs an auth token, it defines AuthTokenProviding instead of reaching up into a product singleton.",
              code: #"""
                // ── Layer 2: ProductPlatform (shared models + service protocols) ──
                public struct Message: Sendable, Identifiable {
                  public let id: UUID
                  public let body: String
                }
                public protocol MessageStoring: Sendable { func save(_ msg: Message) async throws }
                public protocol AnalyticsTracking: Sendable { func track(_ event: String) }

                // ── Layer 3: Platform / Core Infra (zero product imports) ──
                public protocol AuthTokenProviding: Sendable { func bearerToken() async -> String? }

                public final class SQLiteMessageStore: MessageStoring {
                  public func save(_ msg: Message) async throws { /* maps struct <-> SQLite row */ }
                }
                public final class VendorAnalyticsAdapter: AnalyticsTracking {
                  public func track(_ event: String) { /* wraps third-party SDK */ }
                }

                // ── Layer 1: Feature (imports ProductPlatform ONLY—never Platform/Infra) ──
                @MainActor
                public final class ChatViewModel {
                  private let store: any MessageStoring
                  private let analytics: any AnalyticsTracking
                  public init(store: any MessageStoring, analytics: any AnalyticsTracking) {
                    self.store = store
                    self.analytics = analytics
                  }
                }

                // ── App CompositionRoot (the ONLY target importing Features + Infra) ──
                let chatVM = ChatViewModel(store: SQLiteMessageStore(), analytics: VendorAnalyticsAdapter())
                """#)
          ],
          footnote:
            "Because ChatViewModel never imports SQLite or the analytics SDK, you can swap storage or analytics vendors in one line at the Composition Root."
        ))

    case .featureModules:
      PatternLesson(
        definition:
          "Feature modularization splits an app into modules per feature, each with a small interface module and an implementation module. Features depend on each other's interfaces; implementations only meet at the composition root.",
        scaleTitle: "What you gain and what it costs",
        scaleBody: [
          "Build times: changing one feature's implementation rebuilds that module and the app, not every feature that uses it.",
          "Ownership: modules map to teams, and module APIs make cross-team changes explicit and reviewable.",
          "Preview apps: build and run one feature with fakes in seconds, without launching the whole app.",
          "Costs: Package.swift plumbing, cross-module refactors, and \"public\" everywhere. Watch for a Core module everything imports; touching it rebuilds the world.",
          "Linking matters: many dynamic frameworks slow dyld cold launch; prefer static linking or Xcode Mergeable Libraries for feature modules.",
          "Extensions force early sharing: even a small app with WidgetKit, ShareExtension or AppIntents needs a shared module so models and storage aren't duplicated across targets.",
          "Right-size granularity: one module per screen (hundreds of tiny targets) slows SwiftPM resolution and adds public boilerplate; aim for one module per owned capability or product surface.",
          "Cost of waiting too long: extracting modules from a mature monolith is expensive—implicit cross-feature imports, shared extensions and Bundle.main lookups tangle fast. Even on a small team, start with 2–3 coarse modules (App, ProductPlatform, Infra) if you know the app will grow.",
          "Build systems (Bazel): remote caching and strict target visibility slash incremental build times at 50+ engineers, but add real dev-productivity overhead—BUILD files, rules_xcodeproj sync, and dedicated build-infra ownership. Stick to Xcode and SwiftPM until build pain earns it.",
          "AI-assisted development: narrow feature modules let agents read one package, edit locally and run fast unit tests without loading the monolith. Over-splitting into tiny targets backfires—agents burn context chasing public APIs and Package.swift or BUILD edits across six modules.",
        ],
        comparison: .init(
          title: "Monolith vs layer modules vs feature modules",
          columns: [
            Col(name: "Monolith", flow: [], note: "One app target."),
            Col(name: "Layer modules", flow: [], note: "UI / Domain / Data."),
            Col(name: "Feature modules", flow: [], note: "Interface + impl per feature."),
          ],
          rows: [
            Row(label: "Incremental builds", values: ["Slow", "Better", "Best"]),
            Row(label: "Team ownership", values: ["Blurry", "By layer", "By feature"]),
            Row(label: "Setup cost", values: ["None", "Moderate", "Highest"]),
          ]),
        whenTitle: "When I'd modularize by feature",
        whenBullets: [
          (
            "Three or more teams, or slow incremental builds",
            "Interface plus implementation modules so edits rebuild one feature instead of the whole app."
          ),
          (
            "One small team",
            "Layer modules or folders: Package.swift plumbing and public APIs cost more than they save."
          ),
        ],
        closing: [
          "Modularize along ownership lines. A module boundary no team owns is just friction."
        ],
        example: .init(
          title: "Swift example: circular feature imports vs. interface modules",
          intro:
            "Splitting each feature into a tiny Interface module and an Implementation module breaks cycles and keeps incremental builds fast.",
          parts: [
            .init(
              heading: "Interface + Implementation + Composition Root",
              note:
                "FeedFeature imports ProfileInterface, never ProfileImpl—so editing ProfileImpl does not recompile FeedFeature.",
              code: #"""
                // Module: ProfileInterface (tiny, rarely changes)
                @MainActor
                public protocol ProfileBuilding {
                  func makeProfile(userID: String) -> UIViewController
                }

                // Module: FeedImpl (imports ProfileInterface only—NOT ProfileImpl)
                @MainActor
                public final class FeedCoordinator {
                  private let profileBuilder: any ProfileBuilding
                  public init(profileBuilder: any ProfileBuilding) {
                    self.profileBuilder = profileBuilder
                  }
                  func didTapAuthor(_ id: String) {
                    let vc = profileBuilder.makeProfile(userID: id)
                    nav.pushViewController(vc, animated: true)
                  }
                }

                // Module: App (Composition Root—the ONLY target importing both Impl modules)
                let feed = FeedCoordinator(profileBuilder: ProfileBuilderImpl(api: api))
                """#)
          ],
          footnote:
            "Keep Interface modules narrow per domain; one giant CoreInterfaces module imported by everyone rebuilds the whole app on every PR."
        ),
        moreComparisons: [
          .init(
            title: "Realistic Swift module count by team and app scale",
            columns: [
              Col(name: "Module count", flow: [], note: ""),
              Col(name: "Practical structure", flow: [], note: ""),
            ],
            rows: [
              Row(
                label: "1–3 engineers, early app",
                values: [
                  "1–3 modules",
                  "App target + folders; extract a shared target only for Widgets/Extensions.",
                ]),
              Row(
                label: "5–15 engineers, growing app",
                values: [
                  "5–12 modules",
                  "Core Infra, ProductPlatform (models/UI/ports), plus high-churn features; split Interface only when features call each other.",
                ]),
              Row(
                label: "15–60 engineers, multi-team",
                values: [
                  "15–50 modules",
                  "FeatureInterface + FeatureImpl per owned surface, narrow domain interfaces, static linking or Mergeable Libraries.",
                ]),
              Row(
                label: "100+ engineers, mega-app",
                values: [
                  "100+ modules",
                  "Bazel or Tuist + remote build cache, target visibility rules, standalone feature preview apps.",
                ]),
            ])
        ])

    case .delegate:
      PatternLesson(
        definition:
          "Delegation lets an object hand off decisions or report events to one other object through a protocol. The delegating object holds its delegate weakly so the two don't retain each other.",
        scaleTitle: "What bites in practice",
        scaleBody: [
          "Always weak var delegate, with an AnyObject-constrained protocol. A strong delegate is a retain cycle.",
          "An optional delegate with optional methods creates a silent \"nobody answered\" path. If an answer is required, take a closure or a non-optional dependency in init.",
          "Name methods with the source first, picker(_:didPick:), so one object can delegate for several sources.",
          "Only one listener. If several parts of the app care, you want pub/sub or an observable model.",
        ],
        comparison: .init(
          title: "Delegate vs closure vs pub/sub",
          columns: [
            Col(name: "Delegate", flow: [], note: "Protocol, weak."),
            Col(name: "Closure", flow: [], note: "onPick: (Pumpkin) -> Void"),
            Col(name: "Pub/sub", flow: [], note: "Subject or notification."),
          ],
          rows: [
            Row(label: "Listeners", values: ["One", "One", "Many"]),
            Row(
              label: "Several related events",
              values: ["Natural", "One closure each", "Event enum"]),
            Row(
              label: "Retain-cycle risk",
              values: ["If not weak", "Capture lists", "Token lifetime"]),
          ]),
        whenTitle: "When I'd use a delegate",
        whenBullets: [
          ("A component with several related callbacks", "Delegate, UIKit style."),
          ("One callback", "A closure."),
          ("Broadcasts", "Pub/sub or an observable model."),
        ],
        closing: ["Delegates are for conversations, pub/sub is for broadcasts."],
        example: .init(
          title: "Swift example: retain-cycle delegate vs. weak AnyObject protocol",
          intro:
            "A strong delegate creates a retain cycle whenever the parent holds the child and the child holds the parent as its delegate.",
          parts: [
            .init(
              heading: "Before vs. after: weak delegate + source-first naming",
              note:
                "Constrain the protocol to AnyObject so `weak var` compiles; pass the sender first so one parent can distinguish multiple pickers.",
              code: #"""
                // ❌ Before: strong reference -> ParentVC retains PickerVC retains ParentVC (leaks).
                protocol LeakyPickerDelegate { func didPick(_ item: String) }
                final class LeakyPickerVC: UIViewController {
                  var delegate: (any LeakyPickerDelegate)?  // STRONG!
                }

                // ✅ After: AnyObject + weak var breaks the cycle.
                @MainActor
                protocol PumpkinPickerDelegate: AnyObject {
                  func picker(_ picker: PumpkinPickerVC, didPick item: String)
                  func pickerDidCancel(_ picker: PumpkinPickerVC)
                }

                final class PumpkinPickerVC: UIViewController {
                  weak var delegate: (any PumpkinPickerDelegate)?

                  func userSelected(_ item: String) {
                    delegate?.picker(self, didPick: item)
                  }
                }
                """#)
          ],
          footnote:
            "If a component only has one callback (no multi-event conversation), a plain closure `onPick: (String) -> Void` is lighter."
        ))

    case .pubSub:
      PatternLesson(
        definition:
          "Publish/subscribe decouples senders from receivers: a publisher emits events to a channel, and any number of subscribers react without the publisher knowing who they are.",
        scaleTitle: "What gets hard",
        scaleBody: [
          "You can't see who's listening by reading the code. Debugging becomes searching for notification names and subjects.",
          "Threading: NotificationCenter delivers on the posting thread; Combine on the upstream's scheduler. UI subscribers must hop to the main actor.",
          "Lifetime: block-based observers return a token you must keep; Combine subscriptions die with their AnyCancellable. Forget either and you leak or silently stop receiving.",
          "Ordering: subscribers run in an unspecified order and can trigger further events. Never depend on that order.",
          "Type safety: before iOS 26, notification names and userInfo dictionaries were untyped. iOS 26 adds typed messages (`NotificationCenter.MainActorMessage`, `AsyncMessage`); otherwise prefer typed subjects or AsyncStream.",
        ],
        comparison: .init(
          title: "NotificationCenter vs Combine vs AsyncStream",
          columns: [
            Col(name: "NotificationCenter", flow: [], note: "System-wide, untyped."),
            Col(name: "Combine", flow: [], note: "Typed, operators."),
            Col(name: "AsyncStream", flow: [], note: "for await, structured."),
          ],
          rows: [
            Row(label: "Type safety", values: ["userInfo dictionary", "Typed", "Typed"]),
            Row(
              label: "Cancellation",
              values: ["Remove observer", "AnyCancellable", "Task cancellation"]),
            Row(label: "Multiple subscribers", values: ["Yes", "Yes", "One per stream"]),
          ]),
        whenTitle: "When I'd use pub/sub",
        whenBullets: [
          ("App-wide events", "Sign-out, settings changed, note saved."),
          ("System events", "Keyboard, app lifecycle (NotificationCenter)."),
          ("A single consumer", "A delegate, closure or async sequence instead."),
        ],
        closing: [
          "Use it for broadcasts, and keep the event types typed and few.",
          "One-way data flow needs no framework. One owner holds the state, events come in through methods or a channel, and state goes out through Observation or a stream. Keeping transitions in that one owner means an invalid one, like a double send while saving, is guarded once.",
        ],
        example: .init(
          title: "Swift example: untyped NotificationCenter vs. typed AsyncStream",
          intro:
            "Untyped userInfo dictionaries crash or silently fail on renames, and NotificationCenter delivers on the posting thread.",
          parts: [
            .init(
              heading: "Before vs. after: typed broadcast with automatic Task cancellation",
              note:
                "For app-wide events, a typed AsyncStream or NotificationCenter.notifications(named:) ties subscription lifetime to a Task.",
              code: #"""
                // ❌ Before: untyped dictionary, wrong thread, forgotten token leaks observer.
                NotificationCenter.default.addObserver(forName: .init("noteSaved"), object: nil, queue: nil) { note in
                  let saved = note.userInfo?["note"] as? ThankYouNote  // untyped, runs on posting thread!
                  self.updateBanner(saved)                             // potential background UI crash
                }

                // ✅ After: typed payload + MainActor delivery + lifetime tied to Task.
                func observeSavedNotes(
                  stream: AsyncStream<ThankYouNote>,
                  onUpdate: @escaping @MainActor (ThankYouNote) -> Void
                ) -> Task<Void, Never> {
                  Task { @MainActor in
                    for await note in stream {
                      onUpdate(note)  // typed, main-actor safe, stops when Task cancels
                    }
                  }
                }
                """#)
          ],
          footnote:
            "On iOS 26+, NotificationCenter.MainActorMessage also provides compile-time typed, main-actor notifications."
        ))

    case .completionHandler:
      PatternLesson(
        definition:
          "A completion handler is an escaping closure an asynchronous API calls when its work finishes, usually with a Result. The contract is: call it exactly once, on every path.",
        scaleTitle: "Why it's error-prone",
        scaleBody: [
          "Nothing enforces exactly-once. A missing return after calling completion fires it twice; an early return without calling it leaves a spinner forever.",
          "Which thread? Undocumented callback threads mean someone updates UI off the main thread.",
          "Escaping closures capture strongly by default. Use [weak self] when the callee can outlive the caller.",
          "Sequential calls nest into a pyramid, and error handling repeats at every level.",
        ],
        comparison: .init(
          title: "Completion handler vs async/await",
          columns: [
            Col(name: "Completion", flow: [], note: "Callback convention."),
            Col(name: "async/await", flow: [], note: "Language feature."),
          ],
          rows: [
            Row(label: "Exactly once", values: ["By convention", "Guaranteed by the compiler"]),
            Row(label: "Errors", values: ["Result in each callback", "throws / try"]),
            Row(label: "Cancellation", values: ["Manual", "Task cancellation"]),
            Row(label: "Threading", values: ["Documented, hopefully", "Actor isolation"]),
          ]),
        whenTitle: "When I'd still write one",
        whenBullets: [
          ("Objective-C interop or old deployment targets", "Completion handlers."),
          ("New Swift code", "async/await, with continuations to wrap what's left."),
        ],
        closing: [
          "Every path calls completion once. Use defer or a single exit if you have to keep the style."
        ],
        example: .init(
          title: "Swift example: double-callback bug vs. checked continuation",
          intro:
            "Completion handlers rely on convention: forgetting `return` fires the callback twice, and an early `guard` leaves callers hanging forever.",
          parts: [
            .init(
              heading: "Before vs. after: broken callback vs. async wrapper",
              note:
                "Wrap legacy callback APIs once at the boundary with withCheckedThrowingContinuation, which traps on double-resume in debug.",
              code: #"""
                // ❌ Before: two classic bugs in one function.
                func fetchNote(id: String, completion: @escaping (Result<ThankYouNote, Error>) -> Void) {
                  guard !id.isEmpty else { return }  // Bug 1: completion NEVER called -> spinner hangs!
                  api.get(id) { data, error in
                    if let error {
                      completion(.failure(error))    // Bug 2: forgot `return` -> calls completion TWICE!
                    }
                    completion(.success(decode(data)))
                  }
                }

                // ✅ After: wrap the legacy callback once and expose async throws to Swift callers.
                func fetchNote(id: String) async throws -> ThankYouNote {
                  try await withCheckedThrowingContinuation { continuation in
                    legacyFetchNote(id: id) { result in
                      continuation.resume(with: result)  // runtime trap if resumed twice
                    }
                  }
                }
                """#)
          ],
          footnote:
            "Never call completion handlers without documenting which queue/actor they run on."
        ))

    case .promisesAsync:
      PatternLesson(
        definition:
          "Futures and promises turn \"call me back\" into a value that represents a result arriving later. Swift's async/await makes that part of the language: an async function suspends, then returns or throws exactly once.",
        scaleTitle: "What staff engineers watch for",
        scaleBody: [
          "Why teams built Promises in Obj-C and early Swift: libraries like Bolts, FBLPromises, PromiseKit or in-house Promise<T> were syntactic sugar over callback pyramids—flattening .then chains, unifying .catch error propagation, and enforcing single-settlement.",
          "What broke with custom Promises: no built-in cancellation (requiring bolted-on tokens), hidden GCD queue hops and retain cycles in .then closures, opaque dispatch stack traces, and years of maintaining an in-house library that eventually has to bridge to async/await.",
          "Why Promise stack traces broke: in A().then { B() }.then { C() }, A() returns immediately and pops its stack frame. When C() crashes on a new GCD turn, you only see libdispatch → Promise.fulfill—with zero trace of A(), B(), or the caller.",
          "Why async/await fixes debugging: Swift Concurrency chains suspended frames as linked AsyncContext records in the runtime, so Xcode, LLDB and crash reports stitch a readable async backtrace across await suspension points even across thread hops.",
          "Bridging: wrap callback APIs with withCheckedThrowingContinuation. It traps on a double resume and logs if never resumed. Unsafe continuations remove those checks.",
          "Cancellation is cooperative. Cancelling a Task doesn't stop the callback API underneath; use withTaskCancellationHandler to cancel the real work.",
          "Task {} is unstructured: no automatic cancellation, and it inherits the current actor. Prefer async let and task groups, and .task in SwiftUI so work dies with the view.",
          "Actor reentrancy: across an await inside an actor, state can change. Re-check invariants after every suspension point.",
        ],
        comparison: .init(
          title: "Future vs async/await vs AsyncSequence",
          columns: [
            Col(name: "Future", flow: [], note: "Combine, one value."),
            Col(name: "async/await", flow: [], note: "One value, language-level."),
            Col(name: "AsyncSequence", flow: [], note: "Many values over time."),
          ],
          rows: [
            Row(label: "Values", values: ["One", "One", "Many"]),
            Row(
              label: "Cancellation",
              values: ["Cancel subscription", "Task cancellation", "Cancel the consuming task"]),
            Row(label: "Errors", values: ["Failure type", "throws", "throws per element"]),
          ]),
        whenTitle: "What I'd use",
        whenBullets: [
          ("New one-shot async work", "async/await."),
          ("Streams of values", "AsyncSequence, or Combine where you need operators."),
          ("Legacy callback APIs", "Wrap once in a checked continuation."),
        ],
        closing: [
          "Structured concurrency is the point: work that can't outlive its scope can't leak."
        ],
        example: .init(
          title: "Swift example: forwarding Task cancellation + structured async let",
          intro:
            "Cancelling a Swift Task does not automatically cancel a wrapped callback API unless you wire withTaskCancellationHandler.",
          parts: [
            .init(
              heading: "Cooperative cancellation bridge + parallel structured fetch",
              note:
                "withTaskCancellationHandler cancels the underlying URLSessionTask immediately; async let auto-cancels sibling fetches if one throws.",
              code: #"""
                // ✅ Forward Swift Task cancellation to an underlying callback-based request.
                func downloadData(from url: URL, session: URLSession) async throws -> Data {
                  let box = TaskBox()  // thread-safe holder for URLSessionDataTask
                  return try await withTaskCancellationHandler {
                    try await withCheckedThrowingContinuation { continuation in
                      let task = session.dataTask(with: url) { data, _, error in
                        if let error { continuation.resume(throwing: error) }
                        else { continuation.resume(returning: data ?? Data()) }
                      }
                      box.set(task)
                      task.resume()
                    }
                  } onCancel: {
                    box.cancel()  // stops network transfer instead of leaking bandwidth
                  }
                }

                // ✅ Structured parallelism: if either call throws, the sibling is cancelled automatically.
                func loadDashboard(userID: String) async throws -> (Profile, [ThankYouNote]) {
                  async let profile = api.fetchProfile(userID)
                  async let notes = api.fetchNotes(userID)
                  return try await (profile, notes)
                }
                """#)
          ],
          footnote:
            "Prefer URLSession.shared.data(from:) when available; use this bridge pattern for legacy or third-party callback SDKs."
        ))

    case .concurrency:
      PatternLesson(
        definition:
          "Swift concurrency replaces queues and locks with isolation. Mutable state belongs to exactly one isolation domain (the main actor, an actor, or a single task), values that cross between domains must be Sendable, and async work forms a tree of tasks that can be cancelled. In Swift 6 language mode the compiler enforces this, so data races become build errors.",
        scaleTitle: "What still goes wrong after it compiles",
        scaleBody: [
          "Reentrancy. An actor runs one job at a time, but every await is a suspension point where other calls can run. Read state, await, then write it back, and you've built a race the compiler can't see. Re-check after each await or keep the critical section synchronous.",
          "Cancellation is cooperative. Cancelling a task only sets a flag; Task.sleep and many system APIs throw CancellationError, but your own loops and callback bridges must check Task.isCancelled or use withTaskCancellationHandler.",
          "Out-of-order results. Start one task per keystroke without cancelling the last, and a slow early response overwrites a fast later one. Hold the task handle, cancel it, and check for cancellation before publishing.",
          "Where work runs. `Task {}` inherits the current actor. In Swift 6.2 (approachable concurrency), a nonisolated async function also runs on the caller's actor, and only `@concurrent` moves CPU work off it. Before 6.2, nonisolated async functions hopped off automatically.",
          "Not every lock needs an actor. For a small piece of synchronous state, `Mutex` (iOS 18) or `OSAllocatedUnfairLock` avoids forced async and reentrancy.",
          "Migration noise. Turn on strict checking module by module. Approachable concurrency settings (default main-actor isolation for app targets, nonisolated async functions running on the caller's actor) cut the noise a lot for UI code.",
          "Escape hatches. @unchecked Sendable, nonisolated(unsafe) and @preconcurrency each need a written invariant and a plan to remove them.",
        ],
        comparison: .init(
          title: "GCD vs Swift concurrency",
          columns: [
            Col(name: "GCD", flow: [], note: "Queues, closures, locks."),
            Col(name: "Swift concurrency", flow: [], note: "Actors, async/await, tasks."),
          ],
          rows: [
            Row(
              label: "Data races",
              values: ["Found in testing, maybe", "Compile errors in Swift 6 mode"]),
            Row(label: "Cancellation", values: ["Manual flags", "Built into the task tree"]),
            Row(
              label: "Thread explosion",
              values: ["Possible with blocking work", "Cooperative pool sized to cores"]),
            Row(
              label: "Main-thread UI",
              values: ["Dispatch to the main queue by hand", "@MainActor, checked by the compiler"]),
          ]),
        whenTitle: "How I use it",
        whenBullets: [
          ("UI state", "@MainActor view models and models; the default for app targets."),
          (
            "Shared mutable state off the main thread",
            "An actor, with synchronous critical sections."
          ),
          (
            "Parallel work",
            "async let for a fixed number of calls, a task group for a dynamic number."
          ),
          ("Bridging", "Task {} from sync code, with a stored handle you cancel."),
        ],
        closing: [
          "Swift 6 removes data races, not logic races. The interview follow-ups are almost always reentrancy, cancellation and where work actually runs, so have one concrete example of each."
        ],
        example: .init(
          title: "Swift example: cancel stale work, survive reentrancy",
          intro: "Two bugs that compile fine in Swift 6, and their fixes.",
          parts: [
            .init(
              heading: "Cancel the previous search",
              note:
                "The live demo in this app is exactly this. Turn cancellation off to see the bug.",
              code: #"""
                @MainActor @Observable
                final class SearchModel {
                  private(set) var results: [Item] = []
                  private(set) var errorMessage: String?
                  private var task: Task<Void, Never>?

                  func queryChanged(_ text: String) {
                    task?.cancel()  // a newer query supersedes the old one
                    errorMessage = nil
                    task = Task {
                      do {
                        let found = try await api.search(text)
                        guard !Task.isCancelled else { return }  // superseded while awaiting
                        results = found
                      } catch is CancellationError {
                        // Superseded by a newer keystroke: stay quiet.
                      } catch {
                        guard !Task.isCancelled else { return }
                        errorMessage = "Search failed. Try again."
                      }
                    }
                  }
                }
                """#),
            .init(
              heading: "Actor reentrancy",
              note:
                "Two calls for the same image both miss the cache, then both download. Store the in-flight task, not just the result.",
              code: #"""
                actor ImageCache {
                  private var cache: [URL: Task<Image, Error>] = [:]

                  func image(for url: URL) async throws -> Image {
                    if let existing = cache[url] { return try await existing.value }
                    let task = Task { try await download(url) }
                    cache[url] = task  // recorded BEFORE the await, so a reentrant call reuses it
                    do {
                      return try await task.value
                    } catch {
                      cache[url] = nil  // never cache a failure; the next call retries
                      throw error
                    }
                  }
                  // Note: an unstructured Task keeps downloading even if all callers cancel.
                  // Track waiter counts if fast-scroll cancellation matters, and bound cache size
                  // (LRU or NSCache + memory warning eviction) so it can't grow forever.
                }
                """#),
          ],
          footnote: ""
        ))

    case .declarative:
      PatternLesson(
        definition:
          "Declarative code describes what result you want rather than step-by-step mutations—seen across Swift in collection transforms (filter/map), @resultBuilder (RegexBuilder, Package.swift), and SwiftUI, where a View struct is a cheap description of UI for a given state.",
        scaleTitle: "What matters in real apps",
        scaleBody: [
          "Structs vs. UIView classes: a SwiftUI View struct is a tiny stack-allocated description diffed by AttributeGraph to update persistent render nodes—cheaper than heap UIView + CALayer hierarchies. SwiftUI gets expensive on heavy body work, coarse invalidation storms, or full UIHostingController cells.",
          "Identity drives everything. Structural identity (if/else branches) and explicit identity (.id, ForEach ids) decide whether state is kept or reset. Unstable ids reset state and break animations.",
          "Where UIKit still wins: high-throughput custom UICollectionViewLayout feeds, TextKit 2 rich editors, and pixel-exact or gesture-scrubbed animations (UIViewPropertyAnimator, CADisplayLink, CALayer.presentation()). SwiftUI's AttributeGraph hides direct layer and scroll-offset control, making gesture-synchronized 120 Hz animations harder.",
          "Incremental adoption: keep UINavigationController as the root shell, add new leaf screens with UIHostingController, modernize cells with UIHostingConfiguration, and share @Observable models across both.",
          "Interop gotchas: pick one nav-bar owner (UIKit navigationItem vs. SwiftUI .toolbar), use UIHostingConfiguration or sizingOptions = .intrinsicContentSize for self-sizing, and diff inside updateUIView so parent redraws don't reset cursor or scroll state.",
          "Apple's direction: new surfaces (Widgets, Live Activities, visionOS) land in SwiftUI first, while UIKit remains a first-class foundation—iOS 26 added automatic @Observable tracking in UIViewController.updateProperties() specifically for hybrid apps.",
        ],
        comparison: .init(
          title: "Imperative UIKit vs declarative SwiftUI",
          columns: [
            Col(name: "UIKit", flow: [], note: "label.text = …"),
            Col(name: "SwiftUI", flow: [], note: "Text(state)"),
          ],
          rows: [
            Row(label: "You update", values: ["Views", "State"]),
            Row(
              label: "Source of truth", values: ["Often the view itself", "State outside the view"]),
            Row(
              label: "Bug class",
              values: ["View out of sync with data", "Identity and state ownership"]),
            Row(
              label: "Animations",
              values: ["Direct CALayer / gesture scrubbing", "Declarative state transitions"]),
          ]),
        whenTitle: "When to choose SwiftUI vs. UIKit",
        whenBullets: [
          ("Forms, settings, detail views, sheets, onboarding (iOS 17+)", "SwiftUI with @Observable: less code and clean state-driven animations."),
          ("Widgets, Live Activities, watchOS, visionOS", "SwiftUI: required by Apple's platform APIs."),
          ("High-throughput feeds, rich editors, gesture-scrubbed 120 Hz animations", "UIKit: direct UICollectionViewLayout, TextKit 2 and CALayer/UIViewPropertyAnimator control."),
          ("Existing large UIKit app migrating incrementally", "Hybrid: UINavigationController root + UIHostingController leaf screens + UIHostingConfiguration cells."),
        ],
        closing: [
          "In SwiftUI you don't update views. You update state, and identity decides what survives."
        ],
        example: .init(
          title: "Swift example: broken structural identity vs. preserved state",
          intro:
            "In SwiftUI, an `if/else` creates two distinct view identities—toggling it destroys and recreates any `@State` inside the view.",
          parts: [
            .init(
              heading: "Before vs. after: preserving identity across state changes",
              note:
                "Apply modifiers conditionally on the same view instead of branching into two separate views, and always use stable model IDs in ForEach.",
              code: #"""
                // ❌ Before: two different structural identities -> toggling `isExpanded` wipes EditorView's @State!
                struct BrokenNoteContainer: View {
                  @State private var isExpanded = false
                  var body: some View {
                    if isExpanded {
                      EditorView()
                    } else {
                      EditorView().padding(12)
                    }
                  }
                }

                // ✅ After: ONE structural identity -> @State survives and layout animates smoothly.
                struct StableNoteContainer: View {
                  @State private var isExpanded = false
                  var body: some View {
                    EditorView()
                      .padding(isExpanded ? 0 : 12)
                  }
                }
                // Never use `.id(UUID())` in body: a new UUID every redraw resets all child state.
                """#),
            .init(
              heading: "UIKit ↔ SwiftUI interop in both directions",
              note:
                "Use UIHostingController for screens, UIHostingConfiguration (iOS 16+) for collection/table cells, and UIViewRepresentable (diffing in updateUIView) to embed UIKit inside SwiftUI.",
              code: #"""
                // 1. SwiftUI inside UIKit: push a screen or configure a cell (iOS 16+).
                let host = UIHostingController(rootView: NoteDetailView(model: model))
                navigationController.pushViewController(host, animated: true)

                cell.contentConfiguration = UIHostingConfiguration {
                  NoteRowView(note: note)
                }

                // 2. UIKit inside SwiftUI: bridge delegates via Coordinator and diff in updateUIView.
                struct RichTextEditor: UIViewRepresentable {
                  @Binding var text: String

                  func makeCoordinator() -> Coordinator { Coordinator(text: $text) }

                  func makeUIView(context: Context) -> UITextView {
                    let view = UITextView()
                    view.delegate = context.coordinator
                    return view
                  }

                  func updateUIView(_ uiView: UITextView, context: Context) {
                    // Diff first: setting uiView.text unconditionally resets the user's cursor!
                    if uiView.text != text { uiView.text = text }
                  }

                  final class Coordinator: NSObject, UITextViewDelegate {
                    @Binding var text: String
                    init(text: Binding<String>) { _text = text }
                    func textViewDidChange(_ textView: UITextView) { text = textView.text }
                  }
                }
                """#),
          ],
          footnote:
            "Use `if/else` only when you genuinely want two different screens (such as SignedOutView vs. SignedInView) with fresh state."
        ))

    case .stateManagement:
      PatternLesson(
        definition:
          "SwiftUI state management is about ownership: every piece of state has exactly one owner, and every other view borrows it. The property wrapper you choose declares who owns what.",
        scaleTitle: "Mistakes that ship",
        scaleBody: [
          "Initializing @State from a parameter uses only the first value. Later changes from the parent are ignored.",
          "Duplicated sources of truth drift. Derive values instead of copying them into new state.",
          "`@Observable` is a Swift macro that tracks stored `var` getters actually executed at runtime, so unvisited `if` or short-circuited branches aren't tracked until they run; unlike `ObservableObject`, unrelated views don't re-render. Mark internal mutable state `@ObservationIgnored` and models `@MainActor`.",
          "Unlike @StateObject (@autoclosure), @State private var model = Model() evaluates Model() on every parent redraw and discards extra instances. Keep Model.init cheap and side-effect-free.",
          "A missing @Environment object crashes at runtime, not compile time. Inject at the root and in previews.",
        ],
        comparison: .init(
          title: "Who owns the state",
          columns: [
            Col(name: "@State", flow: [], note: "This view."),
            Col(name: "@Binding", flow: [], note: "A parent."),
            Col(name: "@Environment", flow: [], note: "An ancestor."),
            Col(name: "@Observable", flow: [], note: "A model object."),
          ],
          rows: [
            Row(label: "Owner", values: ["The view", "Parent", "Ancestor", "Whoever holds it"]),
            Row(
              label: "Writes",
              values: ["The view", "Child, through parent", "Via the object", "Model methods"]),
            Row(
              label: "Lifetime",
              values: ["View identity", "Parent's", "Ancestor's", "Owner's @State"]),
          ]),
        whenTitle: "How I choose",
        whenBullets: [
          ("Local UI state (toggles, sheet flags)", "@State, private."),
          ("A child edits a parent's value", "@Binding."),
          (
            "Shared app or screen data",
            "@Observable owned once with @State (cheap init); pass plain let or @Bindable to children."
          ),
          ("Dependencies for a subtree", "@Environment, injected at the root and in previews."),
        ],
        closing: [
          "Ask \"who owns this?\" before picking a wrapper. One owner, everyone else borrows."
        ],
        example: .init(
          title: "Swift example: one owner, zero eager-init side effects",
          intro:
            "Own an @Observable model once with @State, keep its init cheap, and pass plain references or @Bindable to children.",
          parts: [
            .init(
              heading: "Owner view vs borrowing child",
              note: "Start async work in .task (tied to view lifetime), never inside Model.init.",
              code: #"""
                @MainActor @Observable
                final class NoteEditorModel {
                  var message = ""
                  private(set) var isLoaded = false

                  // Cheap, side-effect-free init: safe even when SwiftUI re-evaluates @State's default.
                  init() {}

                  func load() async {
                    guard !isLoaded else { return }
                    isLoaded = true
                  }
                }

                struct NoteEditorScreen: View {
                  @State private var model = NoteEditorModel()

                  var body: some View {
                    NoteEditorForm(model: model)
                      .task { await model.load() }
                  }
                }

                struct NoteEditorForm: View {
                  @Bindable var model: NoteEditorModel  // borrows to produce $model.message

                  var body: some View {
                    TextField("Thank you", text: $model.message)
                  }
                }
                """#)
          ],
          footnote:
            "If a child only reads properties and needs no bindings, take a plain `let model: NoteEditorModel` instead of `@Bindable`."
        ))
    }
  }
}

/// MVVM versus VIPER, on its own checkpoint after the VIPER lesson.
extension PatternLesson.Comparison {
  static let mvvmRVsViper = PatternLesson.Comparison(
    title: "MVVM-R vs VIPER",
    columns: [
      Col(
        name: "MVVM-R", flow: ["ViewController", "ViewModel", "Router"],
        note: "Presentation and navigation pulled out of the view controller."),
      Col(
        name: "VIPER", flow: ["View", "Presenter", "Interactor", "Router"],
        note: "Also separates business orchestration into the Interactor."),
    ],
    rows: [
      Row(label: "View layer", values: ["View + ViewController", "View"]),
      Row(label: "Presentation logic", values: ["ViewModel", "Presenter"]),
      Row(label: "Business orchestration", values: ["Domain services", "Interactor"]),
      Row(label: "Data", values: ["Entity / Model", "Entity"]),
      Row(label: "Navigation", values: ["Router", "Router"]),
    ])

  static let mvvmVsViper = PatternLesson.Comparison(
    title: "MVVM vs VIPER",
    columns: [
      Col(
        name: "MVVM + Router", flow: ["View + VC", "ViewModel", "Router"],
        note: "ViewModel holds presentation and, often, business orchestration."),
      Col(
        name: "VIPER", flow: ["View", "Presenter", "Interactor", "Router"],
        note: "Formalizes a separate business layer; the Presenter drives routing."),
    ],
    rows: [
      Row(label: "Presentation logic", values: ["ViewModel", "Presenter"]),
      Row(
        label: "Business orchestration", values: ["ViewModel or domain layer", "Interactor"]),
      Row(
        label: "UI updates",
        values: ["Observable state / bindings", "Typically explicit view contracts"]),
      Row(label: "Navigation", values: ["Optional Router", "Explicit Router"]),
      Row(label: "Unit testability", values: ["High", "High, more granular"]),
      Row(label: "Boilerplate", values: ["Moderate", "High"]),
      Row(label: "Responsibility isolation", values: ["Flexible", "More prescriptive"]),
      Row(label: "Initial development speed", values: ["Faster", "Slower"]),
    ])

  static let viperSplitsViewModel = PatternLesson.Comparison(
    title: "VIPER splits the ViewModel",
    columns: [
      Col(name: "MVVM", flow: [], note: "One ViewModel holds both concerns."),
      Col(
        name: "VIPER", flow: [],
        note: "Interactor: what should happen. Presenter: how to show it."),
    ],
    rows: [
      Row(label: "Fetch contacts", values: ["ViewModel / Service", "Interactor"]),
      Row(label: "Determine eligibility", values: ["ViewModel / Service", "Interactor"]),
      Row(label: "Apply privacy rules", values: ["ViewModel / Service", "Interactor"]),
      Row(label: "Format display names", values: ["ViewModel", "Presenter"]),
      Row(label: "Loading / error presentation", values: ["ViewModel", "Presenter"]),
      Row(label: "Navigate to chat", values: ["Router", "Router"]),
    ])

}
