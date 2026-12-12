import SwiftUI

@main
struct ProofApp: App {
    init() { EarnFonts.register() }
    @State private var themes = ThemeStore()
    @State private var store = PanelStore()
    @State private var design = DesignStore.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(themes)
                .environment(store)
                .environment(design)
                .preferredColorScheme(design.config.isDark ? .dark : .light)
        }
    }
}

// Axis shell: no standard tab bar. A floating glass dock, edited from the
// LiquidGlassKit pattern, with a spring selected pill that slides between tabs.
// Builder audit route (permanent): dock AI 0, Life 1, Settings 2.
// -axisTab states: 0 life, 1 settings-devices, 2 ai, 3 life, 4 settings,
// 5 ai model sheet, 6 day sheet, 7 ai thinking, 8 settings-devices,
// 9 settings end, 10 settings-devices, 11 life editor, 12 money sheet.
enum AxisAudit {
    static var state: Int { UserDefaults.standard.integer(forKey: "axisTab") }
    static var tab: Int { [1,2,0,1,2,0,1,0,2,2,2,1,1][min(max(state,0),12)] }
}

struct RootView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    @Environment(DesignStore.self) var design
    @State private var tab = 1
    @State private var devicesAnchor = ""

    // Screen order, labels, and icons come from Design Control.
    var tabs: [(String, String, String)] {
        design.config.screenOrder.map { key in
            (key, design.config.label(key, fallback: AxisDesign.screenNames[key] ?? key),
             AxisDesign.screenIcons[key] ?? "circle")
        }
    }
    var currentKey: String { tabs[min(max(tab, 0), tabs.count - 1)].0 }

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch currentKey {
                case "ai": AIView()
                case "settings": SettingsView()
                default: LifeView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .lineSpacing(design.config.lineSpacing)
            .animation(design.config.animation, value: tab)


            dock
                .padding(.horizontal, design.config.dockFloating ? 16 : 0)
                .padding(.bottom, design.config.dockFloating ? 8 : 0)
        }
        .task {
            design.pullFromHub(pcAddress: store.pcAddress, hubCode: store.hubCode)
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2))
                store.checkAll()
                design.pullFromHub(pcAddress: store.pcAddress, hubCode: store.hubCode)
            }
        }
        .onChange(of: tab) { _, _ in store.checkAll() }
        .onAppear {
            themes.applyAutoIfNeeded()
            store.checkAll()
            // Simulator screenshots launch with -axisTab N to open a tab directly.
            tab = AxisAudit.tab
        }
        .onOpenURL { url in
            // axis://tab/2 opens a tab directly. Lets the simulator screenshot every screen.
            if url.host == "tab", let n = Int(url.lastPathComponent), (0...2).contains(n) {
                tab = n
            }
        }
    }

    var dock: some View {
        HStack(spacing: 4) {
            ForEach(Array(tabs.enumerated()), id: \.offset) { index, item in
                Button {
                    themes.tapSound()
                    Haptics.select()
                    withAnimation(AxisTokens.spring) { tab = index }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.0 == "ai" ? "sparkles"
                              : design.config.filledIcons || tab == index
                              ? item.2 + (item.2.contains(".") ? "" : ".fill") : item.2)
                            .font(.system(size: 20, weight: tab == index ? .semibold : .regular))
                        if design.config.dockLabels {
                            Text(item.1).font(EarnFont.bold(13))
                        }
                    }
                    .foregroundStyle(tab == index ? Ice.blue : Ice.secondary)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(tab == index ? Ice.blue.opacity(0.14) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(tab == index ? Ice.blue : Color.clear, lineWidth: 2))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.1)
                .accessibilityAddTraits(tab == index ? .isSelected : [])
            }
        }
        .padding(6)
        .background(Ice.card.opacity(design.config.glassOpacity),
                    in: RoundedRectangle(cornerRadius: design.config.dockFloating ? 18 : 0, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: design.config.dockFloating ? 18 : 0, style: .continuous)
            .stroke(Ice.ink.opacity(0.06), lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 14, y: 4)
    }
}
