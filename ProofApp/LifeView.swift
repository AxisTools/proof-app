import SwiftUI

// Axis Life, built with Gemini's final spec (2026-12-12) and audited by
// Elena. Life guidance home: Money, Health, Day, Work. Chevron on the
// same line means tap the card to open it. Cards hug their words.
// Kayden edits everything himself in the editor: wording, add, delete,
// duplicate, move, undo, fill, color, spacing, padding, corners, border,
// blur, shadow, motion, font, theme, presets. All saved on phone.

struct LifeCardItem: Codable, Identifiable, Equatable {
    var id: String
    var title: String
    var action: String
    var colorHex: String
    var kind: String
    static let defaults: [LifeCardItem] = [
        LifeCardItem(id: "money", title: "Money", action: "Make Cash", colorHex: "#22C55E", kind: "money"),
        LifeCardItem(id: "health", title: "Health", action: "Show Health", colorHex: "#FFFFFF", kind: "health"),
        LifeCardItem(id: "day", title: "Day", action: "Next Move", colorHex: "#F43F5E", kind: "day"),
        LifeCardItem(id: "work", title: "Work", action: "Find Work", colorHex: "#38BDF8", kind: "work"),
    ]
}

struct LifeView: View {
    @Environment(PanelStore.self) var store
    @Environment(DesignStore.self) var design

    @AppStorage("lifeTitle") private var lifeTitle = "Life"
    @AppStorage("lifeSubtitle") private var lifeSubtitle = "Your Next Move in Life"
    @AppStorage("lifeChevron") private var chevronOn = true
    @AppStorage("lifeFill") private var fill = "Outline"
    @AppStorage("lifeGapMode") private var gapMode = "Balanced"
    @AppStorage("lifeRadius") private var radius = 14.0
    @AppStorage("lifeBorder") private var border = 1.5
    @AppStorage("lifePadV") private var padV = 10.0
    @AppStorage("lifeBlur") private var blur = 18.0
    @AppStorage("lifeShadow") private var shadowLevel = 0.0
    @AppStorage("lifeMotion") private var motionMs = 130.0
    @AppStorage("lifeFont") private var fontChoice = "Space Grotesk"

    @State private var cards: [LifeCardItem] = LifeView.loadCards()
    @State private var undoStack: [[LifeCardItem]] = []
    @State private var sheetKind: String?
    @State private var editing = false
    @State private var editorSel = 2
    @State private var editorTab = "Text"
    @State private var lookAspect = "Gap"

    static func loadCards() -> [LifeCardItem] {
        if let data = UserDefaults.standard.data(forKey: "lifeCardsJSON"),
           let saved = try? JSONDecoder().decode([LifeCardItem].self, from: data),
           !saved.isEmpty { return saved }
        return LifeCardItem.defaults
    }
    func saveCards() {
        if let data = try? JSONEncoder().encode(cards) {
            UserDefaults.standard.set(data, forKey: "lifeCardsJSON")
        }
    }
    func snapshot() {
        undoStack.append(cards)
        if undoStack.count > 20 { undoStack.removeFirst() }
    }

    var dark: Bool { design.config.isDark }
    var gap: CGFloat { gapMode == "Airy" ? 14 : gapMode == "Tight" ? 8 : 10 }
    var ink: Color { design.color(dark ? "#F5F7FA" : "#0B1017") }
    var secondary: Color { design.color(dark ? "#A8B3C2" : "#3E4959") }
    var canvas: Color { design.color(dark ? "#000000" : "#F6F9FC") }
    var panel: Color { design.color(dark ? "#111419" : "#FFFFFF") }

