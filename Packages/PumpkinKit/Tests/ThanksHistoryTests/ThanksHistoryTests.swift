import Foundation
import PumpkinDomain
import Testing

@testable import ThanksHistory

@Suite("Feature module: ThanksHistory")
struct ThanksHistoryTests {
  @Test("Groups by pumpkin in catalog order, skips empty groups, keeps duplicate names")
  func grouping() {
    let notes = [
      ThankYouNote(recipient: "Mom", message: "Thanks", pumpkin: .jarrahdale),
      ThankYouNote(recipient: "Dad", message: "Thanks", pumpkin: .jackOLantern),
      ThankYouNote(recipient: "Mom", message: "Again", pumpkin: .jarrahdale),
    ]
    let groups = PumpkinGroup.grouping(notes)
    #expect(groups.map(\.pumpkin) == [.jackOLantern, .jarrahdale])
    #expect(groups[1].notes.map(\.recipient) == ["Mom", "Mom"])
  }

  @Test("No notes, no groups")
  func empty() {
    #expect(PumpkinGroup.grouping([]).isEmpty)
  }
}
