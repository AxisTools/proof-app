import SwiftUI
import UserNotifications

// Axis Earn, inside the one combined Axis IPA. Agreed with Kayden
// 2026-12-12: all digital products + services, Planner Bundle first at
// $12, Payhip first, payout OnePay/Chime, Cash App backup only.
// Space Grotesk titles, Manrope body, Soft Round buttons, Split Screen,
// Balanced/Airy spacing, cards adapt by situation. Nothing posts, sells,
// or spends without his approval tap or an Always Allow he set himself.
// Account, identity, tax, and payout-bank steps stay Kayden's tap.

enum EarnFont {
    static func title(_ size: CGFloat) -> Font { .custom("SpaceGrotesk-Bold", size: size) }
    static func titleMedium(_ size: CGFloat) -> Font { .custom("SpaceGrotesk-Medium", size: size) }
    static func body(_ size: CGFloat) -> Font { .custom("Manrope-Regular", size: size) }
    static func bold(_ size: CGFloat) -> Font { .custom("Manrope-Bold", size: size) }
    static func extraBold(_ size: CGFloat) -> Font { .custom("Manrope-ExtraBold", size: size) }
}

struct EarnView: View {
    @Environment(DesignStore.self) var design
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var scheme

    @AppStorage("earnApproved") private var approved = false
    @AppStorage("earnAiry") private var airy = false
    @AppStorage("earnAlwaysPost") private var alwaysPost = false
    @AppStorage("earnAlwaysPrice") private var alwaysPrice = false
    @AppStorage("earnAlwaysReply") private var alwaysReply = false
    @AppStorage("earnSaleAlerts") private var saleAlerts = false
    @State private var showPreview = false
    @State private var bucketDetail = "Paid only when confirmed in hand."
    @State private var status = ""