    func accent(_ hex: String) -> Color {
        if dark { return design.color(hex) }
        switch hex.uppercased() {
        case "#22C55E": return design.color("#16A34A")
        case "#FFFFFF": return design.color("#111827")
        case "#F43F5E": return design.color("#E11D48")
        case "#38BDF8": return design.color("#0284C7")
        default: return design.color(hex)
        }
    }
    func titleFont(_ size: CGFloat) -> Font {
        fontChoice == "Manrope" ? EarnFont.extraBold(size) : EarnFont.title(size)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("AXIS").font(EarnFont.extraBold(12)).tracking(1.6)
                        .foregroundStyle(secondary)
                    Spacer()
                    Button("Edit") { Haptics.tap(); editing = true }
                        .font(EarnFont.bold(14)).foregroundStyle(ink)
                        .frame(minWidth: 64, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(ink.opacity(0.18), lineWidth: 1))
                        .accessibilityLabel("Edit Life")
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(lifeTitle).font(titleFont(30)).tracking(-0.6)
                        .foregroundStyle(ink)
                    Text(lifeSubtitle).font(EarnFont.body(15))
                        .foregroundStyle(secondary)
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: gap),
                                    GridItem(.flexible(), spacing: gap)],
                          spacing: gap) {
                    ForEach(cards) { card in cardButton(card) }
                }
                HubPill()
                Text(store.nextMove.hasPrefix("Tap to set")
                     ? "Next Move · Tap Day To Set It"
                     : "Next Move · \(store.nextMove)")
                    .font(EarnFont.bold(14)).foregroundStyle(secondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 16).padding(.top, 20).padding(.bottom, 110)
        }
        .background(canvas.ignoresSafeArea())
        .animation(.easeOut(duration: motionMs / 1000), value: cards)
        .sheet(item: Binding(get: { sheetKind.map { SheetID(id: $0) } },
                             set: { sheetKind = $0?.id })) { s in
            switch s.id {
            case "money": EarnView()
            case "health": HealthSheet()
            case "work": WorkSheet()
            default: DaySheet()
            }
        }
        .sheet(isPresented: $editing) { editor }
        .onAppear {
            if AxisAudit.state == 6 { sheetKind = "day" }
            if AxisAudit.state == 11 { editing = true }
            if AxisAudit.state == 12 { sheetKind = "money" }
        }
    }

    func cardButton(_ card: LifeCardItem) -> some View {
        let a = accent(card.colorHex)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return Button {
            Haptics.tap()
            sheetKind = card.kind
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(card.title).font(titleFont(17)).tracking(-0.2)
                    .foregroundStyle(fill == "Solid" ? Color.black : ink)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(card.action).font(EarnFont.bold(14))
                        .foregroundStyle(fill == "Solid" ? Color.black.opacity(0.8) : secondary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    if chevronOn {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(fill == "Solid" ? Color.black.opacity(0.8) : secondary)
                    }
                }
            }
            .padding(.vertical, padV).padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background {
                switch fill {
                case "Solid": shape.fill(a)
                case "Glass":
                    shape.fill(a.opacity(dark ? 0.14 : 0.20))
                        .overlay(shape.stroke(Color.white.opacity(0.25), lineWidth: 1))
                case "Glow": shape.fill(a.opacity(0.06))
                case "Gradient":
                    shape.fill(LinearGradient(colors: [a.opacity(0.22), a.opacity(0.04)],
                                              startPoint: .topLeading, endPoint: .bottomTrailing))
                default: shape.fill(Color.clear)
                }
            }
            .overlay(shape.stroke(a, lineWidth: border))
            .shadow(color: fill == "Glow" ? a.opacity(0.35) : Color.black.opacity(shadowLevel * 0.21),
                    radius: fill == "Glow" ? 14 : shadowLevel * 9,
                    y: shadowLevel * 3)
            .contentShape(shape)
        }
        .buttonStyle(.axisPress)
        .accessibilityLabel("\(card.title) \(card.action)")
    }

    // MARK: Editor. Target pills + Undo, Text / Cards / Look / Mode,
    // steppers and chips only, 44pt taps, no tiny sliders, no scroll.
    var editor: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Edit").font(titleFont(22)).foregroundStyle(ink)
                Spacer()
                Button("Done") { editing = false }
                    .font(EarnFont.extraBold(15)).foregroundStyle(accent("#F43F5E"))
                    .frame(minWidth: 64, minHeight: 44)
                    .accessibilityLabel("Done Editing")
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    targetPill("Screen", -1)
                    ForEach(Array(cards.enumerated()), id: \.element.id) { i, card in
                        targetPill(card.title, i)
                    }
                    Button("Undo") {
                        if let last = undoStack.popLast() {
                            cards = last
                            editorSel = min(editorSel, cards.count - 1)
                            saveCards()
                        }
                    }
                    .font(EarnFont.bold(13)).foregroundStyle(ink)
                    .frame(minWidth: 56, minHeight: 44)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(ink.opacity(0.18), lineWidth: 1))
                    .accessibilityLabel("Undo")
                }
            }
            HStack(spacing: 6) {
                ForEach(["Text", "Cards", "Look", "Mode"], id: \.self) { tab in
                    Button(tab) { editorTab = tab }
                        .font(EarnFont.bold(13))
                        .foregroundStyle(editorTab == tab ? ink : secondary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(editorTab == tab ? accent("#F43F5E").opacity(0.14) : Color.clear)
                            .stroke(editorTab == tab ? accent("#F43F5E") : ink.opacity(0.12),
                                    lineWidth: editorTab == tab ? 2.5 : 1))
                        .accessibilityLabel("\(tab) Tab")
                }
            }
            Group {
                switch editorTab {
                case "Cards": cardsTab
                case "Look": lookTab
                case "Mode": modeTab
                default: textTab
                }
            }
            .frame(minHeight: 216, alignment: .top)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(panel.ignoresSafeArea())
        .presentationDetents([.large])
    }

    func targetPill(_ name: String, _ index: Int) -> some View {
        Button(name) { editorSel = index }
            .font(EarnFont.bold(13)).foregroundStyle(ink)
            .frame(minHeight: 44).padding(.horizontal, 14)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(editorSel == index ? accent("#F43F5E").opacity(0.14) : Color.clear)
                .stroke(editorSel == index ? accent("#F43F5E") : ink.opacity(0.12),
                        lineWidth: editorSel == index ? 2.5 : 1))
            .accessibilityLabel("Edit \(name)")
    }

    var textTab: some View {
        VStack(spacing: 8) {
            if editorSel < 0 {
                editorField("Title", Binding(get: { lifeTitle }, set: { lifeTitle = $0 }))
                editorField("Under Title", Binding(get: { lifeSubtitle }, set: { lifeSubtitle = $0 }))
            } else if cards.indices.contains(editorSel) {
                editorField("Card Title", Binding(
                    get: { cards[editorSel].title },
                    set: { cards[editorSel].title = $0; saveCards() }))
                editorField("Card Words", Binding(
                    get: { cards[editorSel].action },
                    set: { cards[editorSel].action = $0; saveCards() }))
            }
            HStack {
                Text("Chevron").font(EarnFont.bold(14)).foregroundStyle(ink)
                Spacer()
                Toggle("", isOn: $chevronOn).labelsHidden()
                    .tint(accent("#F43F5E")).accessibilityLabel("Chevron")
            }.frame(minHeight: 44)
        }
    }

    func editorField(_ label: String, _ text: Binding<String>) -> some View {
        TextField(label, text: text)
            .font(EarnFont.bold(15)).foregroundStyle(ink)
            .padding(.horizontal, 12).frame(minHeight: 48)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(ink.opacity(0.06)))
            .accessibilityLabel(label)
    }

    var cardsTab: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                editorAction("Add") {
                    snapshot()
                    cards.append(LifeCardItem(id: UUID().uuidString, title: "New",
                                              action: "Tap To Edit", colorHex: "#FFFFFF", kind: "day"))
                    editorSel = cards.count - 1; saveCards()
                }
                editorAction("Duplicate") {
                    guard cards.indices.contains(editorSel) else { return }
                    snapshot()
                    var copy = cards[editorSel]; copy.id = UUID().uuidString
                    cards.insert(copy, at: editorSel + 1); editorSel += 1; saveCards()
                }
                editorAction("Move") {
                    guard cards.count > 1, cards.indices.contains(editorSel) else { return }
                    snapshot()
                    let next = (editorSel + 1) % cards.count
                    cards.swapAt(editorSel, next); editorSel = next; saveCards()
                }
                editorAction("Delete") {
                    guard cards.count > 1, cards.indices.contains(editorSel) else { return }
                    snapshot()
                    cards.remove(at: editorSel)
                    editorSel = max(0, editorSel - 1); saveCards()
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(["Outline", "Solid", "Glass", "Glow", "Gradient"], id: \.self) { name in
                        chip(name, selected: fill == name) { fill = name }
                    }
                }
            }
        }
    }

    func editorAction(_ name: String, _ action: @escaping () -> Void) -> some View {
        Button(name) { Haptics.tap(); action() }
            .font(EarnFont.bold(13))
            .foregroundStyle(name == "Delete" ? Color.white : ink)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(name == "Delete" ? design.color("#A00200") : ink.opacity(0.06)))
            .accessibilityLabel(name)
    }

    func chip(_ name: String, selected: Bool, _ action: @escaping () -> Void) -> some View {
        Button(name) { Haptics.select(); action() }
            .font(EarnFont.bold(13))
            .foregroundStyle(selected ? Color.white : ink)
            .frame(minHeight: 44).padding(.horizontal, 14)
            .background(Capsule().fill(selected ? design.color("#A00200") : ink.opacity(0.06)))
            .accessibilityLabel(name)
    }

    var lookTab: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                ForEach(["#22C55E", "#FFFFFF", "#F43F5E", "#38BDF8", "#7C3AED", "#EA580C"], id: \.self) { hex in
                    Button {
                        guard cards.indices.contains(editorSel) else { return }
                        snapshot(); cards[editorSel].colorHex = hex; saveCards()
                    } label: {
                        Circle().fill(accent(hex)).frame(width: 44, height: 44)
                            .overlay(Circle().stroke(ink.opacity(0.25), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Color \(hex)")
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(["Gap", "Padding", "Corners", "Border", "Blur", "Shadow", "Motion", "Font"], id: \.self) { name in
                        chip(name, selected: lookAspect == name) { lookAspect = name }
                    }
                }
            }
            HStack(spacing: 10) {
                Button("-") { stepLook(-1) }
                    .font(EarnFont.extraBold(20)).foregroundStyle(ink)
                    .frame(width: 56, height: 48)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(ink.opacity(0.06)))
                    .accessibilityLabel("Less \(lookAspect)")
                Text(lookValue).font(EarnFont.bold(15)).foregroundStyle(ink)
                    .frame(maxWidth: .infinity)
                Button("+") { stepLook(1) }
                    .font(EarnFont.extraBold(20)).foregroundStyle(ink)
                    .frame(width: 56, height: 48)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(ink.opacity(0.06)))
                    .accessibilityLabel("More \(lookAspect)")
            }
        }
    }

    var lookValue: String {
        switch lookAspect {
        case "Gap": return gapMode
        case "Padding": return "\(Int(padV))"
        case "Corners": return "\(Int(radius))"
        case "Border": return border == 1.5 ? "1.5" : "\(Int(border))"
        case "Blur": return "\(Int(blur))"
        case "Shadow": return "\(Int(shadowLevel))"
        case "Motion": return "\(Int(motionMs))ms"
        default: return fontChoice
        }
    }

    func cycle(_ values: [Double], _ current: Double, _ dir: Int) -> Double {
        let i = values.firstIndex(of: current) ?? 0
        return values[min(max(i + dir, 0), values.count - 1)]
    }
    func stepLook(_ dir: Int) {
        Haptics.select()
        switch lookAspect {
        case "Gap":
            let modes = ["Tight", "Balanced", "Airy"]
            let i = modes.firstIndex(of: gapMode) ?? 1
            gapMode = modes[min(max(i + dir, 0), modes.count - 1)]
        case "Padding": padV = cycle([8, 10, 12], padV, dir)
        case "Corners": radius = cycle([10, 14, 18], radius, dir)
        case "Border": border = cycle([1, 1.5, 2.5], border, dir)
        case "Blur": blur = cycle([0, 12, 18, 24], blur, dir)
        case "Shadow": shadowLevel = cycle([0, 1, 2], shadowLevel, dir)
        case "Motion": motionMs = cycle([0, 130, 180], motionMs, dir)
        default: fontChoice = fontChoice == "Space Grotesk" ? "Manrope" : "Space Grotesk"
        }
    }

    var modeTab: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                chip("Black Night", selected: dark) { setTheme(night: true) }
                chip("Clean Ice", selected: !dark) { setTheme(night: false) }
            }
            HStack(spacing: 6) {
                ForEach(["Tight", "Balanced", "Airy"], id: \.self) { name in
                    chip(name, selected: gapMode == name) { gapMode = name }
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(["Calm", "Bold", "Airy", "Compact", "Glass"], id: \.self) { name in
                        chip(name, selected: false) { preset(name) }
                    }
                }
            }
        }
    }

    func setTheme(night: Bool) {
        design.update { d in
            if night {
                d.backgroundHex = "#000000"; d.surfaceHex = "#111419"
                d.textHex = "#F5F7FA"; d.secondaryHex = "#A8B3C2"; d.accentHex = "#F43F5E"
            } else {
                d.backgroundHex = "#F6F9FC"; d.surfaceHex = "#FFFFFF"
                d.textHex = "#0B1017"; d.secondaryHex = "#3E4959"; d.accentHex = "#E11D48"
            }
        }
    }
    func preset(_ name: String) {
        switch name {
        case "Calm": gapMode = "Balanced"; padV = 12; radius = 18; border = 1; fill = "Outline"
        case "Bold": gapMode = "Tight"; padV = 12; radius = 10; border = 2.5; fill = "Solid"
        case "Airy": gapMode = "Airy"; padV = 12; radius = 18; border = 1; fill = "Outline"
        case "Compact": gapMode = "Tight"; padV = 8; radius = 10; border = 1.5; fill = "Outline"
        default: gapMode = "Balanced"; padV = 10; radius = 14; border = 1; fill = "Glass"; blur = 18
        }
    }
}

