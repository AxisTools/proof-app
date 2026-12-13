import SwiftUI

struct SettingsView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    @Environment(DesignStore.self) var design
    @State private var openSection = ""
    @State private var showDevices = false
    @State private var devicesAnchor = ""
    @AppStorage("lightsPreset") private var lightsPreset = "Ambient"
    @State private var appearanceUndo: [String: String]? = nil
    @State private var specimenOn = true
    @Environment(\.openURL) private var openURL
    let accents = ["Blue", "Indigo", "Green", "Orange", "Pink", "Purple", "White"]

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 12) {
                    IceHeader(title: "Settings", subtitle: "Preferences")
                    HubPill()

                    group("Update Axis") {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?") · Build \(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?")")
                                .font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                            Button {
                                Haptics.tap()
                                if let url = URL(string: "http://\(store.pcAddress):8766/axis.ipa") { openURL(url) }
                            } label: {
                                Text("Update Axis").font(DesignFont.f(16, .bold))
                                    .foregroundStyle(.white).frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(Ice.blue))
                            }.buttonStyle(.plain).accessibilityLabel("Update Axis")
                            Text("Gets the newest Axis from your mini PC. Then open it in siboot, same slot, Install.")
                                .font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                        }
                    }

                    group("Devices") {
                        Button {
                            Haptics.tap(); showDevices = true
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Lights · Control · Scenes").font(DesignFont.f(15, .semibold)).foregroundStyle(Ice.ink)
                                    Text(store.hubOnline == true ? "Hub Connected · Live" : store.hubReason)
                                        .font(DesignFont.f(13)).foregroundStyle(Ice.secondary).lineLimit(1)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(DesignFont.f(13, .semibold))
                                    .foregroundStyle(Ice.secondary.opacity(0.6))
                            }.contentShape(Rectangle()).frame(minHeight: 44)
                        }.buttonStyle(.plain).accessibilityLabel("Devices")
                    }

                    group("Hub & Connection") {
                        row("Hub Pairing", store.hubOnline == true ? "Connected" : store.hubReason) {
                            VStack(alignment: .leading, spacing: 10) {
                                SecureField("Hub Code", text: Binding(get: { store.hubCode }, set: { store.hubCode = $0 }))
                                    .keyboardType(.numberPad).padding(12)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(Ice.canvas))
                                Button("Save And Verify") { store.hubAction("pc_status", label: "PC Status") }
                                    .font(DesignFont.f(15, .bold)).foregroundStyle(Ice.blue)
                                Text(store.hubResult).font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                            }
                        }
                        Divider()
                        row("Network", "Local Wi-Fi · \(store.pcAddress)") {
                            VStack(alignment: .leading, spacing: 8) {
                                addressRow("Mini PC", Binding(get: { store.pcAddress }, set: { store.pcAddress = $0 }))
                                addressRow("TV", Binding(get: { store.tvAddress }, set: { store.tvAddress = $0 }))
                                addressRow("A16", Binding(get: { store.a16Address }, set: { store.a16Address = $0 }))
                                addressRow("PS4", Binding(get: { store.ps4Address }, set: { store.ps4Address = $0 }))
                            }
                        }
                        Divider()
                        row("Sync Mode", "Every 20 Seconds") {
                            Button("Check All Now") { store.checkAll() }
                                .font(DesignFont.f(15, .bold)).foregroundStyle(Ice.blue)
                        }
                    }

                    group("Device Settings") {
                        row("Lights Default", lightsPreset) {
                            chipRow(AxisScene.all.map { $0.label }, selected: lightsPreset) { lightsPreset = $0 }
                        }
                        Divider()
                        row("AI Model", store.ollamaModel == "axis-brain" ? "Axis Brain" : store.ollamaModel) {
                            VStack(alignment: .leading, spacing: 8) {
                                TextField("axis-brain", text: Binding(get: { store.ollamaModel }, set: { store.ollamaModel = $0 }))
                                    .autocorrectionDisabled().textInputAutocapitalization(.never)
                                    .padding(12).background(RoundedRectangle(cornerRadius: 12).fill(Ice.canvas))
                                if !store.availableModels.isEmpty {
                                    chipRow(store.availableModels, selected: store.ollamaModel) { store.ollamaModel = $0 }
                                }
                                Text("Runs Locally On Your Mini PC.").font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                            }
                        }
                        Divider()
                        row("Alerts", themes.hapticsOn ? "Haptics On" : "Haptics Off") {
                            @Bindable var themes = themes
                            VStack(alignment: .leading, spacing: 10) {
                                Toggle("Haptics", isOn: $themes.hapticsOn).tint(Ice.blue)
                                Toggle("Sounds", isOn: $themes.soundsOn).tint(Ice.blue)
                                Toggle("Automatic Light And Dark", isOn: $themes.autoTheme).tint(Ice.blue)
                                    .onChange(of: themes.autoTheme) { _ in themes.applyAutoIfNeeded() }
                            }.font(DesignFont.f(15))
                        }
                    }

                    group("Safety") {
                        VStack(alignment: .leading, spacing: 10) {
                            Toggle("Night Cap 55", isOn: Binding(
                                get: { store.nightCapOn }, set: { store.nightCapOn = $0 })).tint(Ice.blue)
                            Text("After 10 PM the hub holds brightness at 55. No caller can bypass it.")
                                .font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                            Divider()
                            Toggle("Confirm AI Writes", isOn: Binding(
                                get: { store.confirmAIWrites }, set: { store.confirmAIWrites = $0 })).tint(Ice.blue)
                            Text("Axis asks before a scene runs from chat. Proof comes back before it says done.")
                                .font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                            Divider()
                            Toggle("Restore Red After Tests", isOn: Binding(
                                get: { store.restoreRedAfterTest }, set: { store.restoreRedAfterTest = $0 })).tint(Ice.blue)
                            Text("Light tests put your deep red back when they finish.")
                                .font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                            Divider()
                            Text("Thermostat Parked · No Control").font(DesignFont.f(15, .semibold)).foregroundStyle(Ice.ink)
                            Text("Echo Parked · No Control").font(DesignFont.f(15, .semibold)).foregroundStyle(Ice.ink)
                            Text("Cruze Manual Only · Not Driveable · No OBD").font(DesignFont.f(15, .semibold)).foregroundStyle(Ice.ink)
                            Text("TV And PS4 Are Status Only. Ollama On The Home Network Has No Password Yet, So Keep It On Ward HQ Only.")
                                .font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                        }.font(DesignFont.f(15))
                    }

                    group("System & Storage") {
                        row("Diagnostics Log", "View Activity") {
                            VStack(alignment: .leading, spacing: 6) {
                                if store.activity.isEmpty { Text("No Activity Yet").foregroundStyle(Ice.secondary) }
                                ForEach(Array(store.activity.prefix(6).enumerated()), id: \.offset) { _, line in
                                    Text(line).font(DesignFont.f(13)).foregroundStyle(Ice.ink).lineLimit(1)
                                }
                            }
                        }
                        Divider()
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Local Cache").font(DesignFont.f(15, .semibold)).foregroundStyle(Ice.ink)
                                Text("Answer Cache · Max 200 · Expires In 7 Days").font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                            }
                            Spacer()
                            Button("Clear") { UserDefaults.standard.removeObject(forKey: "axisAnswerCache"); UserDefaults.standard.removeObject(forKey: "axisAnswerCacheV2") }
                                .font(DesignFont.f(13, .semibold)).foregroundStyle(Ice.ink)
                                .padding(.horizontal, 14).padding(.vertical, 7)
                                .background(Capsule().fill(Ice.ink.opacity(0.06)))
                        }
                    }


                    group("Design Control") {
                        // Live preview: every control below restyles the
                        // whole app instantly, saved on phone, hub synced.
                        VStack(alignment: .leading, spacing: 6) {
                            Text(design.config.label("home", fallback: "Home"))
                                .font(DesignFont.f(22, .bold)).foregroundStyle(Ice.ink)
                            Text("Preview · Version \(design.config.version) · \(design.config.updatedBy)")
                                .font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                            Text(design.status).font(DesignFont.f(13, .semibold)).foregroundStyle(Ice.blue)
                        }
                        Divider()
                        Text("Font").font(DesignFont.f(14, .bold))
                        chipRow(["Rounded", "Default", "Serif", "Mono"],
                                selected: AxisDesign.titleCase(design.config.fontDesign)) { name in
                            design.update { $0.fontDesign = name.lowercased() }
                        }
                        designSlider("Text Size", value: design.config.fontScale, range: 0.85...1.25) { v in design.update { $0.fontScale = v } }
                        designSlider("Line Spacing", value: design.config.lineSpacing, range: 0...8) { v in design.update { $0.lineSpacing = v } }
                        designSlider("Card Corners", value: design.config.cardRadius, range: 8...32) { v in design.update { $0.cardRadius = v } }
                        designSlider("Spacing", value: design.config.spacingScale, range: 0.8...1.3) { v in design.update { $0.spacingScale = v } }
                        designSlider("Glass", value: design.config.glassOpacity, range: 0.3...1) { v in design.update { $0.glassOpacity = v } }
                        Divider()
                        Text("Accent").font(DesignFont.f(14, .bold))
                        chipRow(["Blue", "Indigo", "Deep Red", "Green", "Orange", "Pink"],
                                selected: designAccentName) { name in
                            design.update { $0.accentHex = ["Blue": "#007AFF", "Indigo": "#5856D6", "Deep Red": "#A00200", "Green": "#34C759", "Orange": "#FF9500", "Pink": "#FF375F"][name] ?? "#007AFF" }
                        }
                        Text("Background").font(DesignFont.f(14, .bold))
                        chipRow(["Clean Ice", "Pure Black", "Warm"], selected: designBgName) { name in
                            design.update {
                                if name == "Pure Black" { $0.backgroundHex = "#000000"; $0.surfaceHex = "#151B26"; $0.textHex = "#F5F7FA"; $0.secondaryHex = "#9AA7B8" }
                                else if name == "Warm" { $0.backgroundHex = "#F7F3EC"; $0.surfaceHex = "#FFFFFF"; $0.textHex = "#1C1917"; $0.secondaryHex = "#78716C" }
                                else { $0.backgroundHex = "#F5F7FA"; $0.surfaceHex = "#FFFFFF"; $0.textHex = "#11161D"; $0.secondaryHex = "#6E7887" }
                            }
                        }
                        Divider()
                        Toggle("Dock Labels", isOn: Binding(get: { design.config.dockLabels },
                            set: { v in design.update { $0.dockLabels = v } })).tint(Ice.blue)
                        Toggle("Floating Dock", isOn: Binding(get: { design.config.dockFloating },
                            set: { v in design.update { $0.dockFloating = v } })).tint(Ice.blue)
                        Toggle("Filled Icons", isOn: Binding(get: { design.config.filledIcons },
                            set: { v in design.update { $0.filledIcons = v } })).tint(Ice.blue)
                        Text("Motion").font(DesignFont.f(14, .bold))
                        chipRow(["Spring", "Gentle", "None"],
                                selected: AxisDesign.titleCase(design.config.motion)) { name in
                            design.update { $0.motion = name.lowercased() }
                        }
                        Divider()
                        HStack(spacing: 16) {
                            Button("Pull From Hub") { design.pullFromHub(pcAddress: store.pcAddress, hubCode: store.hubCode) }
                            Button("Push To Hub") { design.pushToHub(pcAddress: store.pcAddress, hubCode: store.hubCode) }
                            Button("Reset") { design.reset() }
                        }.font(DesignFont.f(14, .bold)).foregroundStyle(Ice.blue)
                    }

                    group("App Preferences") {
                        row("Appearance", themes.familyRaw) {
                            VStack(alignment: .leading, spacing: 10) {
                                // Live specimen: theme, accent, glass, and
                                // density changes show here instantly.
                                VStack(alignment: .leading, spacing: themes.theme.density.spacing) {
                                    HStack {
                                        Text("Axis").font(DesignFont.f(17, .bold)).foregroundStyle(themes.theme.text)
                                        Spacer()
                                        Circle().fill(themes.accent).frame(width: 10, height: 10)
                                    }
                                    Text("Wake scene proof. Strip connected, ambient off.")
                                        .font(DesignFont.f(13)).foregroundStyle(themes.theme.secondary)
                                    HStack(spacing: 10) {
                                        Text("Run Scene").font(DesignFont.f(13, .bold)).foregroundStyle(.white)
                                            .padding(.horizontal, 14).padding(.vertical, 8)
                                            .background(Capsule().fill(themes.accent))
                                        Toggle("", isOn: $specimenOn).labelsHidden().tint(themes.accent)
                                    }
                                }
                                .padding(themes.theme.density.pad)
                                .background(RoundedRectangle(cornerRadius: themes.theme.radius, style: .continuous)
                                    .fill(themes.theme.card)
                                    .stroke(themes.theme.line, lineWidth: 1))
                                .background(RoundedRectangle(cornerRadius: themes.theme.radius, style: .continuous)
                                    .fill(themes.theme.bg).padding(-6))
                                if appearanceUndo != nil {
                                    Button("Undo Appearance Change") {
                                        if let undo = appearanceUndo {
                                            themes.familyRaw = undo["family"] ?? themes.familyRaw
                                            themes.accentName = undo["accent"] ?? themes.accentName
                                            themes.glassRaw = undo["glass"] ?? themes.glassRaw
                                            themes.densityRaw = undo["density"] ?? themes.densityRaw
                                        }
                                        appearanceUndo = nil
                                    }.font(DesignFont.f(15, .bold)).foregroundStyle(Ice.blue)
                                }
                                ForEach(ThemeFamily.allCases) { family in
                                    Button {
                                        snapshotAppearance()
                                        themes.familyRaw = family.rawValue
                                    } label: {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(family.rawValue).font(DesignFont.f(15, .semibold)).foregroundStyle(Ice.ink)
                                                Text(family.blurb).font(DesignFont.f(12)).foregroundStyle(Ice.secondary)
                                            }
                                            Spacer()
                                            if themes.family == family {
                                                Image(systemName: "checkmark.circle.fill").foregroundStyle(Ice.blue)
                                            }
                                        }.padding(.vertical, 6).contentShape(Rectangle())
                                    }.buttonStyle(.plain)
                                }
                                Text("Accent").font(DesignFont.f(14, .bold)).padding(.top, 8)
                                chipRow(accents, selected: themes.accentName) { snapshotAppearance(); themes.accentName = $0 }
                                Text("Glass").font(DesignFont.f(14, .bold)).padding(.top, 8)
                                chipRow(GlassStyle.allCases.map { $0.rawValue }, selected: themes.glassRaw) { snapshotAppearance(); themes.glassRaw = $0 }
                                Text("Density").font(DesignFont.f(14, .bold)).padding(.top, 8)
                                chipRow(Density.allCases.map { $0.rawValue }, selected: themes.densityRaw) { snapshotAppearance(); themes.densityRaw = $0 }
                                Button("Reset To Clean Ice") { snapshotAppearance(); themes.reset() }
                                    .font(DesignFont.f(15, .bold)).foregroundStyle(Ice.blue).padding(.top, 10)
                            }
                        }
                        Divider()
                        row("Privacy", "Local First") {
                            Text("Axis Brain Runs On Your Mini PC. Nothing Leaves Home Unless You Tap A Cloud Action.")
                                .font(DesignFont.f(14)).foregroundStyle(Ice.secondary)
                        }
                        Divider()
                        row("Access", "Text Size And VoiceOver") {
                            Text("Axis Follows Your iPhone Text Size, VoiceOver, And Contrast Settings.")
                                .font(DesignFont.f(14)).foregroundStyle(Ice.secondary)
                        }
                    }

                    group("Axis Support") {
                        row("About", "Built For Kayden · Real Status Only") {
                            Text("Axis Controls Your Lights, Hub, AI, And Daily Life From One Place.")
                                .font(DesignFont.f(14)).foregroundStyle(Ice.secondary)
                        }
                    }
                    Color.clear.frame(height: 20).id("settingsEnd")
                }
                .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 110)
            }
            .iceScreen()
            .sheet(isPresented: $showDevices) { DevicesView(anchor: $devicesAnchor) }
            .onAppear {
                if [1, 8, 10].contains(AxisAudit.state) { showDevices = true }
                if AxisAudit.state == 9 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { proxy.scrollTo("settingsEnd", anchor: .bottom) }
                }
            }
        }
    }

    var designAccentName: String {
        ["#007AFF": "Blue", "#5856D6": "Indigo", "#A00200": "Deep Red",
         "#34C759": "Green", "#FF9500": "Orange", "#FF375F": "Pink"][design.config.accentHex.uppercased()] ?? "Blue"
    }
    var designBgName: String {
        design.config.backgroundHex.uppercased() == "#000000" ? "Pure Black"
            : design.config.backgroundHex.uppercased() == "#F7F3EC" ? "Warm" : "Clean Ice"
    }
    func designSlider(_ title: String, value: Double, range: ClosedRange<Double>,
                      set: @escaping (Double) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title).font(DesignFont.f(14, .semibold)).foregroundStyle(Ice.ink)
                Spacer()
                Text(String(format: "%.2f", value)).font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
            }
            Slider(value: Binding(get: { value }, set: set), in: range).tint(Ice.blue)
        }
    }

    func snapshotAppearance() {
        if appearanceUndo == nil {
            appearanceUndo = ["family": themes.familyRaw, "accent": themes.accentName,
                              "glass": themes.glassRaw, "density": themes.densityRaw]
        }
    }

    func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        IceCard {
            VStack(alignment: .leading, spacing: 12) {
                Text(title).font(DesignFont.f(17, .bold)).foregroundStyle(Ice.ink)
                content()
            }
        }
    }

    func row<Content: View>(_ title: String, _ detail: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    openSection = openSection == title ? "" : title
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(DesignFont.f(15, .semibold)).foregroundStyle(Ice.ink)
                        Text(detail).font(DesignFont.f(13)).foregroundStyle(Ice.secondary).lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(DesignFont.f(13, .semibold))
                        .foregroundStyle(Ice.secondary.opacity(0.6))
                        .rotationEffect(.degrees(openSection == title ? 90 : 0))
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            if openSection == title { content() }
        }
    }

    func addressRow(_ label: String, _ text: Binding<String>) -> some View {
        HStack {
            Text(label).font(DesignFont.f(14, .semibold)).frame(width: 70, alignment: .leading)
            TextField(label, text: text).keyboardType(.numbersAndPunctuation)
                .autocorrectionDisabled().padding(10)
                .background(RoundedRectangle(cornerRadius: 10).fill(Ice.canvas))
        }
    }

    func chipRow(_ options: [String], selected: String, pick: @escaping (String) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options, id: \.self) { option in
                    IceChip(title: option, selected: selected == option) { pick(option) }
                }
            }
        }
    }
}
