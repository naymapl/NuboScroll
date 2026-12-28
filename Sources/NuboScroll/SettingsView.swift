import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel
    let updater: Updater

    var body: some View {
        VStack(spacing: 14) {
            header
            if model.status == .needsAccess { AccessCard(model: model) }
            HStack(spacing: 14) {
                MotionCard(model: model).frame(width: 400)
                TryCard()
            }
            .frame(height: 408)
            HStack(spacing: 14) {
                ExclusionsCard(model: model).frame(width: 400)
                GeneralCard(model: model, updater: updater)
            }
            .frame(height: 216)
        }
        .padding(.horizontal, 20).padding(.top, 40).padding(.bottom, 20)
        .frame(width: 760)
        .background(Color.nuboCanvas)
        .ignoresSafeArea()
        .onAppear { model.refreshLogin() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.refreshLogin()
        }
    }

    private var header: some View {
        HStack(spacing: 13) {
            NuboIcon(size: 48)
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text("NuboScroll").font(.system(size: 21, weight: .bold))
                    Text(Updater.version).font(.system(size: 12)).foregroundStyle(.tertiary)
                }
                StatusLine(status: model.status)
            }
            Spacer()
            Toggle("Płynne przewijanie", isOn: $model.enabled)
                .toggleStyle(NuboToggleStyle()).fixedSize()
        }
        .padding(.horizontal, 4)
    }
}

struct StatusLine: View {
    let status: AppModel.Status
    var body: some View {
        let (text, color): (String, Color) = switch status {
        case .active: (String(localized: "Działa"), .green)
        case .off: (String(localized: "Wyłączone"), .secondary)
        case .needsAccess: (String(localized: "Czeka na zgodę"), .orange)
        case .failed: (String(localized: "Nie udało się włączyć"), .red)
        }
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text).font(.system(size: 12)).foregroundStyle(.secondary)
        }
    }
}

private struct AccessCard: View {
    let model: AppModel
    var body: some View {
        Card {
            HStack(alignment: .center, spacing: 16) {
                Image(systemName: "hand.raised.fill").font(.system(size: 22)).foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 5) {
                    Text("Jeszcze jedna zgoda").font(.system(size: 14, weight: .semibold))
                    Text(Access.steps).font(.system(size: 12)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .layoutPriority(1)
                Spacer(minLength: 0)
                Button("Otwórz ustawienia") { model.requestAccess() }.buttonStyle(PillButtonStyle(prominent: true)).fixedSize()
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct MotionCard: View {
    @ObservedObject var model: AppModel
    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 15) {
                VStack(spacing: 8) {
                    MotionChart(tuning: model.tuning)
                    HStack(spacing: 16) {
                        Label { Text("NuboScroll") } icon: { Capsule().fill(Color.nubo).frame(width: 16, height: 3) }
                        Label { Text("Zwykła rolka") } icon: {
                            HStack(spacing: 2) { ForEach(0..<3, id: \.self) { _ in Rectangle().frame(width: 4, height: 1.2) } }
                        }
                    }
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                .padding(14)
                .background(Color.nuboInset, in: .rect(cornerRadius: 12, style: .continuous))

                HStack(spacing: 7) {
                    ForEach(Preset.all) { preset in
                        Button(preset.name) { withAnimation(.snappy) { model.apply(preset) } }
                            .buttonStyle(PillButtonStyle(prominent: model.matches(preset)))
                            .accessibilityAddTraits(model.matches(preset) ? .isSelected : [])
                    }
                }
                MotionSliders(model: model)
                Toggle("Naturalny kierunek rolki", isOn: Binding(
                    get: { model.natural }, set: { model.setNatural($0) }))
                    .toggleStyle(NuboToggleStyle())
                    .font(.system(size: 13))
                    .help("Treść podąża za palcem, jak na gładziku. Nie zmienia gładzika.")
            }
        }
    }
}

struct MotionSliders: View {
    @ObservedObject var model: AppModel
    var body: some View {
        VStack(spacing: 11) {
            NuboSlider(title: String(localized: "Szybkość"), value: "\(Int(model.tuning.pointsPerNotch.rounded())) pt", position: $model.speed)
            NuboSlider(title: String(localized: "Płynność"), value: "\(Int((model.smoothness * 100).rounded()))%", position: $model.smoothness)
        }
        .font(.system(size: 13))
    }
}

/// Miniaturowa strona do wypróbowania ustawień.
private struct TryCard: View {
    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Wypróbuj").font(.system(size: 14, weight: .semibold))
                    Text("Przewijaj wolno, potem szybko.").font(.system(size: 12)).foregroundStyle(.secondary)
                }
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 0) { ForEach(0..<40, id: \.self) { SamplePage(index: $0) } }
                }
                .background(Color.nuboInset)
                .clipShape(.rect(cornerRadius: 12, style: .continuous))
            }
        }
    }
}

