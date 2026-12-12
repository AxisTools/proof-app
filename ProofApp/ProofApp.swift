import SwiftUI

@main
struct ProofApp: App {
    init() { EarnFonts.register() }
    @State private var themes = ThemeStore()
    @State private var store = PanelStore()
    @State private var showPreview = AxisAudit.state == 11 || !UserDefaults.standard.bool(forKey: "rightNowPreviewSeen")
    @State private var design = DesignStore.shared

    var body: some Scene {
        WindowGroup {
            Group {
                if showPreview {
                    RightNowPreview {
                        UserDefaults.standard.set(true, forKey: "rightNowPreviewSeen")
                        showPreview = false
                    }
                } else {
                    RootView()
                }
            }
            .onOpenURL { url in
                if url.host == "preview" { showPreview = true }
            }
                .environment(themes)
                .environment(store)
                .environment(design)
                .preferredColorScheme(design.config.isDark ? .dark : .light)
        }
    }
}

// Axis shell: no standard tab bar. A floating glass dock, edited from the
// LiquidGlassKit pattern, with a spring selected pill that slides between tabs.
// Builder audit route (permanent): -axisTab 0-4 tabs, 5 model sheet,
// 6 next-move sheet, 7 AI thinking/code state, 8 devices scrolled to
// Lights/Radar, 9 settings lower sections, 10 devices Control section, 11 Right Now preview.
// Audit states seed local sample
// content only in simulator capture, never fake live status in normal use.
enum AxisAudit {
    static var state: Int { UserDefaults.standard.integer(forKey: "axisTab") }
    static var tab: Int { [0,1,2,3,4,2,0,2,1,4,1,0][min(max(state,0),11)] }
}

struct RootView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    @Environment(DesignStore.self) var design
    @State private var tab = 0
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
                case "devices": DevicesView(anchor: $devicesAnchor)
                case "ai": AIView()
                case "life": LifeView()
                case "earn": EarnView()
                case "settings": SettingsView()
                default: HomeView(tab: $tab, devicesAnchor: $devicesAnchor)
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
                try? await Task.sleep(for: .seconds(20))
                store.checkAll()
                design.pullFromHub(pcAddress: store.pcAddress, hubCode: store.hubCode)
            }
        }
        .onChange(of: tab) { _, _ in store.checkAll() }
        .onAppear {
            themes.applyAutoIfNeeded()
            store.checkAll()
            // Simulator screenshots launch with -axisTab N to open a tab directly.
            tab = AxisAudit.state == 12 ? design.index(forKey: "earn") : AxisAudit.tab
        }
        .onOpenURL { url in
            // axis://tab/2 opens a tab directly. Lets the simulator screenshot every screen.
            if url.host == "tab", let n = Int(url.lastPathComponent), (0...5).contains(n) {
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
                    VStack(spacing: 3) {
                        Image(systemName: design.config.filledIcons || tab == index
                              ? item.2 + (item.2.contains(".") ? "" : ".fill") : item.2)
                            .font(DesignFont.f(19, tab == index ? .semibold : .regular))
                        if design.config.dockLabels {
                            Text(item.1).font(DesignFont.f(11, tab == index ? .semibold : .medium))
                        }
                    }
                    .foregroundStyle(tab == index ? Ice.blue : Ice.secondary)
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                    .background(tab == index ? Ice.blue.opacity(0.12) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.1)
                .accessibilityAddTraits(tab == index ? .isSelected : [])
            }
        }
        .padding(6)
        .background(Ice.card.opacity(design.config.glassOpacity),
                    in: RoundedRectangle(cornerRadius: design.config.dockFloating ? 26 : 0, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: design.config.dockFloating ? 26 : 0, style: .continuous)
            .stroke(Ice.ink.opacity(0.06), lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 14, y: 4)
    }
}