struct HealthSheet: View {
    @Environment(PanelStore.self) var store
    @Environment(\.dismiss) var dismiss
    @AppStorage("focusOn") private var focusOn = false
    var body: some View {
        NavigationStack {
            List {
                Section("Pushups") {
                    Text("\(store.pushupsToday) Today · Goal \(store.pushupGoal)")
                    Button("Log +10") { store.pushupsToday += 10; Haptics.tap(); store.logActivity("Pushups · +10") }
                    Button("Undo 10") { store.pushupsToday = max(0, store.pushupsToday - 10) }
                    Button("Reset Today", role: .destructive) { store.pushupsToday = 0 }
                }
                Section("Focus") {
                    Toggle("Focus", isOn: $focusOn).tint(Ice.blue)
                }
                Section("Past Days") {
                    if store.pushupHistory.isEmpty { Text("No Past Days Yet").foregroundStyle(Ice.secondary) }
                    ForEach(store.pushupHistory, id: \.0) { day, count in
                        HStack { Text(day); Spacer(); Text("\(count)") }
                    }
                }
            }
            .navigationTitle("Health")
            .toolbar { ToolbarItem(placement: .confirmationAction) {
                Button("Close") { dismiss() }.accessibilityLabel("Close Health") } }
        }
    }
}

struct DaySheet: View {
    @Environment(PanelStore.self) var store
    @Environment(\.dismiss) var dismiss
    @State private var editingNextMove = false
    @State private var showChecklist = false
    var body: some View {
        NavigationStack {
            List {
                Section("Next Move") {
                    Text(store.nextMove.hasPrefix("Tap to set") ? "Tap To Set" : store.nextMove)
                    Button("Set Next Move") { editingNextMove = true }
                    Button("Tidy Checklist") { showChecklist = true }
                }
                Section("Scenes") {
                    ForEach(AxisScene.all) { scene in
                        Button {
                            Haptics.tap(); store.runScene(scene)
                        } label: {
                            HStack {
                                Image(systemName: scene.icon)
                                Text(scene.label)
                                Spacer()
                                Text(scene.blurb).foregroundStyle(Ice.secondary)
                            }
                        }.disabled(store.sceneBusy)
                    }
                    Text(store.sceneProof).font(.footnote).foregroundStyle(Ice.secondary)
                }
                Section("Recent") {
                    if store.activity.isEmpty { Text("No Activity Yet").foregroundStyle(Ice.secondary) }
                    ForEach(Array(store.activity.prefix(6).enumerated()), id: \.offset) { _, line in
                        Text(line).lineLimit(1)
                    }
                }
            }
            .navigationTitle("Day")
            .toolbar { ToolbarItem(placement: .confirmationAction) {
                Button("Close") { dismiss() }.accessibilityLabel("Close Day") } }
            .sheet(isPresented: $editingNextMove) { NextMoveSheet() }
            .sheet(isPresented: $showChecklist) { ChecklistSheet() }
        }
    }
}

