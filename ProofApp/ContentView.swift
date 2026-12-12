import SwiftUI

struct HomeView: View {
    @Environment(PanelStore.self) var store
    @Binding var tab: Int
    @Binding var devicesAnchor: String
    @Binding var showRightNowPreview: Bool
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
                        Text("AXIS").font(.system(size: 12, weight: .bold)).tracking(1.2).foregroundStyle(Ice.secondary)
                        Spacer()
                        Text(Date(), format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                            .font(.system(size: 13, weight: .medium)).foregroundStyle(Ice.secondary)
                    }
                    (Text(greeting + " ").foregroundStyle(Ice.ink) + Text("Kayden").foregroundStyle(Ice.blue))
                        .font(.system(size: 30, weight: .bold)).padding(.top, 6)
                }
                HubPill()

                Button { Haptics.tap(); showRightNowPreview = true } label: {
                    HStack(spacing: 10) {
                        Circle().fill(Color(red: 160/255, green: 2/255, blue: 0)).frame(width: 10, height: 10)
                        Text("Right Now").font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                        Text("Preview").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white.opacity(0.65))
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(.white.opacity(0.65))
                    }
                    .padding(.horizontal, 16).padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.black))
                }.buttonStyle(.plain)

                IceCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Ask Axis").font(.system(size: 19, weight: .bold)).foregroundStyle(Ice.ink)
                                Text("Local Brain · Ready").font(.system(size: 13)).foregroundStyle(Ice.secondary)
                            }
                            Spacer()
                            Image(systemName: "sparkles").font(.system(size: 20, weight: .semibold)).foregroundStyle(Ice.blue)
                        }
                        Button { tab = 2 } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "text.bubble").foregroundStyle(Ice.blue)
                                Text("Ask or run command...").font(.system(size: 14)).foregroundStyle(Ice.secondary)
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
                            Text("Scenes").font(.system(size: 17, weight: .bold)).foregroundStyle(Ice.ink)
                            Spacer()
                            Text("One Tap, Whole Job").font(.system(size: 12, weight: .semibold)).foregroundStyle(Ice.secondary)
                        }
                        HStack(spacing: 8) {
                            ForEach(AxisScene.all) { scene in
                                Button { Haptics.tap(); store.runScene(scene) } label: {
                                    VStack(spacing: 5) {
                                        Image(systemName: scene.icon)
                                            .font(.system(size: 18, weight: .semibold))
                                            .foregroundStyle(store.activeScene == scene.key ? .white : Ice.blue)
                                        Text(scene.label).font(.system(size: 13, weight: .bold))
                                            .foregroundStyle(store.activeScene == scene.key ? .white : Ice.ink)
                                        Text(scene.blurb).font(.system(size: 10, weight: .medium))
                                            .foregroundStyle(store.activeScene == scene.key ? .white.opacity(0.85) : Ice.secondary)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity).padding(.vertical, 11)
                                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(store.activeScene == scene.key ? Ice.blue : Ice.ink.opacity(0.05)))
                                }.buttonStyle(.plain).disabled(store.sceneBusy)
                            }
                        }
                        Text(store.sceneProof).font(.system(size: 13)).foregroundStyle(Ice.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                HStack(spacing: 12) {
                    Button { devicesAnchor = "lights"; tab = 1 } label: {
                        IceCard(dark: lightsOn) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack { Spacer(); Image(systemName: "lightbulb.fill").font(.system(size: 22)).foregroundStyle(.yellow) }
                                Text("Lights").font(.system(size: 18, weight: .bold)).foregroundStyle(lightsOn ? .white : Ice.ink)
                                Text("\(lightsPreset) · \(lightsOn ? "On" : "Off")").font(.system(size: 13))
                                    .foregroundStyle(lightsOn ? .white.opacity(0.7) : Ice.secondary)
                            }.frame(minHeight: 74, alignment: .bottomLeading)
                        }
                    }.buttonStyle(.plain)
                    Button { tab = 2 } label: {
                        IceCard {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack { Spacer(); Image(systemName: "sun.max.fill").font(.system(size: 20)).foregroundStyle(Ice.blue) }
                                Text("Brief").font(.system(size: 18, weight: .bold)).foregroundStyle(Ice.ink)
                                Text("Today · Ask Axis").font(.system(size: 13)).foregroundStyle(Ice.secondary)
                            }.frame(minHeight: 74, alignment: .bottomLeading)
                        }
                    }.buttonStyle(.plain)
                }

                Button { editingNextMove = true } label: {
                    IceCard(blue: true) {
                        HStack(spacing: 14) {
                            Image(systemName: "checkmark.circle.fill").font(.system(size: 30)).foregroundStyle(.white)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Next Move").font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
                                Text(store.nextMove.hasPrefix("Tap to set") ? "Tap to set focus" : store.nextMove)
                                    .font(.system(size: 14)).foregroundStyle(.white.opacity(0.85)).lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
                        }
                    }
                }.buttonStyle(.plain)

                HStack(spacing: 12) {
                    IceCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Pushups").font(.system(size: 17, weight: .bold)).foregroundStyle(Ice.ink)
                            Button { store.pushupsToday += 10; Haptics.tap(); store.logActivity("Pushups · +10") } label: {
                                Text("\(store.pushupsToday) · Log +10").font(.system(size: 13, weight: .semibold)).foregroundStyle(Ice.ink)
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(Capsule().fill(Ice.ink.opacity(0.06)))
                            }.buttonStyle(.plain)
                        }
                    }
                    IceCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Focus").font(.system(size: 17, weight: .bold)).foregroundStyle(Ice.ink)
                            Button { focusOn.toggle(); Haptics.tap() } label: {
                                Text(focusOn ? "Active · Pause" : "Ready · Start").font(.system(size: 13, weight: .semibold)).foregroundStyle(Ice.ink)
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(Capsule().fill(Ice.ink.opacity(0.06)))
                            }.buttonStyle(.plain)
                        }
                    }
                }

                IceCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Recent Activity").font(.system(size: 17, weight: .bold)).foregroundStyle(Ice.ink)
                            Spacer()
                            HStack(spacing: 2) {
                                ForEach(["All", "Hub", "Devices"], id: \.self) { f in
                                    Button(f) { activityFilter = f }
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(activityFilter == f ? Ice.blue : Ice.secondary)
                                        .padding(.horizontal, 10).padding(.vertical, 5)
                                        .background(Capsule().fill(activityFilter == f ? Ice.card : Color.clear))
                                }
                            }.padding(3).background(Capsule().fill(Ice.ink.opacity(0.06)))
                        }
                        if filteredActivity.isEmpty {
                            Text("No Activity Yet · Tap Lights Or Ask Axis").font(.system(size: 14)).foregroundStyle(Ice.secondary)
                        } else {
                            ForEach(Array(filteredActivity.prefix(4).enumerated()), id: \.offset) { i, line in
                                if i > 0 { Divider() }
                                Text(line).font(.system(size: 14, weight: .medium)).foregroundStyle(Ice.ink).lineLimit(1)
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
