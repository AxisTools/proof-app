import SwiftUI
import UIKit
import Network

// Wake the mini PC before asking the Local Brain, so PC-off is not a wall.
// Magic packet to the PC network card. Harmless if it is already on.
func wakeMiniPC() {
    let mac: [UInt8] = [0xB0, 0xDC, 0xEF, 0x64, 0xDA, 0x5C]
    var packet = [UInt8](repeating: 0xFF, count: 6)
    for _ in 0..<16 { packet += mac }
    let conn = NWConnection(host: "255.255.255.255", port: 9, using: .udp)
    conn.stateUpdateHandler = { state in
        if case .ready = state {
            conn.send(content: Data(packet), completion: .contentProcessed { _ in conn.cancel() })
        }
    }
    conn.start(queue: .global())
}

struct ChatMessage: Identifiable {
    var id = UUID()
    var role: String
    var text: String
}

struct AIView: View {
    @Environment(PanelStore.self) var store
    @State private var messages: [ChatMessage] = [
        ChatMessage(role: "assistant", text: "Hey Kayden. I run on your mini PC, private and local. Ask me anything.")
    ]
    @State private var input = ""
    @State private var busy = false
    @State private var status = "Not checked"
    // Answer cache: capped, expires, tied to the model. Device and time
    // questions are never cached and never served from cache.
    struct CacheEntry: Codable { var text: String; var model: String; var savedAt: Double }
    @State private var cache: [String: CacheEntry] = [:]
    @State private var pendingScene: AxisScene? = nil
    @State private var route = "Ready"
    @State private var showModels = false
    @State private var models: [String] = []
    @State private var streamTask: Task<Void, Never>? = nil
    @State private var showChecklist = false
    @State private var showPinned = false
    @State private var timing = ""