    private var dark: Bool { scheme == .dark || design.config.isDark }
    private var gap: CGFloat { airy ? 14 : 10 }
    private var pad: CGFloat { airy ? 16 : 14 }
    private let red = AxisTokens.deepRed

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: gap) {
                header
                splitRow
                approvalCard
                buckets
                alwaysAllowCard
                calmCard
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 116)
        }
        .background(background.ignoresSafeArea())
        .sheet(isPresented: $showPreview) { EarnPreviewSheet() }
        .onAppear {
            if status.isEmpty {
                status = approved
                    ? "Approved · Staged · Nothing Posted Yet"
                    : "Ready For Your Approval · Nothing Posted"
            }
        }
    }

    private var background: some View {
        ZStack {
            (dark ? Color.black : Ice.canvas)
            // One quiet breath of his red, top corner. Taste, not decoration.
            RadialGradient(colors: [red.opacity(dark ? 0.28 : 0.10), .clear],
                           center: .topTrailing, startRadius: 10, endRadius: 340)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("AXIS").font(EarnFont.extraBold(12)).tracking(1.6)
                    .foregroundStyle(Ice.secondary)
                Spacer()
                Button("Close") { dismiss() }
                    .font(EarnFont.bold(14)).foregroundStyle(Ice.blue)
                    .frame(minWidth: 64, minHeight: 44)
                    .accessibilityLabel("Close Money")
            }
            Text("Money").font(EarnFont.title(30)).tracking(-0.6)
                .foregroundStyle(dark ? .white : Ice.ink)
            Text("Make Cash · Digital Only")
                .font(EarnFont.body(15)).foregroundStyle(Ice.secondary)
        }
    }

    // Split Screen: product left, bank right, one glance each.
    private var splitRow: some View {
        HStack(alignment: .top, spacing: gap) {
            card(style: .glass) {
                VStack(alignment: .leading, spacing: 6) {
                    label("Next Move")
                    Text("Planner Bundle").font(EarnFont.title(22))
                        .foregroundStyle(dark ? .white : Ice.ink)
                    Text("$12 · Digital Download").font(EarnFont.bold(14))
                        .foregroundStyle(red)
                    Text("Pages for your day, money, and job hunt.")
                        .font(EarnFont.body(14)).foregroundStyle(Ice.secondary)
                }
            }
            card(style: .dark) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("AXIS BANK").font(EarnFont.extraBold(11)).tracking(1.4)
                        .foregroundStyle(.white.opacity(0.6))
                    Text("$0 Paid").font(EarnFont.title(26)).foregroundStyle(.white)
                    Text("Payhip First").font(EarnFont.bold(14)).foregroundStyle(.white)
                    Text("Payout OnePay / Chime").font(EarnFont.body(13))
                        .foregroundStyle(.white.opacity(0.7))
                    Text("Cash App Backup Only").font(EarnFont.body(13))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
        }
    }

    private var approvalCard: some View {
        card(style: .solid) {
            VStack(alignment: .leading, spacing: 12) {
                label("Approval Card")
                Text(approved ? "Planner Bundle Staged" : "Approve The Planner Listing?")
                    .font(EarnFont.titleMedium(20))
                    .foregroundStyle(dark ? .white : Ice.ink)
                Text("Listing and product are staged. Approving does not post it. Posting waits for your Payhip account tap.")
                    .font(EarnFont.body(14)).foregroundStyle(Ice.secondary)
                HStack(spacing: 10) {
                    Button {
                        Haptics.success()
                        approved = true
                        status = "Approved · Staged · Nothing Posted Yet"
                    } label: {
                        Text(approved ? "Approved" : "Approve")
                            .font(EarnFont.extraBold(17)).foregroundStyle(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 17)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(red))
                    }
                    .buttonStyle(.axisPress)
                    .accessibilityLabel("Approve")

                    Button {
                        Haptics.tap()
                        showPreview = true
                    } label: {
                        Text("Preview").font(EarnFont.extraBold(17))
                            .foregroundStyle(dark ? .white : Ice.ink)
                            .frame(maxWidth: .infinity).padding(.vertical, 17)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(dark ? Color.white.opacity(0.13) : Ice.ink.opacity(0.06)))
                    }
                    .buttonStyle(.axisPress)
                    .accessibilityLabel("Preview")
                }
                Text(status).font(EarnFont.bold(13)).foregroundStyle(Ice.green)
            }
        }
    }

    private var buckets: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: gap) {
                bucket("In", "$0", "Money in from buyers. Nothing sold yet.")
                bucket("Fees", "$0", "Payhip and payment fees come out here.")
            }
            HStack(spacing: gap) {
                bucket("Payout", "$0", "Payout to OnePay or Chime after a real sale.")
                bucket("Save", "$0", "Your save cut, set aside from every payout.")
            }
            Text(bucketDetail).font(EarnFont.body(13)).foregroundStyle(Ice.secondary)
        }
    }

    private func bucket(_ name: String, _ value: String, _ detail: String) -> some View {
        Button {
            Haptics.select()
            bucketDetail = detail
        } label: {
            card(style: .outline) {
                VStack(alignment: .leading, spacing: 4) {
                    label(name)
                    Text(value).font(EarnFont.title(24))
                        .foregroundStyle(dark ? .white : Ice.ink)
                }
            }
        }
        .buttonStyle(.axisPress)
        .accessibilityLabel(name)
    }

    private var alwaysAllowCard: some View {
        card(style: .solid) {
            VStack(alignment: .leading, spacing: 6) {
                label("Always Allow")
                Text("Ask Every Time By Default")
                    .font(EarnFont.titleMedium(19))
                    .foregroundStyle(dark ? .white : Ice.ink)
                Text("Turn one on only when you trust that task. Turn it off anytime, right here.")
                    .font(EarnFont.body(14)).foregroundStyle(Ice.secondary)
                toggleRow("Post Listing", $alwaysPost)
                Divider()
                toggleRow("Price Change", $alwaysPrice)
                Divider()
                toggleRow("Buyer Reply", $alwaysReply)
            }
        }
    }

    private func toggleRow(_ name: String, _ value: Binding<Bool>) -> some View {
        HStack {
            Text(name).font(EarnFont.bold(16))
                .foregroundStyle(dark ? .white : Ice.ink)
            Spacer()
            Toggle("", isOn: value)
                .labelsHidden()
                .tint(red)
                .accessibilityLabel("Always Allow \(name)")
        }
        .padding(.vertical, 6)
    }

    private var calmCard: some View {
        card(style: .glass) {
            VStack(alignment: .leading, spacing: 6) {
                label("Your Brain")
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Airy Spacing").font(EarnFont.bold(16))
                            .foregroundStyle(dark ? .white : Ice.ink)
                        Text(airy ? "Airy · More Room" : "Balanced · Normal")
                            .font(EarnFont.body(13)).foregroundStyle(Ice.secondary)
                    }
                    Spacer()
                    Toggle("", isOn: $airy).labelsHidden().tint(red)
                        .accessibilityLabel("Airy Spacing")
                }
                Divider()
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Sale Alerts").font(EarnFont.bold(16))
                            .foregroundStyle(dark ? .white : Ice.ink)
                        Text("Notification when a sale is confirmed.")
                            .font(EarnFont.body(13)).foregroundStyle(Ice.secondary)
                    }
                    Spacer()
                    Toggle("", isOn: $saleAlerts).labelsHidden().tint(red)
                        .accessibilityLabel("Sale Alerts")
                        .onChange(of: saleAlerts) { _, on in
                            if on {
                                UNUserNotificationCenter.current()
                                    .requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
                            }
                        }
                }
            }
        }
    }

    private func label(_ text: String) -> some View {
        Text(text.uppercased()).font(EarnFont.extraBold(11)).tracking(1.4)
            .foregroundStyle(Ice.secondary)
    }

    // Cards adapt by situation: Glass for next move and calm settings,
    // Dark for the bank, Solid for decisions, Outline for buckets.
    private enum CardStyle { case glass, solid, outline, dark }

    private func card<Content: View>(style: CardStyle,
                                     @ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(pad)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
                switch style {
                case .glass:
                    shape.fill(.ultraThinMaterial)
                        .overlay(shape.stroke(dark ? Color.white.opacity(0.14) : Color.white.opacity(0.7), lineWidth: 1))
                case .solid:
                    shape.fill(dark ? Color(red: 0.09, green: 0.09, blue: 0.10) : Color.white)
                        .shadow(color: .black.opacity(0.06), radius: 14, y: 5)
                case .outline:
                    shape.fill(dark ? Color.white.opacity(0.05) : Color.white.opacity(0.55))
                        .overlay(shape.stroke(dark ? Color.white.opacity(0.16) : Ice.ink.opacity(0.10), lineWidth: 1))
                case .dark:
                    shape.fill(Color(red: 0.06, green: 0.06, blue: 0.07))
                        .overlay(shape.stroke(Color.white.opacity(0.10), lineWidth: 1))
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.86), value: airy)
    }
}

