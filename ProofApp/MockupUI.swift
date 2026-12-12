import SwiftUI
import UIKit

// Mockup-matched Clean Ice components (Gemini mockups, rated by Kayden).
// Colors come from Design Control, so a hub or Settings change
// restyles every screen live. Defaults are Clean Ice.
enum Ice {
    static var design: AxisDesign { DesignStore.shared.config }
    static var canvas: Color { design.color(design.backgroundHex) }
    static var card: Color { design.color(design.surfaceHex) }
    static var ink: Color { design.color(design.textHex) }
    static var blue: Color { design.color(design.accentHex) }
    static let green = Color(red: 25/255, green: 160/255, blue: 80/255)
    static var dark: Color { design.color(design.darkHex) }
    static var secondary: Color { design.color(design.secondaryHex) }
}

struct IceHeader: View {
    var title: String
    var subtitle: String
    var backTitle: String? = nil
    var onBack: (() -> Void)? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                if let backTitle, let onBack {
                    Button(action: onBack) {
                        HStack(spacing: 3) {
                            Image(systemName: "chevron.left").font(DesignFont.f(15, .semibold))
                            Text(backTitle).font(DesignFont.f(16, .medium))
                        }.foregroundStyle(Ice.blue)
                    }.buttonStyle(.plain)
                } else {
                    Text("AXIS").font(DesignFont.f(12, .bold)).tracking(1.2).foregroundStyle(Ice.secondary)
                }
                Spacer()
                Text(Date(), format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                    .font(DesignFont.f(13, .medium)).foregroundStyle(Ice.secondary)
            }
            Text(Ice.design.label(title.lowercased(), fallback: title)).font(DesignFont.f(32, .bold)).foregroundStyle(Ice.ink).padding(.top, 6)
            if !subtitle.isEmpty {
                Text(subtitle).font(DesignFont.f(17, .semibold)).foregroundStyle(Ice.blue)
            }
        }
    }
}

struct HubPill: View {
    @Environment(PanelStore.self) var store
    var body: some View {
        let live = store.hubOnline == true
        HStack(spacing: 8) {
            Circle().fill(live ? Ice.green : Ice.secondary).frame(width: 9, height: 9)
            Text(live ? "Hub Connected · Live" : store.hubCode.isEmpty ? "Hub Not Set · Add Code In Control" : "Hub Offline · \(store.hubReason)")
                .font(DesignFont.f(15, .semibold))
                .foregroundStyle(live ? Ice.green : Ice.secondary)
            Spacer()
            if let ms = store.hubLatencyMs, live {
                Text("\(ms) ms").font(DesignFont.f(13, .medium)).foregroundStyle(Ice.green)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(live ? Ice.green.opacity(0.10) : Ice.card)
            .stroke(live ? Ice.green.opacity(0.45) : Ice.ink.opacity(0.08), lineWidth: 1))
    }
}

struct IceCard<Content: View>: View {
    var dark: Bool = false
    var blue: Bool = false
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(16 * Ice.design.spacingScale)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Ice.design.cardRadius, style: .continuous)
                .fill(blue ? Ice.blue : dark ? Ice.dark : Ice.card.opacity(Ice.design.glassOpacity))
                .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 4))
    }
}

struct IceRow: View {
    var icon: String
    var title: String
    var subtitle: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon).font(DesignFont.f(19, .medium)).foregroundStyle(Ice.ink).frame(width: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text(Ice.design.label(title.lowercased(), fallback: title)).font(DesignFont.f(16, .semibold)).foregroundStyle(Ice.ink)
                    Text(subtitle).font(DesignFont.f(13)).foregroundStyle(Ice.secondary).lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right").font(DesignFont.f(13, .semibold)).foregroundStyle(Ice.secondary.opacity(0.6))
            }.contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

struct IceChip: View {
    var title: String
    var selected: Bool = false
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(Ice.design.label(title.lowercased(), fallback: title)).font(DesignFont.f(14, .semibold))
                .foregroundStyle(selected ? .white : Ice.ink)
                .padding(.horizontal, 16).padding(.vertical, 9)
                .background(Capsule().fill(selected ? Ice.blue : Ice.ink.opacity(0.06)))
        }.buttonStyle(.plain)
    }
}

struct NextMoveSheet: View {
    @Environment(PanelStore.self) var store
    @Environment(\.dismiss) var dismiss
    @State var draft = ""
    var body: some View {
        NavigationStack {
            Form { TextField("Next Move", text: $draft) }
                .navigationTitle("Next Move")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            let t = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !t.isEmpty { store.nextMove = t; store.logActivity("Next Move · \(t)") }
                            dismiss()
                        }
                    }
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                }
                .onAppear { draft = store.nextMove.hasPrefix("Tap to set") ? "" : store.nextMove }
        }.presentationDetents([.medium])
    }
}

// Real persisted log (Job & Money / Car), saved on phone.
struct LogSheet: View {
    var title: String
    var storageKey: String
    var noteBinding: Binding<String>? = nil
    @State private var entries: [String] = []
    @State private var entry = ""
    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        TextField("Add Entry", text: $entry)
                        Button("Add") {
                            let t = entry.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !t.isEmpty else { return }
                            entries.insert(t, at: 0); entry = ""
                            UserDefaults.standard.set(entries, forKey: storageKey)
                        }.font(DesignFont.f(15, .semibold)).foregroundStyle(Ice.blue)
                    }
                }
                if let noteBinding {
                    Section("Notes") { TextEditor(text: noteBinding).frame(minHeight: 90) }
                }
                Section("Log") {
                    if entries.isEmpty { Text("No Entries Yet").foregroundStyle(Ice.secondary) }
                    ForEach(entries, id: \.self) { Text($0) }
                        .onDelete { entries.remove(atOffsets: $0); UserDefaults.standard.set(entries, forKey: storageKey) }
                }
            }
            .navigationTitle(title)
            .onAppear { entries = UserDefaults.standard.stringArray(forKey: storageKey) ?? [] }
        }
    }
}

extension View {
    func iceScreen() -> some View {
        self.background(Ice.canvas.ignoresSafeArea())
    }
}

struct ChecklistSheet: View {
    @State private var items: [String] = UserDefaults.standard.stringArray(forKey: "axisChecklist") ?? []
    @State private var done: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "axisChecklistDone") ?? [])
    @State private var entry = ""
    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        TextField("New Step", text: $entry)
                        Button("Add") {
                            let t = entry.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !t.isEmpty else { return }
                            items.append(t); entry = ""
                            UserDefaults.standard.set(items, forKey: "axisChecklist")
                        }.foregroundStyle(Ice.blue).font(DesignFont.f(15, .semibold))
                    }
                }
                Section("Today") {
                    if items.isEmpty { Text("No Steps Yet").foregroundStyle(Ice.secondary) }
                    ForEach(items, id: \.self) { item in
                        Button {
                            if done.contains(item) { done.remove(item) } else { done.insert(item) }
                            UserDefaults.standard.set(Array(done), forKey: "axisChecklistDone")
                        } label: {
                            HStack {
                                Image(systemName: done.contains(item) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(done.contains(item) ? Ice.green : Ice.secondary)
                                Text(item).foregroundStyle(Ice.ink)
                                Spacer()
                            }
                        }.buttonStyle(.plain)
                    }.onDelete {
                        items.remove(atOffsets: $0)
                        UserDefaults.standard.set(items, forKey: "axisChecklist")
                    }
                }
            }.navigationTitle("Tidy Checklist")
        }
    }
}