    var body: some View {
        VStack(spacing: 12) {
            IceHeader(title: "AI", subtitle: "Axis Brain")
                .padding(.horizontal, 16).padding(.top, 12)
            Button { checkConnection() } label: {
                HStack(spacing: 8) {
                    Circle().fill(status == "Connected" ? Ice.green : Ice.secondary).frame(width: 9, height: 9)
                    Text(status == "Connected" ? "Connected · Ollama · Local Ready" : status == "Not checked" ? "Checking Axis Brain..." : "Not Connected · Tap To Check")
                        .font(DesignFont.f(15, .semibold))
                        .foregroundStyle(status == "Connected" ? Ice.green : Ice.secondary)
                    Spacer()
                    Text(route).font(DesignFont.f(13, .medium)).foregroundStyle(Ice.secondary)
                }
                .padding(.horizontal, 16).padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(status == "Connected" ? Ice.green.opacity(0.10) : Ice.card)
                    .stroke(status == "Connected" ? Ice.green.opacity(0.45) : Ice.ink.opacity(0.08), lineWidth: 1))
            }.buttonStyle(.plain).padding(.horizontal, 16)

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 12) {
                        if messages.count == 1 && !busy {
                            IceCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack(alignment: .top) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text("Ask Axis").font(DesignFont.f(19, .bold)).foregroundStyle(Ice.ink)
                                            Text("Voice Or Text Prompt").font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                                        }
                                        Spacer()
                                        Image(systemName: "sparkles").font(DesignFont.f(20, .semibold)).foregroundStyle(Ice.blue)
                                    }
                                    HStack(spacing: 8) {
                                        IceChip(title: "Check Hub") { input = "Check hub"; send() }
                                        IceChip(title: "Daily Brief") { input = "Give me my daily brief"; send() }
                                    }
                                }
                            }
                            HStack(spacing: 12) {
                                Button { loadModels(); showModels = true } label: {
                                    IceCard {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text("Model").font(DesignFont.f(17, .bold)).foregroundStyle(Ice.ink)
                                            Text(store.ollamaModel == "axis-brain" ? "Axis Brain · Local" : store.ollamaModel)
                                                .font(DesignFont.f(13)).foregroundStyle(Ice.secondary).lineLimit(1)
                                        }
                                    }
                                }.buttonStyle(.plain)
                                IceCard {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Context").font(DesignFont.f(17, .bold)).foregroundStyle(Ice.ink)
                                        Text("Hub + Life · Synced").font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                                    }
                                }
                            }
                            IceCard {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Quick Actions").font(DesignFont.f(17, .bold)).foregroundStyle(Ice.ink)
                                    IceRow(icon: "doc.text", title: "Summarize Logs", subtitle: "Tap To Run") {
                                        input = "Summarize my recent activity"; send()
                                    }
                                    Divider()
                                    IceRow(icon: "macbook.and.iphone", title: "Check Devices", subtitle: "Tap To Run") {
                                        input = "What devices are online?"; send()
                                    }
                                    Divider()
                                    IceRow(icon: "calendar", title: "Plan Next Move", subtitle: "Tap To Run") {
                                        input = "What is my next move?"; send()
                                    }
                                }
                            }
                            IceCard {
                                VStack(alignment: .leading, spacing: 12) {
                                    IceRow(icon: "pin", title: "Pinned Notes", subtitle: "Money, Jobs, Cruze") { showPinned = true }
                                    Divider()
                                    IceRow(icon: "checklist", title: "Tidy Checklist", subtitle: "Today · Tap To Open") { showChecklist = true }
                                    Divider()
                                    IceRow(icon: "clock.arrow.circlepath", title: "Recent Replies", subtitle: store.hubOnline == true ? "Hub Health · Verified" : store.hubReason) {
                                        input = "Check hub"; send()
                                    }
                                }
                            }
                        }
                        ForEach(messages) { message in
                            HStack(alignment: .top) {
                                if message.role == "user" { Spacer(minLength: 56) }
                                Text(message.text.isEmpty ? "Thinking..." : message.text)
                                    .font(message.role == "user" ? DesignFont.f(16)
                                          : .system(size: 17, design: .serif))
                                    .foregroundStyle(Ice.ink)
                                    .lineSpacing(5)
                                    .padding(.horizontal, message.role == "user" ? 14 : 2)
                                    .padding(.vertical, message.role == "user" ? 9 : 2)
                                    .background(message.role == "user"
                                                ? Ice.ink.opacity(0.07) : Color.clear)
                                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                    .frame(maxWidth: .infinity,
                                           alignment: message.role == "user" ? .trailing : .leading)
                                    .contextMenu {
                                        Button("Copy Block", systemImage: "doc.on.doc") { UIPasteboard.general.string = message.text }
                                    }
                                if message.role != "user" { Spacer(minLength: 24) }
                            }.id(message.id)
                        }
                        if !timing.isEmpty {
                            HStack { Text(timing).font(DesignFont.f(12))
                                .foregroundStyle(Ice.secondary); Spacer() }
                        }
                        if busy {
                            HStack(spacing: 8) {
                                Circle().fill(Ice.blue).frame(width: 7, height: 7)
                                Text("Thinking · Route: \(route) · Axis Brain")
                                    .font(DesignFont.f(13, .semibold)).foregroundStyle(Ice.secondary)
                                Spacer()
                            }
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 8)
                }
                .onChange(of: messages.count) { _ in
                    if let last = messages.last { withAnimation { proxy.scrollTo(last.id, anchor: .bottom) } }
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    IceChip(title: "Go") { send() }
                    IceChip(title: "Copy Block") { UIPasteboard.general.string = messages.last?.text }
                    IceChip(title: "Next Step") { input = "What is my next move?"; send() }
                    IceChip(title: "Pinned Notes") { showPinned = true }
                    IceChip(title: "Tidy Checklist") { showChecklist = true }
                }.padding(.horizontal, 16)
            }
            HStack(spacing: 8) {
                Button { loadModels(); showModels = true } label: {
                    HStack(spacing: 5) {
                        Circle().fill(status == "Connected" ? Ice.green : Ice.secondary)
                            .frame(width: 7, height: 7)
                        Text("Axis Brain · Local").font(DesignFont.f(13, .semibold))
                        Image(systemName: "chevron.down").font(DesignFont.f(10, .bold))
                    }.foregroundStyle(Ice.ink)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Capsule().fill(Ice.card))
                    .overlay(Capsule().stroke(Ice.ink.opacity(0.10), lineWidth: 1))
                }.buttonStyle(.plain).accessibilityLabel("Model")
                Spacer()
            }.padding(.horizontal, 16)
            HStack(spacing: 8) {
                TextField("Message Axis...", text: $input, axis: .vertical)
                    .font(DesignFont.f(16)).foregroundStyle(Ice.ink).lineLimit(1...4).padding(.vertical, 8)
                Button {
                    if busy { streamTask?.cancel(); busy = false; route = "Stopped" } else { send() }
                } label: {
                    Image(systemName: busy ? "stop.fill" : "arrow.up")
                        .font(DesignFont.f(17, .bold)).foregroundStyle(.white)
                        .frame(width: 42, height: 42).background(Ice.blue).clipShape(Circle())
                }.buttonStyle(.plain)
                .disabled(!busy && input.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.leading, 20).padding(.trailing, 8).padding(.vertical, 7)
            .background(Ice.card).clipShape(Capsule())
            .overlay(Capsule().stroke(Ice.ink.opacity(0.10), lineWidth: 1))
            .padding(.horizontal, 16).padding(.bottom, 104)
        }
        .iceScreen()
        .confirmationDialog("Run scene?", isPresented: Binding(
            get: { pendingScene != nil }, set: { if !$0 { pendingScene = nil } }),
            titleVisibility: .visible) {
            if let scene = pendingScene {
                Button("Run \(scene.label)") { pendingScene = nil; runSceneFromChat(scene) }
            }
            Button("Cancel", role: .cancel) { pendingScene = nil }
        } message: {
            Text("AI writes confirm first. Proof comes back from the hub before Axis says done.")
        }
        .onAppear {
            if cache.isEmpty, let data = UserDefaults.standard.data(forKey: "axisAnswerCacheV2"),
               let saved = try? JSONDecoder().decode([String: CacheEntry].self, from: data) { cache = saved }
            UserDefaults.standard.removeObject(forKey: "axisAnswerCache")
            prewarm()
            if AxisAudit.state != 7 { checkConnection() }
            if AxisAudit.state == 5 { loadModels(); showModels = true }
            if AxisAudit.state == 7 {
                route = "Mini PC"; busy = true; status = "Thinking"
                messages = [ChatMessage(role: "user", text: "Audit sample: show the thinking state."),
                            ChatMessage(role: "assistant", text: "")]
            }
        }
        .sheet(isPresented: $showModels) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Model").font(DesignFont.f(20, .bold))
                Text("Axis Brain Is The Fast Default.").font(DesignFont.f(13)).foregroundStyle(Ice.secondary)
                if models.isEmpty {
                    Text("No Answer From The PC Yet. Check Connection First.").font(DesignFont.f(14)).foregroundStyle(Ice.secondary)
                }
                ForEach(models, id: \.self) { name in
                    Button { store.ollamaModel = name; cache = [:]; saveCache(); showModels = false; prewarm() } label: {
                        HStack {
                            Text(name == "axis-brain" ? "Axis Brain" : name).font(DesignFont.f(15, .medium)).foregroundStyle(Ice.ink)
                            Spacer()
                            if name == store.ollamaModel { Image(systemName: "checkmark").foregroundStyle(Ice.blue) }
                        }.padding(12).background(Ice.canvas).clipShape(RoundedRectangle(cornerRadius: 16))
                    }.buttonStyle(.plain)
                }
                Spacer()
            }.padding(20).background(Ice.canvas).presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showPinned) {
            NavigationStack {
                Form {
                    Section("Money And Jobs") { TextEditor(text: Binding(get: { store.moneyNote }, set: { store.moneyNote = $0 })).frame(minHeight: 110) }
                    Section("Cruze") { TextEditor(text: Binding(get: { store.cruzeNote }, set: { store.cruzeNote = $0 })).frame(minHeight: 110) }
                }.navigationTitle("Pinned Notes")
            }
        }
        .sheet(isPresented: $showChecklist) { ChecklistSheet() }
    }

    func loadModels() {
        guard let url = URL(string: "http://\(store.pcAddress):11434/api/tags") else { return }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        URLSession.shared.dataTask(with: request) { data, _, _ in
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = json["models"] as? [[String: Any]] else { return }
            let names = list.compactMap { $0["name"] as? String }
            DispatchQueue.main.async { models = names }
        }.resume()
    }

    func mathAnswer(_ text: String) -> String? {
        let cleaned = text.lowercased()
            .replacingOccurrences(of: "what is", with: "")
            .replacingOccurrences(of: "?", with: "")
            .trimmingCharacters(in: .whitespaces)
        let parts = cleaned.split(separator: " ").map(String.init)
        guard parts.count == 3, let a = Double(parts[0]), let b = Double(parts[2]) else { return nil }
        let value: Double
        switch parts[1] {
        case "+", "plus": value = a + b
        case "-", "minus": value = a - b
        case "*", "x", "times": value = a * b
        case "/", "divided": guard b != 0 else { return nil }; value = a / b
        default: return nil
        }
        return value == value.rounded() ? String(Int(value)) : String(value)
    }

    func prewarm() {
        guard let url = URL(string: "http://\(store.pcAddress):11434/api/generate") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: [
            "model": store.ollamaModel, "prompt": "", "stream": false, "keep_alive": "10m",
        ])
        URLSession.shared.dataTask(with: request).resume()
    }

    func checkConnection() {
        status = "Checking \(store.pcAddress):11434..."
        guard let url = URL(string: "http://\(store.pcAddress):11434/api/tags") else {
            status = "Bad PC address. Fix it in Devices."
            return
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                if error == nil, response != nil, data != nil {
                    status = "Connected"
                } else {
                    status = "No answer from Ollama. On the PC, Ollama must be running and listening on the network, not only localhost."
                }
            }
        }.resume()
    }

    func saveCache() {
        if let data = try? JSONEncoder().encode(cache) {
            UserDefaults.standard.set(data, forKey: "axisAnswerCacheV2")
        }
    }

    // Live questions always go live. Never cached, never from cache.
    func isLiveQuery(_ lower: String) -> Bool {
        ["light", "radar", "device", "online", "time", "what day", "hub",
         "tv", "ps4", "scene", "wake", "focus", "game", "sleep", "leave",
         "pushup", "brightness", "who is awake"].contains { lower.contains($0) }
    }

    func cachedAnswer(_ lower: String) -> String? {
        guard !isLiveQuery(lower), let entry = cache[lower] else { return nil }
        let age = Date().timeIntervalSince1970 - entry.savedAt
        guard entry.model == store.ollamaModel, age < 7 * 24 * 3600 else {
            cache[lower] = nil; saveCache(); return nil
        }
        return entry.text
    }

    func storeCache(_ lower: String, _ text: String) {
        guard !isLiveQuery(lower), !text.isEmpty else { return }
        cache[lower] = CacheEntry(text: text, model: store.ollamaModel,
                                  savedAt: Date().timeIntervalSince1970)
        if cache.count > 200 {
            for key in cache.sorted(by: { $0.value.savedAt < $1.value.savedAt })
                .prefix(cache.count - 200).map({ $0.key }) { cache[key] = nil }
        }
        saveCache()
    }

    // Compaction: past 12 turns, keep the last 8 whole and fold the rest
    // into a short summary. Pinned system line always rides first.
    func compactedHistory() -> [[String: String]] {
        let turns = messages.filter { !$0.text.isEmpty }
        guard turns.count > 12 else {
            return turns.map { ["role": $0.role, "content": $0.text] }
        }
        let older = turns.dropLast(8)
        let summary = older.map { String($0.text.prefix(90)) }
            .joined(separator: " | ").prefix(1200)
        return [["role": "system", "content": "Earlier talk summary: \(summary)"]]
            + turns.suffix(8).map { ["role": $0.role, "content": $0.text] }
    }

    // Confirm first, then hub, then proof in chat. Never "sent" early.
    func runSceneFromChat(_ scene: AxisScene) {
        let replyID = UUID()
        messages.append(ChatMessage(id: replyID, role: "assistant",
                                    text: "Running \(scene.label). Waiting for hub proof..."))
        route = "Hub"
        store.runScene(scene) { message, _ in
            if let index = messages.firstIndex(where: { $0.id == replyID }) {
                messages[index].text = message
            }
        }
    }


    func send() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        input = ""
        messages.append(ChatMessage(role: "user", text: text))
        // Route order: local deterministic first, then cache, then the
        // small local model. Live device and time questions never hit
        // the cache, so a stale answer can never pose as live state.
        let lower = text.lowercased()
        if let math = mathAnswer(text) {
            route = "Phone"
            messages.append(ChatMessage(role: "assistant", text: math))
            return
        }
        if lower.contains("pushup") {
            route = "Phone"
            messages.append(ChatMessage(role: "assistant", text: "Pushups today: \(store.pushupsToday) of \(store.pushupGoal)."))
            return
        }
        if lower.contains("time") || lower.contains("what day") {
            route = "Phone"
            let f = DateFormatter(); f.dateStyle = .full; f.timeStyle = .short
            messages.append(ChatMessage(role: "assistant", text: f.string(from: Date())))
            return
        }
        if lower.contains("devices") || lower.contains("online") {
            route = "Phone"
            let online = store.devices.filter { store.state(for: $0) == .online }.map { $0.name }
            messages.append(ChatMessage(role: "assistant", text: online.isEmpty ? "No devices online in the last check. Tap Check all on Home." : "Online: \(online.joined(separator: ", "))."))
            return
        }
        if let scene = AxisScene.named(lower),
           lower.contains("light") || lower.contains("scene") || lower.contains("mode")
           || ["wake", "sleep", "leave", "focus", "game"].contains(where: { lower.contains($0) }) {
            if store.confirmAIWrites {
                pendingScene = scene
                messages.append(ChatMessage(role: "assistant",
                    text: "Run \(scene.label) scene? Lights and ambient change, proof comes back from the hub. Confirm below."))
            } else {
                runSceneFromChat(scene)
            }
            return
        }
        if lower.contains("light") {
            route = "Hub"
            let replyID = UUID()
            messages.append(ChatMessage(id: replyID, role: "assistant", text: "Checking the lights through your mini PC..."))
            store.hubAction("lights_status", label: "Lights") { message, _ in
                if let index = messages.firstIndex(where: { $0.id == replyID }) { messages[index].text = message }
            }
            return
        }
        if lower.contains("radar") || lower.contains("who is awake") {
            route = "Hub"
            let replyID = UUID()
            messages.append(ChatMessage(id: replyID, role: "assistant", text: "Checking radar through your mini PC..."))
            store.hubAction("radar_status", label: "Radar") { message, _ in
                if let index = messages.firstIndex(where: { $0.id == replyID }) { messages[index].text = message }
            }
            return
        }
        if lower.contains("next move") {
            route = "Phone"
            messages.append(ChatMessage(role: "assistant", text: "Next move: \(store.nextMove)"))
            return
        }
        if let hit = cachedAnswer(lower) {
            route = "Cache"
            messages.append(ChatMessage(role: "assistant", text: hit))
            return
        }
        busy = true
        route = text.count < 80 ? "Mini PC" : "Mini PC"
        let replyID = UUID()
        messages.append(ChatMessage(id: replyID, role: "assistant", text: ""))
        guard let url = URL(string: "http://\(store.pcAddress):11434/api/chat") else {
            busy = false
            return
        }
        let system = "You are Kaydens Axis AI, architect type responses. Lead with the answer. Plan first in plain words: structure, files, edge cases. Then clean steps, then proof. Short, scannable, no filler. Ask before anything that spends money, deletes, sends, or cannot be undone."
        // Council settings. num_ctx and threads stay in the axis-brain
        // recipe on the PC; forcing them per request would reload it.
        let shortAsk = text.count < 80
        let payload: [String: Any] = [
            "model": store.ollamaModel,
            "stream": true,
            "keep_alive": "10m",
            "options": ["num_predict": shortAsk ? 64 : 180,
                        "temperature": shortAsk ? 0.2 : 0.4,
                        "top_p": 0.9, "repeat_penalty": 1.1],
            "messages": [["role": "system", "content": system]] + compactedHistory(),
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        let pc = store.pcAddress
        let ask = text
        streamTask = Task {
            let t0 = Date()
            var firstAt: Date? = nil
            var full = ""
            wakeMiniPC()
            // 1) Axis Local Brain on the mini PC: cloned Elena files,
            //    skills, memory, tools. Plain streaming text.
            if let brainURL = URL(string: "http://\(pc):8799/chat") {
                var req = URLRequest(url: brainURL)
                req.httpMethod = "POST"; req.timeoutInterval = 60
                req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                req.httpBody = try? JSONSerialization.data(withJSONObject: ["q": ask])
                if let (bytes, response) = try? await URLSession.shared.bytes(for: req), (response as? HTTPURLResponse)?.statusCode == 200 {
                    do {
                    for try await line in bytes.lines {
                        if firstAt == nil && !line.isEmpty { firstAt = Date() }
                        full += line + "\n"
                        let snapshot = full
                        await MainActor.run {
                            if let index = messages.firstIndex(where: { $0.id == replyID }) {
                                messages[index].text = snapshot
                            }
                            status = "Connected"; route = "Local Brain"
                        }
                    }
                    } catch { }
                }
            }
            // 2) Fallback: Ollama direct, same PC, same local model.
            if full.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                do {
                    let (bytes, _) = try await URLSession.shared.bytes(for: request)
                    for try await line in bytes.lines {
                        guard let data = line.data(using: .utf8),
                              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                              let message = json["message"] as? [String: Any],
                              let chunk = message["content"] as? String else { continue }
                        if firstAt == nil && !chunk.isEmpty { firstAt = Date() }
                        full += chunk
                        let snapshot = full
                        await MainActor.run {
                            if let index = messages.firstIndex(where: { $0.id == replyID }) {
                                messages[index].text = snapshot
                            }
                            status = "Connected"; route = "Mini PC"
                        }
                    }
                } catch { }
            }
            let finalText = full.trimmingCharacters(in: .whitespacesAndNewlines)
            let firstS = firstAt.map { $0.timeIntervalSince(t0) } ?? -1
            let totalS = Date().timeIntervalSince(t0)
            await MainActor.run {
                busy = false
                if finalText.isEmpty {
                    if let index = messages.firstIndex(where: { $0.id == replyID }) {
                        messages[index].text = "Could not reach Axis Brain. Check the mini PC is on, Ollama is running, and start_axis_brain.bat is open."
                    }
                    status = "Not connected"; timing = ""
                } else {
                    timing = String(format: "First word %.2fs · Full answer %.2fs · Local", firstS, totalS)
                    storeCache(lower, finalText)
                }
            }
        }
    }
}
