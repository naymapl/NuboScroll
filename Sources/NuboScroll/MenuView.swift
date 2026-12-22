import SwiftUI

/// Górna część menu w pasku: przełącznik, suwaki i szybki wyjątek.
struct MenuView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            Toggle(isOn: $model.enabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Płynne przewijanie").font(.system(size: 13, weight: .semibold))
                    StatusLine(status: model.status)
                }
            }
            .toggleStyle(NuboToggleStyle())
            MotionSliders(model: model)
            if let app = model.frontApp, let id = app.bundleIdentifier, id != Bundle.main.bundleIdentifier {
                Divider()
                Toggle(isOn: Binding(get: { !model.isExcluded(id) }, set: { model.setExcluded(id, !$0) })) {
                    HStack(spacing: 8) {
                        if let icon = app.icon { Image(nsImage: icon).resizable().frame(width: 18, height: 18) }
                        Text("Działaj w: \(app.localizedName ?? id)").font(.system(size: 13)).lineLimit(1)
                    }
                }
                .toggleStyle(NuboToggleStyle())
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 9)
        .frame(width: 288)
    }
}
