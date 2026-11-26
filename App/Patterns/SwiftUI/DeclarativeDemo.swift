import SwiftUI
import PumpkinDomain

/// UI = f(state). There's no `label.text = …` anywhere in this file.
/// Change state, and SwiftUI recomputes `body` and diffs the result.
struct DeclarativeDemo: View {
    @State private var recipient = "Teacher"
    @State private var pumpkin: Pumpkin = .jackOLantern
    @State private var big = false

    var body: some View {
        VStack(spacing: 20) {
            // The "card" is purely derived from the three state values above.
            VStack(spacing: 8) {
                Text(pumpkin.emoji)
                    .font(.system(size: big ? 120 : 64))
                Text("Thank you, \(recipient.isEmpty ? "…" : recipient)!")
                    .font(.title2.bold())
                Text(pumpkin.blurb).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(24)
            .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 20))
            .animation(.spring, value: pumpkin)
            .animation(.spring, value: big)

            TextField("Recipient", text: $recipient)
                .textFieldStyle(.roundedBorder)
            PumpkinPicker(selection: $pumpkin)
            Toggle("Big pumpkin", isOn: $big)

            Text("Compare with MVVMNoteViewController.render(). In UIKit you write the update code yourself. Here you only describe the result for any state.")
                .font(.footnote).foregroundStyle(.secondary)
            Spacer()
        }
        .padding()
    }
}
