import SwiftUI

// Show, Pick, Prove preview. Creative permanently, inside Kayden's taste
// and brain load: black, two picks, short words, living adaptive motion.
// Preview only. A tap records the preview pick on this phone and shows a
// short confirmation. It never runs a room scene or claims proof.
struct RightNowPreview: View {
    @Environment(PanelStore.self) var store
    @Environment(\.dismiss) var dismiss
    @AppStorage("rightNowPreviewPick") private var previewPick = ""
    @State private var entered = false
    @State private var pressed: String? = nil

    private let deepRed = Color(red: 160/255, green: 2/255, blue: 0)

    private var hour: Int { Calendar.current.component(.hour, from: Date()) }

    // Labels adapt to the moment. Late morning keeps Kayden's picked
    // Game and Focus. Other hours shift the words, never the load.
    private var picks: [(key: String, label: String, icon: String)] {
        switch hour {
        case 5..<11: return [("wake", "Wake", "sunrise.fill"), ("focus", "Focus", "lamp.desk.fill")]
        case 21...23, 0..<5: return [("game", "Game", "gamecontroller.fill"), ("sleep", "Sleep", "moon.fill")]
        default: return [("game", "Game", "gamecontroller.fill"), ("focus", "Focus", "lamp.desk.fill")]
        }
    }

    // Short status from real checks only. Unknown stays unknown.
    private var status: String {
        let ps4 = store.checks["PS4"]
        if store.lightsConnected == true && ps4 == .online { return "PS4 on · Lights ready" }
        if store.lightsConnected == true { return "Lights ready" }
        if ps4 == .online { return "PS4 on" }
        if store.hubOnline == true { return "Room connected" }
        if store.hubOnline == false { return "Room not answering" }
        return "Preview · Room not checked"
    }

