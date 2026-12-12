import SwiftUI

struct HomeView: View {
    @Environment(PanelStore.self) var store
    @Environment(DesignStore.self) var design
    @Binding var tab: Int
    @Binding var devicesAnchor: String
    @State private var editingNextMove = false
    @State private var activityFilter = "All"
    @AppStorage("lightsOn") private var lightsOn = true
    @AppStorage("lightsPreset") private var lightsPreset = "Ambient"
    @AppStorage("focusOn") private var focusOn = false

    var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        return h < 12 ? "Good morning," : h < 18 ? "Good afternoon," : "Good evening,"
    }
    var filteredActivity: [String] {
        store.activity.filter { line in
            activityFilter == "All" ||
            (activityFilter == "Hub" && (line.contains("Hub") || line.contains("Mini PC"))) ||
            (activityFilter == "Devices" && (line.contains("Lights") || line.contains("Ambient") || line.contains("Radar")))
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text("AXIS").font(DesignFont.f(12, .bold)).tracking(1.2).foregroundStyle(Ice.secondary)
                        Spacer()
                        Text(Date(), format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                            .font(DesignFont.f(13, .medium)).foregroundStyle(Ice.secondary)
                    }
                    (Text(greeting + " ").foregroundStyle(Ice.ink) + Text("Kayden").foregroundStyle(Ice.blue))
                        .font(DesignFont.f(30, .bold)).padding(.top, 6)
                }
                HubPill()

                IceCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Ask Axis").font(DesignFont.f(19, .bold)).foregroundStyle(Ice.ink)
                                Text("Local Brain · Ready").font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                            }
                            Spacer()
                            Image(systemName: "sparkles").font(DesignFont.f(20, .semibold)).foregroundStyle(Ice.blue)
                        }
                        Button { tab = design.index(forKey: "ai") } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "text.bubble").foregroundStyle(Ice.blue)
                                Text("Ask or run command...").font(DesignFont.f(14)).foregroundStyle(Ice.secondary)
                                Spacer()
                            }
                            .padding(.horizontal, 14).padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 14).stroke(Ice.ink.opacity(0.12), lineWidth: 1))
                        }.buttonStyle(.plain)
                    }
                }

                IceCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Scenes").font(DesignFont.f(17, .bold)).foregroundStyle(Ice.ink)
                            Spacer()
                            Text("One Tap, Whole Job").font(DesignFont.f(12, .semibold)).foregroundStyle(Ice.secondary)
                        }
                        HStack(spacing: 8) {
                            ForEach(AxisScene.all) { scene in
                                Button { Haptics.tap(); store.runScene(scene) } label: {
                                    VStack(spacing: 5) {
                                        Image(systemName: scene.icon)
                                            .font(DesignFont.f(18, .semibold))
                                            .foregroundStyle(store.activeScene == scene.key ? .white : Ice.blue)
                                        Text(scene.label).font(DesignFont.f(13, .bold))
                                            .foregroundStyle(store.activeScene == scene.key ? .white : Ice.ink)
                                        Text(scene.blurb).font(DesignFont.f(10, .medium))
                                            .foregroundStyle(store.activeScene == scene.key ? .white.opacity(0.85) : Ice.secondary)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity).padding(.vertical, 11)
                                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(store.activeScene == scene.key ? Ice.blue : Ice.ink.opacity(0.05)))
                                }.buttonStyle(.plain).disabled(store.sceneBusy)
                            }
                        }
                        Text(store.sceneProof).font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                HStack(spacing: 12) {
                    Button { devicesAnchor = "lights"; tab = design.index(forKey: "devices") } label: {
                        IceCard(dark: lightsOn) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack { Spacer(); Image(systemName: "lightbulb.fill").font(DesignFont.f(22)).foregroundStyle(.yellow) }
                                Text("Lights").font(DesignFont.f(18, .bold)).foregroundStyle(lightsOn ? .white : Ice.ink)
                                Text("\(lightsPreset) · \(lightsOn ? "On" : "Off")").font(DesignFont.f(13))
                                    .foregroundStyle(lightsOn ? .white.opacity(0.7) : Ice.secondary)
                            }.frame(minHeight: 74, alignment: .bottomLeading)
                        }
                    }.buttonStyle(.plain)
                    Button { tab = design.index(forKey: "ai") } label: {
                        IceCard {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack { Spacer(); Image(systemName: "sun.max.fill").font(DesignFont.f(20)).foregroundStyle(Ice.blue) }
                                Text("Brief").font(DesignFont.f(18, .bold)).foregroundStyle(Ice.ink)
                                Text("Today · Ask Axis").font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                            }.frame(minHeight: 74, alignment: .bottomLeading)
                        }
                    }.buttonStyle(.plain)
                }

                Button { editingNextMove = true } label: {
                    IceCard(blue: true) {
                        HStack(spacing: 14) {
                            Image(systemName: "checkmark.circle.fill").font(DesignFont.f(30)).foregroundStyle(.white)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Next Move").font(DesignFont.f(18, .bold)).foregroundStyle(.white)
                                Text(store.nextMove.hasPrefix("Tap to set") ? "Tap to set focus" : store.nextMove)
                                    .font(DesignFont.f(14)).foregroundStyle(.white.opacity(0.85)).lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(DesignFont.f(15, .semibold)).foregroundStyle(.white.opacity(0.8))
                        }
                    }
                }.buttonStyle(.plain)

                HStack(spacing: 12) {
                    IceCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Pushups").font(DesignFont.f(17, .bold)).foregroundStyle(Ice.ink)
                            Button { store.pushupsToday += 10; Haptics.tap(); store.logActivity("Pushups · +10") } label: {
                                Text("\(store.pushupsToday) · Log +10").font(DesignFont.f(13, .semibold)).foregroundStyle(Ice.ink)
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(Capsule().fill(Ice.ink.opacity(0.06)))
                            }.buttonStyle(.plain)
                        }
                    }
                    IceCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Focus").font(DesignFont.f(17, .bold)).foregroundStyle(Ice.ink)
                            Button { focusOn.toggle(); Haptics.tap() } label: {
                                Text(focusOn ? "Active · Pause" : "Ready · Start").font(DesignFont.f(13, .semibold)).foregroundStyle(Ice.ink)
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(Capsule().fill(Ice.ink.opacity(0.06)))
                            }.buttonStyle(.plain)
                        }
                    }
                }

                IceCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Recent Activity").font(DesignFont.f(17, .bold)).foregroundStyle(Ice.ink)
                            Spacer()
                            HStack(spacing: 2) {
                                ForEach(["All", "Hub", "Devices"], id: \.self) { f in
                                    Button(f) { activityFilter = f }
                                        .font(DesignFont.f(12, .semibold))
                                        .foregroundStyle(activityFilter == f ? Ice.blue : Ice.secondary)
                                        .padding(.horizontal, 10).padding(.vertical, 5)
                                        .background(Capsule().fill(activityFilter == f ? Ice.card : Color.clear))
                                }
                            }.padding(3).background(Capsule().fill(Ice.ink.opacity(0.06)))
                        }
                        if filteredActivity.isEmpty {
                            Text("No Activity Yet · Tap Lights Or Ask Axis").font(DesignFont.f(14)).foregroundStyle(Ice.secondary)
                        } else {
                            ForEach(Array(filteredActivity.prefix(4).enumerated()), id: \.offset) { i, line in
                                if i > 0 { Divider() }
                                Text(line).font(DesignFont.f(14, .medium)).foregroundStyle(Ice.ink).lineLimit(1)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 110)
        }
        .iceScreen()
        .sheet(isPresented: $editingNextMove) { NextMoveSheet() }
        .onAppear { if AxisAudit.state == 6 { editingNextMove = true } }
    }
}