struct EarnPreviewSheet: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var scheme
    private var dark: Bool { scheme == .dark }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Planner Bundle").font(EarnFont.title(30))
                        .foregroundStyle(dark ? .white : Ice.ink)
                    Spacer()
                    Button("Close") { dismiss() }
                        .font(EarnFont.extraBold(15))
                        .foregroundStyle(AxisTokens.deepRed)
                        .accessibilityLabel("Close Preview")
                }
                Text("$12 · Digital Download · Payhip")
                    .font(EarnFont.bold(15)).foregroundStyle(AxisTokens.deepRed)
                ForEach(["Today", "Money In", "Money Out", "Job Hunt", "Next Move", "Night Wrap"], id: \.self) { page in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(page).font(EarnFont.titleMedium(20))
                            .foregroundStyle(dark ? .white : Ice.ink)
                        ForEach(0..<3, id: \.self) { _ in
                            Rectangle().fill(Ice.secondary.opacity(0.25)).frame(height: 1)
                                .padding(.vertical, 9)
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(dark ? Color.white.opacity(0.07) : Color.white))
                }
                Text("Listing Draft, Staged")
                    .font(EarnFont.titleMedium(19))
                    .foregroundStyle(dark ? .white : Ice.ink)
                Text("Lock In Planner. Digital download. Simple pages for your day, money, and job hunt. Print or use on phone and tablet.")
                    .font(EarnFont.body(15)).foregroundStyle(Ice.secondary)
                Text("Nothing is posted. Posting waits for your approval and your Payhip account tap.")
                    .font(EarnFont.bold(14)).foregroundStyle(Ice.green)
            }
            .padding(20)
        }
        .background((dark ? Color.black : Ice.canvas).ignoresSafeArea())
        .presentationDetents([.large])
    }
}
