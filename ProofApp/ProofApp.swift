import SwiftUI

@main
struct ProofApp: App {
    @State private var themes = ThemeStore()
    @State private var store = PanelStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(themes)
                .environment(store)
                .preferredColorScheme(.light)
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
    @State private var tab = 0
    @State private var devicesAnchor = ""
    @State private var showRightNowPreview = false
    @AppStorage("rightNowPreviewSeen") private var rightNowPreviewSeen = false

    let tabs: [(String, String)] = [
        ("Home", "house"),
        ("Devices", "macbook.and.iphone"),
        ("AI", "sparkles"),
        ("Life", "heart"),
        ("Settings", "gearshape"),
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case 0: HomeView(tab: $tab, devicesAnchor: $devicesAnchor, showRightNowPreview: $showRightNowPreview)
                case 1: DevicesView(anchor: $devicesAnchor)
                case 2: AIView()
                case 3: LifeView()
                default: SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(AxisTokens.spring, value: tab)


            dock
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(20))
                store.checkAll()
            }
        }
        .onChange(of: tab) { _, _ in store.checkAll() }
        .fullScreenCover(isPresented: $showRightNowPreview) {
            RightNowPreview()
        }
        .onAppear {
            themes.applyAutoIfNeeded()
            store.checkAll()
            // Simulator screenshots launch with -axisTab N to open a tab directly.
            tab = AxisAudit.tab
            // Preview first: full phone screen at open, once, then Home reopens it.
            if AxisAudit.state == 11 || !rightNowPreviewSeen {
                rightNowPreviewSeen = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    showRightNowPreview = true
                }
            }
        }
        .onOpenURL { url in
            // axis://tab/2 opens a tab directly. Lets the simulator screenshot every screen.
            if url.host == "tab", let n = Int(url.lastPathComponent), (0...4).contains(n) {
                tab = n
            }
            if url.host == "preview" {
                showRightNowPreview = true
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
                        Image(systemName: tab == index && index == 0 ? "house.fill" : tab == index && index == 3 ? "heart.fill" : item.1)
                            .font(.system(size: 19, weight: tab == index ? .semibold : .regular))
                        Text(item.0).font(.system(size: 11, weight: tab == index ? .semibold : .medium))
                    }
                    .foregroundStyle(tab == index ? Ice.blue : Ice.secondary)
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                    .background(tab == index ? Ice.blue.opacity(0.12) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.0)
                .accessibilityAddTraits(tab == index ? .isSelected : [])
            }
        }
        .padding(6)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Ice.ink.opacity(0.06), lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 14, y: 4)
    }
}
