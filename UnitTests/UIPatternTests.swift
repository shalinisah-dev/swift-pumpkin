import PumpkinDomain
import Testing

@testable import SwiftPumpkin

@Suite("UI patterns", .tags(.uiPattern))
@MainActor
struct UIPatternTests {
  // MARK: MVVM

  @Test(
    "MVVM: canSave follows NoteRules",
    arguments: [
      ("Mom", "Thanks!", true),
      ("", "Thanks!", false),
      ("Mom", "ok", false),
      ("  ", "Thank you", false),
    ])
  func mvvmCanSave(recipient: String, message: String, expected: Bool) {
    let viewModel = NoteViewModel(notes: freshStore())
    viewModel.recipient = recipient
    viewModel.message = message
    #expect(viewModel.canSave == expected)
  }

  @Test("MVVM: saving stores the note and clears the inputs")
  func mvvmSave() async throws {
    let store = freshStore()
    let viewModel = NoteViewModel(notes: store)
    viewModel.recipient = "Mom"
    viewModel.message = "Thank you for dinner"
    await viewModel.save()
    let saved = try await store.all()
    #expect(saved.map(\.recipient) == ["Mom"])
    #expect(viewModel.recipient.isEmpty)
    #expect(viewModel.statusText.hasPrefix("Saved"))
  }

  // MARK: MVP

  final class FakeMVPView: MVPNoteView {
    var saveEnabled: [Bool] = []
    var statuses: [String] = []
    var cleared = 0
    func setSaveEnabled(_ enabled: Bool) { saveEnabled.append(enabled) }
    func show(status: String) { statuses.append(status) }
    func clearInputs() { cleared += 1 }
  }

  @Test("MVP: the presenter drives a fake view with no UIKit")
  func mvpPresenter() async throws {
    let store = freshStore()
    let presenter = MVPNotePresenter(notes: store)
    let view = FakeMVPView()
    presenter.view = view
    presenter.viewDidLoad()
    #expect(view.saveEnabled.last == false)

    presenter.userEdited(recipient: "Mom", message: "Thank you for dinner", pumpkin: .jarrahdale)
    #expect(view.saveEnabled.last == true)

    await presenter.saveTapped()
    #expect(view.cleared == 1)
    #expect(try #require(view.statuses.last).hasPrefix("Saved 💙"))
    #expect(try await store.all().count == 1)
  }

  // MARK: Clean Swift VIP

  final class FakeDisplay: VIPNoteDisplayLogic {
    var shown: [SaveNote.ViewModel] = []
    func display(_ viewModel: SaveNote.ViewModel) { shown.append(viewModel) }
  }

  @Test("VIP: Request → Interactor → Presenter → ViewModel, one way")
  func vipCycle() async throws {
    let store = freshStore()
    let interactor = VIPNoteInteractor(notes: store, onSaved: {})
    let presenter = VIPNotePresenter()
    let display = FakeDisplay()
    interactor.presenter = presenter
    presenter.view = display

    await interactor.save(.init(recipient: "", message: "x", pumpkin: .casperWhite))
    await interactor.save(.init(recipient: "Mom", message: "Thank you", pumpkin: .casperWhite))

    try #require(display.shown.count == 2)
    #expect(display.shown[0].clearInputs == false)
    #expect(display.shown[1].clearInputs == true)
    #expect(try await store.all().count == 1)
  }

  // MARK: Unidirectional

  @Test("Unidirectional: actions change state only through the reducer")
  func reducerEdits() {
    var state = NoteFeature.State()
    let store = freshStore()
    #expect(NoteFeature.reduce(&state, .recipientChanged("Mom"), notes: store) == nil)
    #expect(NoteFeature.reduce(&state, .messageChanged("Thank you"), notes: store) == nil)
    #expect(state.recipient == "Mom")
    #expect(state.canSave)
    #expect(state.log.map(\.id) == [2, 1], "newest log line first, stable ids")
  }

  @Test("Unidirectional: saveTapped returns an effect that reports success")
  func reducerSaveEffect() async throws {
    var state = NoteFeature.State()
    let store = freshStore()
    _ = NoteFeature.reduce(&state, .recipientChanged("Mom"), notes: store)
    _ = NoteFeature.reduce(&state, .messageChanged("Thank you"), notes: store)

    let effect = try #require(NoteFeature.reduce(&state, .saveTapped, notes: store))
    #expect(state.isSaving)
    let next = try #require(await effect())
    _ = NoteFeature.reduce(&state, next, notes: store)

    #expect(!state.isSaving)
    #expect(state.recipient.isEmpty)
    #expect(state.status.hasPrefix("Saved"))
    #expect(try await store.all().count == 1)
  }

  @Test("Unidirectional: an invalid save produces no effect")
  func reducerRejectsInvalidSave() {
    var state = NoteFeature.State()
    #expect(NoteFeature.reduce(&state, .saveTapped, notes: freshStore()) == nil)
    #expect(!state.isSaving)
  }
}