struct WorkSheet: View {
    @Environment(PanelStore.self) var store
    @Environment(\.dismiss) var dismiss
    @State private var sheet: String?
    var body: some View {
        NavigationStack {
            List {
                Section("Work") {
                    Button("Job Hunt Log") { sheet = "job" }
                    Button("Car · Cruze") { sheet = "car" }
                    Button("Notes") { sheet = "notes" }
                }
                Section("Money") {
                    Text("Planner Bundle $12 · Payhip First · Staged")
                    Text("Nothing posts without your approval.")
                        .foregroundStyle(Ice.secondary)
                }
            }
            .navigationTitle("Work")
            .toolbar { ToolbarItem(placement: .confirmationAction) {
                Button("Close") { dismiss() }.accessibilityLabel("Close Work") } }
            .sheet(item: Binding(get: { sheet.map { SheetID(id: $0) } },
                                 set: { sheet = $0?.id })) { s in
                switch s.id {
                case "job": LogSheet(title: "Job & Money", storageKey: "jobEntries",
                                     noteBinding: Binding(get: { store.moneyNote }, set: { store.moneyNote = $0 }))
                case "car": LogSheet(title: "Car · Cruze", storageKey: "carEntries",
                                     noteBinding: Binding(get: { store.cruzeNote }, set: { store.cruzeNote = $0 }))
                default:
                    NavigationStack {
                        Form {
                            Section("Money And Jobs") {
                                TextEditor(text: Binding(get: { store.moneyNote }, set: { store.moneyNote = $0 }))
                                    .frame(minHeight: 110)
                            }
                            Section("Cruze") {
                                TextEditor(text: Binding(get: { store.cruzeNote }, set: { store.cruzeNote = $0 }))
                                    .frame(minHeight: 110)
                            }
                        }.navigationTitle("Notes")
                    }
                }
            }
        }
    }
}