private struct SamplePage: View {
    let index: Int
    private static let widths = [0.95, 0.82, 0.9, 0.6, 0.88, 0.72]
    var body: some View {
        Canvas { context, size in
            let w = size.width - 32
            func bar(_ y: Double, _ width: Double, _ height: Double, _ opacity: Double) {
                let rect = CGRect(x: 16, y: y, width: w * width, height: height)
                context.fill(Path(roundedRect: rect, cornerRadius: min(height / 2, 10)), with: .color(.primary.opacity(opacity)))
            }
            context.draw(Text(String(localized: "Strona \(index + 1)")).font(.system(size: 13, weight: .semibold)), at: CGPoint(x: 16, y: 22), anchor: .leading)
            for i in 0..<4 { bar(42 + Double(i) * 15, Self.widths[(i + index) % 6], 6, 0.10) }
            let picture = CGRect(x: 16, y: 108, width: w, height: 74)
            context.fill(Path(roundedRect: picture, cornerRadius: 10),
                         with: .color(index % 3 == 1 ? .nubo.opacity(0.85) : .primary.opacity(index % 3 == 0 ? 0.30 : 0.14)))
            for i in 0..<2 { bar(196 + Double(i) * 15, Self.widths[(i + index + 3) % 6], 6, 0.10) }
        }
        .frame(height: 232)
        .accessibilityHidden(true)
    }
}

private struct ExclusionsCard: View {
    @ObservedObject var model: AppModel
    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Wyjątki").font(.system(size: 14, weight: .semibold))
                        Text("Tu rolka działa po staremu, np. w grach.").font(.system(size: 12)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Dodaj…") { model.chooseExcludedApps() }.buttonStyle(PillButtonStyle())
                }
                if model.excluded.isEmpty {
                    Text("Brak wyjątków").font(.system(size: 12)).foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.nuboInset, in: .rect(cornerRadius: 12, style: .continuous))
                } else {
                    ScrollView {
                        VStack(spacing: 2) { ForEach(model.excluded) { row($0) } }.padding(6)
                    }
                    .background(Color.nuboInset, in: .rect(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }

    private func row(_ app: ExcludedApp) -> some View {
        HStack(spacing: 9) {
            Image(nsImage: app.icon).resizable().frame(width: 22, height: 22)
            Text(app.name).font(.system(size: 13)).lineLimit(1)
            Spacer()
            Button { model.setExcluded(app.id, false) } label: {
                Image(systemName: "xmark").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                    .frame(width: 22, height: 22).contentShape(.rect)
            }
            .buttonStyle(.plain).help("Usuń z wyjątków").accessibilityLabel("Usuń \(app.name) z wyjątków")
        }
        .padding(.horizontal, 6).frame(height: 30)
    }
}

private struct GeneralCard: View {
    @ObservedObject var model: AppModel
    @ObservedObject var updater: Updater
    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Text("Ogólne").font(.system(size: 14, weight: .semibold))
                VStack(alignment: .leading, spacing: 3) {
                    Toggle("Uruchamiaj przy logowaniu", isOn: Binding(
                        get: { model.opensAtLogin }, set: { model.setOpensAtLogin($0) }))
                        .toggleStyle(NuboToggleStyle())
                    if let note = model.loginNote {
                        Text(note).font(.system(size: 11)).foregroundStyle(.orange).lineLimit(2)
                    }
                }
                HStack(spacing: 10) {
                    Toggle("Sprawdzaj aktualizacje", isOn: $updater.automatic).toggleStyle(NuboToggleStyle())
                    Button("Teraz") { updater.check(byUser: true) }.buttonStyle(PillButtonStyle())
                }
                Divider()
                HStack { Text("Zwykła rolka na chwilę"); Spacer(); KeyCap(text: "⌥ Option") }
                HStack { Text("Przewijanie w bok"); Spacer(); KeyCap(text: "⇧ Shift") }
            }
            .font(.system(size: 13))
        }
    }
}
