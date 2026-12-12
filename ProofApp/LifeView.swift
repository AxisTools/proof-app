import SwiftUI

struct LifeView: View {
    @Environment(PanelStore.self) var store
    @State private var editingNextMove = false
    @State private var sheet: String?
    @AppStorage("focusOn") private var focusOn = false
    @AppStorage("focusStart") private var focusStart: Double = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                IceHeader(title: "Life", subtitle: "Today")
                Button { editingNextMove = true } label: {
                    IceCard(blue: true) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Next Move").font(DesignFont.f(18, .bold)).foregroundStyle(.white)
                                Text(store.nextMove.hasPrefix("Tap to set") ? "Tap to set" : store.nextMove)
                                    .font(DesignFont.f(14)).foregroundStyle(.white.opacity(0.85)).lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(DesignFont.f(15, .semibold)).foregroundStyle(.white.opacity(0.8))
                        }.padding(.vertical, 6)
                    }
                }.buttonStyle(.plain)

                IceCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Pushups").font(DesignFont.f(18, .bold)).foregroundStyle(Ice.ink)
                            Text("\(store.pushupsToday) · Today · Goal \(store.pushupGoal)").font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                        }
                        Spacer()
                        Button("+10") { store.pushupsToday += 10; Haptics.tap(); store.logActivity("Pushups · +10") }
                            .font(DesignFont.f(15, .bold)).foregroundStyle(.white)
                            .padding(.horizontal, 18).padding(.vertical, 10)
                            .background(Capsule().fill(Ice.blue))
                    }.padding(.vertical, 4)
                }

                IceCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Focus").font(DesignFont.f(18, .bold)).foregroundStyle(Ice.ink)
                            Text(focusOn ? "Active · Tap to stop" : "Ready · Tap to start").font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                        }
                        Spacer()
                        Button {
                            focusOn.toggle()
                            focusStart = focusOn ? Date().timeIntervalSince1970 : 0
                            Haptics.tap()
                        } label: {
                            Image(systemName: focusOn ? "pause.fill" : "play.fill")
                                .font(DesignFont.f(22, .bold)).foregroundStyle(Ice.blue)
                        }.buttonStyle(.plain)
                    }.padding(.vertical, 4)
                }

                IceCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("DAILY SUBPAGES").font(DesignFont.f(12, .bold)).tracking(0.6).foregroundStyle(Ice.secondary)
                        IceRow(icon: "briefcase", title: "Job & Money", subtitle: "Shift & Log") { sheet = "job" }
                        Divider()
                        IceRow(icon: "car", title: "Car", subtitle: "Cruze Care") { sheet = "car" }
                        Divider()
                        IceRow(icon: "note.text", title: "Notes", subtitle: "Money, Jobs, Cruze") { sheet = "notes" }
                        Divider()
                        IceRow(icon: "chart.bar", title: "Body History", subtitle: "Pushups · Week") { sheet = "history" }
                    }
                }

                HStack(spacing: 12) {
                    Button("Undo 10") { store.pushupsToday = max(0, store.pushupsToday - 10) }
                        .font(DesignFont.f(14, .semibold)).foregroundStyle(Ice.ink)
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Ice.card))
                    Button("Reset Today") { store.pushupsToday = 0 }
                        .font(DesignFont.f(14, .semibold)).foregroundStyle(.red)
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Ice.card))
                }
            }
            .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 110)
        }
        .iceScreen()
        .sheet(isPresented: $editingNextMove) { NextMoveSheet() }
        .sheet(item: Binding(get: { sheet.map { SheetID(id: $0) } }, set: { sheet = $0?.id })) { s in
            switch s.id {
            case "job": LogSheet(title: "Job & Money", storageKey: "jobEntries",
                                 noteBinding: Binding(get: { store.moneyNote }, set: { store.moneyNote = $0 }))
            case "car": LogSheet(title: "Car · Cruze", storageKey: "carEntries",
                                 noteBinding: Binding(get: { store.cruzeNote }, set: { store.cruzeNote = $0 }))
            case "history":
                NavigationStack {
                    List {
                        Section("Today") { Text("\(store.pushupsToday) Pushups · Goal \(store.pushupGoal)") }
                        Section("Past Days") {
                            if store.pushupHistory.isEmpty { Text("No Past Days Yet").foregroundStyle(Ice.secondary) }
                            ForEach(store.pushupHistory, id: \.0) { day, count in
                                HStack { Text(day); Spacer(); Text("\(count)") }
                            }
                        }
                    }.navigationTitle("Body History")
                }
            default:
                NavigationStack {
                    Form {
                        Section("Money And Jobs") { TextEditor(text: Binding(get: { store.moneyNote }, set: { store.moneyNote = $0 })).frame(minHeight: 110) }
                        Section("Cruze") { TextEditor(text: Binding(get: { store.cruzeNote }, set: { store.cruzeNote = $0 })).frame(minHeight: 110) }
                    }.navigationTitle("Notes")
                }
            }
        }
    }
}