    private var glowColor: Color {
        previewPick == "focus" || previewPick == "wake"
            ? Color(red: 0.75, green: 0.86, blue: 1.0)
            : deepRed
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.ignoresSafeArea()
                livingGlow(size: geo.size)
                particles(size: geo.size)

                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("AXIS")
                            .font(.system(size: 12, weight: .bold)).tracking(2.2)
                            .foregroundStyle(.white.opacity(0.55))
                        Spacer()
                        Text(Date(), format: .dateTime.hour().minute())
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.55))
                        Button {
                            Haptics.tap()
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white.opacity(0.85))
                                .frame(width: 34, height: 34)
                                .background(Circle().fill(.white.opacity(0.12)))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Close preview")
                    }

                    Spacer()

                    HStack(spacing: 8) {
                        liveDot
                        Text("LIVE")
                            .font(.system(size: 11, weight: .heavy)).tracking(2.4)
                            .foregroundStyle(Color(red: 1, green: 0.42, blue: 0.38))
                    }
                    Text("Right Now")
                        .font(.system(size: min(58, geo.size.width * 0.15), weight: .heavy, design: .rounded))
                        .tracking(-1.2)
                        .foregroundStyle(.white)
                        .padding(.top, 10)
                    Text(status)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white.opacity(0.66))
                        .padding(.top, 8)
                        .animation(.easeInOut(duration: 0.35), value: status)

                    VStack(spacing: 12) {
                        ForEach(Array(picks.enumerated()), id: \.element.key) { index, pick in
                            pickButton(pick, primary: index == 0)
                        }
                    }
                    .padding(.top, 30)

                    Text(previewPick.isEmpty
                         ? "Preview only · Nothing runs yet"
                         : "Preview pick saved · Nothing ran yet")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.58))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 20)
                        .animation(.easeInOut(duration: 0.3), value: previewPick)

                    Spacer()
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 18)
                .scaleEffect(entered ? 1 : 0.94)
                .offset(y: entered ? 0 : 34)
                .opacity(entered ? 1 : 0)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.spring(response: 0.62, dampingFraction: 0.78)) { entered = true }
        }
    }

    private var liveDot: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let pulse = 0.5 + 0.5 * sin(t * 2.4)
            ZStack {
                Circle().fill(deepRed.opacity(0.35 + 0.3 * pulse))
                    .frame(width: 18 + 7 * pulse, height: 18 + 7 * pulse)
                Circle().fill(Color(red: 1, green: 0.25, blue: 0.2))
                    .frame(width: 8, height: 8)
            }
            .frame(width: 26, height: 26)
        }
    }

    // The room breathes behind the card. Glow follows the pick and the
    // hour: deep red for Game, clean ice light for Focus and Wake.
    private func livingGlow(size: CGSize) -> some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let breath = 0.5 + 0.5 * sin(t * 0.9)
            let drift = cos(t * 0.35) * 26
            ZStack {
                Circle()
                    .fill(glowColor.opacity(0.42 + 0.18 * breath))
                    .frame(width: size.width * 1.05, height: size.width * 1.05)
                    .blur(radius: 72)
                    .offset(x: size.width * 0.34 + drift, y: -size.height * 0.34)
                Circle()
                    .fill(deepRed.opacity(0.20 + 0.10 * breath))
                    .frame(width: size.width * 0.8, height: size.width * 0.8)
                    .blur(radius: 84)
                    .offset(x: -size.width * 0.42 - drift, y: size.height * 0.38)
                // Slow orbit ring, alive but never busy.
                Circle()
                    .stroke(.white.opacity(0.07), lineWidth: 1)
                    .frame(width: size.width * 1.25, height: size.width * 1.25)
                    .offset(x: size.width * 0.42, y: -size.height * 0.36)
                    .rotationEffect(.degrees(t * 4))
                LinearGradient(colors: [.clear, .black.opacity(0.72)],
                               startPoint: .center, endPoint: .bottom)
                    .ignoresSafeArea()
            }
            .animation(.spring(response: 0.7, dampingFraction: 0.82), value: previewPick)
        }
    }

    private func particles(size: CGSize) -> some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, canvasSize in
                for i in 0..<26 {
                    let seed = Double(i) * 37.7
                    let x = (sin(seed) * 0.5 + 0.5) * canvasSize.width
                    let rise = (t * (7 + Double(i % 5) * 2) + seed * 9)
                        .truncatingRemainder(dividingBy: canvasSize.height + 40)
                    let y = canvasSize.height + 20 - rise
                    let twinkle = 0.16 + 0.3 * (0.5 + 0.5 * sin(t * 1.7 + seed))
                    let r = i % 4 == 0 ? 2.1 : 1.2
                    context.fill(
                        Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)),
                        with: .color(.white.opacity(twinkle))
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func pickButton(_ pick: (key: String, label: String, icon: String), primary: Bool) -> some View {
        let selected = previewPick == pick.key
        let isPressed = pressed == pick.key
        return Button {
            Haptics.select()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.72)) {
                previewPick = pick.key
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { Haptics.success() }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: pick.icon)
                    .font(.system(size: 21, weight: .semibold))
                Text(pick.label)
                    .font(.system(size: 21, weight: .heavy, design: .rounded))
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 21, weight: .semibold))
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 22)
            .frame(maxWidth: .infinity, minHeight: 72)
            .background {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(primary
                          ? AnyShapeStyle(LinearGradient(
                                colors: [Color(red: 0.78, green: 0.03, blue: 0.02), deepRed],
                                startPoint: .topLeading, endPoint: .bottomTrailing))
                          : AnyShapeStyle(.white.opacity(selected ? 0.24 : 0.13)))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(.white.opacity(selected ? 0.55 : 0.14), lineWidth: selected ? 1.6 : 1)
            }
            .shadow(color: primary ? deepRed.opacity(selected ? 0.75 : 0.5) : .clear,
                    radius: selected ? 26 : 16, y: 8)
            .scaleEffect(isPressed ? 0.97 : selected ? 1.015 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(pick.label)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in pressed = pick.key }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { pressed = nil }
                }
        )
    }
}

struct RightNowEntry: View {
    @Binding var show: Bool
    var body: some View {
        Button { Haptics.tap(); show = true } label: {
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
    }
}
