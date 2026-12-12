import SwiftUI
import Observation
import AudioToolbox
import LiquidGlassKit

// Axis Clean Ice tokens: one source of truth. Professional Apple 2026/27:
// clean ice canvas, white cards, system blue, indigo for AI/Radar, SF Rounded.
enum AxisTokens {
    // Color
    static let parchment = Color(red: 245/255, green: 247/255, blue: 250/255) // Clean Ice #F5F7FA
    static let surface = Color(red: 1, green: 1, blue: 1) // #FFFFFF
    static let subtle = Color(red: 234/255, green: 240/255, blue: 247/255) // #EAF0F7
    static let charcoal = Color(red: 17/255, green: 22/255, blue: 29/255) // Ink #11161D
    static let code = Color(red: 10/255, green: 13/255, blue: 20/255) // Dark #0A0D14
    static let elevated = Color(red: 21/255, green: 27/255, blue: 38/255) // #151B26
    static let terracotta = Color(red: 0, green: 122/255, blue: 1) // System Blue #007AFF
    static let blue = terracotta
    static let indigo = Color(red: 88/255, green: 86/255, blue: 214/255) // #5856D6
    static let liveGreen = Color(red: 48/255, green: 209/255, blue: 88/255)
    static let deepRed = Color(red: 160/255, green: 2/255, blue: 0) // LED strip red
    static let hairlineLight = charcoal.opacity(0.08)
    static let hairlineDark = parchment.opacity(0.12)

    // Radius
    static let composerRadius: CGFloat = 26
    static let bubbleRadius: CGFloat = 20
    static let cardRadius: CGFloat = 24
    static let controlRadius: CGFloat = 12

    // Spacing, 4pt grid
    static let space4: CGFloat = 4
    static let space8: CGFloat = 8
    static let space12: CGFloat = 12
    static let space16: CGFloat = 16
    static let space20: CGFloat = 20
    static let space24: CGFloat = 24
    static let space32: CGFloat = 32

    // Type
    static let assistantFont = Font.system(size: 17, design: .rounded)
    static let codeFont = Font.system(size: 13, design: .monospaced)
    static func uiFont(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        DesignFont.f(size, weight)
    }
    static func serifFont(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        DesignFont.f(size, weight)
    }
    static func monoFont(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        DesignFont.f(size, weight)
    }

    // Motion
    static var spring: Animation { .spring(response: 0.35, dampingFraction: 0.86) }
}

// Press feedback used by primary controls: a small settle, never a jump.
struct AxisPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(AxisTokens.spring, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == AxisPressStyle {
    static var axisPress: AxisPressStyle { AxisPressStyle() }
}

enum ThemeFamily: String, CaseIterable, Identifiable {
    case cleanLight = "Clean Ice"
    case lightDense = "Light Dense"
    case lightWarm = "Light Warm"
    case pureBlack = "Pure Black"
    case blackTiles = "Black Tiles"
    case blackLines = "Black Lines"
    case frostedGlass = "Frosted Glass"
    case axisLayered = "Clean Ice Layered"
    case axisBento = "Clean Ice Bento"
    var id: String { rawValue }
    var isDark: Bool {
        switch self {
        case .pureBlack, .blackTiles, .blackLines, .frostedGlass: return true
        default: return false
        }
    }
    var blurb: String {
        switch self {
        case .cleanLight: return "White cards on clean ice"
        case .lightDense: return "Smaller, tighter, more on screen"
        case .lightWarm: return "Soft light surfaces"
        case .pureBlack: return "Pure black, solid cards, no glow"
        case .blackTiles: return "Pure black icon tiles"
        case .blackLines: return "Pure black, thin lines, lots of space"
        case .frostedGlass: return "Frosted glass in the dark"
        case .axisLayered: return "Clean Ice with layered depth"
        case .axisBento: return "Clean Ice bento tiles"
        }
    }
}

enum GlassStyle: String, CaseIterable, Identifiable {
    case solid = "Solid"
    case frosted = "Frosted"
    case tinted = "Tinted"
    var id: String { rawValue }
}

enum TintChoice: String, CaseIterable, Identifiable {
    case none = "None"
    case warm = "Warm"
    case cool = "Cool"
    case pink = "Pink"
    case green = "Green"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .none: return .clear
        case .warm: return Color(red: 1.0, green: 0.72, blue: 0.45)
        case .cool: return Color(red: 0.45, green: 0.65, blue: 1.0)
        case .pink: return Color(red: 1.0, green: 0.45, blue: 0.62)
        case .green: return Color(red: 0.45, green: 0.9, blue: 0.62)
        }
    }
}

enum Density: String, CaseIterable, Identifiable {
    case compact = "Compact"
    case regular = "Regular"
    case roomy = "Roomy"
    var id: String { rawValue }
    var spacing: CGFloat { self == .compact ? AxisTokens.space8 : self == .regular ? AxisTokens.space12 : AxisTokens.space20 }
    var pad: CGFloat { self == .compact ? AxisTokens.space12 : self == .regular ? AxisTokens.space16 : AxisTokens.space20 }
}

enum CornerStyle: String, CaseIterable, Identifiable {
    case sharp = "Sharp"
    case soft = "Soft"
    case round = "Round"
    var id: String { rawValue }
    var radius: CGFloat { self == .sharp ? 8 : self == .soft ? AxisTokens.cardRadius : 28 }
}

struct PanelTheme {
    var family: ThemeFamily
    var glass: GlassStyle
    var tint: TintChoice
    var density: Density
    var corners: CornerStyle
    var accent: Color

    var bg: Color {
        switch family {
        case .cleanLight, .lightDense, .axisLayered, .axisBento: return AxisTokens.parchment
        case .lightWarm: return AxisTokens.subtle
        case .pureBlack, .blackTiles, .blackLines: return AxisTokens.code
        case .frostedGlass: return AxisTokens.code
        }
    }
    var card: Color {
        switch family {
        case .cleanLight, .lightDense, .lightWarm, .axisLayered: return AxisTokens.surface
        case .axisBento: return AxisTokens.subtle
        case .pureBlack, .blackTiles: return AxisTokens.elevated
        case .blackLines: return .clear
        case .frostedGlass: return AxisTokens.elevated.opacity(0.72)
        }
    }
    var subtle: Color { family.isDark ? AxisTokens.elevated : AxisTokens.subtle }
    var codeBg: Color { AxisTokens.code }
    var text: Color { family.isDark ? AxisTokens.parchment : AxisTokens.charcoal }
    var secondary: Color {
        family.isDark ? AxisTokens.parchment.opacity(0.62) : AxisTokens.charcoal.opacity(0.55)
    }
    var line: Color { family.isDark ? AxisTokens.hairlineDark : AxisTokens.hairlineLight }
    var radius: CGFloat { corners.radius }
}

@Observable
final class ThemeStore {
    var familyRaw: String { didSet { save("themeFamily", familyRaw) } }
    var glassRaw: String { didSet { save("glassStyle", glassRaw) } }
    var tintRaw: String { didSet { save("tintChoice", tintRaw) } }
    var densityRaw: String { didSet { save("density", densityRaw) } }
    var cornersRaw: String { didSet { save("corners", cornersRaw) } }
    var accentName: String { didSet { save("accentName", accentName) } }
    var soundsOn: Bool { didSet { UserDefaults.standard.set(soundsOn, forKey: "soundsOn") } }
    var autoTheme: Bool { didSet { UserDefaults.standard.set(autoTheme, forKey: "autoTheme") } }
    var hapticsOn: Bool { didSet { UserDefaults.standard.set(hapticsOn, forKey: "hapticsOn") } }

    init() {
        let d = UserDefaults.standard
        familyRaw = d.string(forKey: "themeFamily") ?? ThemeFamily.pureBlack.rawValue
        glassRaw = d.string(forKey: "glassStyle") ?? GlassStyle.solid.rawValue
        tintRaw = d.string(forKey: "tintChoice") ?? TintChoice.none.rawValue
        densityRaw = d.string(forKey: "density") ?? Density.regular.rawValue
        cornersRaw = d.string(forKey: "corners") ?? CornerStyle.soft.rawValue
        accentName = d.string(forKey: "accentName") ?? "Blue"
        if !d.bool(forKey: "axisDesignV4") {
            d.set(true, forKey: "axisDesignV4")
            familyRaw = ThemeFamily.axisLayered.rawValue
            d.set(ThemeFamily.axisLayered.rawValue, forKey: "themeFamily")
        }
        if !d.bool(forKey: "axisPremiumV2") {
            // Premium day/night: parchment editorial by day, black glass at
            // night, frosted chrome, deep red primary/live, terracotta editorial.
            d.set(true, forKey: "axisPremiumV2")
            d.set(true, forKey: "autoTheme")
            glassRaw = GlassStyle.frosted.rawValue
            d.set(GlassStyle.frosted.rawValue, forKey: "glassStyle")
            accentName = "Deep Red"
            d.set("Deep Red", forKey: "accentName")
        }
        if !d.bool(forKey: "axisCleanIceV1") {
            // Kayden picked Clean Ice. Replace premium look fully, clean formatting.
            d.set(true, forKey: "axisCleanIceV1")
            d.set(true, forKey: "autoTheme")
            familyRaw = ThemeFamily.cleanLight.rawValue
            d.set(ThemeFamily.cleanLight.rawValue, forKey: "themeFamily")
            glassRaw = GlassStyle.frosted.rawValue
            d.set(GlassStyle.frosted.rawValue, forKey: "glassStyle")
            accentName = "Blue"
            d.set("Blue", forKey: "accentName")
            cornersRaw = CornerStyle.soft.rawValue
            d.set(CornerStyle.soft.rawValue, forKey: "corners")
        }
        if !d.bool(forKey: "axisClaudeV1") {
            // One-time design migration: terracotta accent, solid surface cards.
            // Family and every other choice the user made stay untouched.
            d.set(true, forKey: "axisClaudeV1")
            accentName = "Blue"
            d.set("Blue", forKey: "accentName")
            glassRaw = GlassStyle.frosted.rawValue
            d.set(GlassStyle.frosted.rawValue, forKey: "glassStyle")
        }
        soundsOn = d.object(forKey: "soundsOn") as? Bool ?? true
        hapticsOn = d.object(forKey: "hapticsOn") as? Bool ?? true
        autoTheme = d.bool(forKey: "autoTheme")
        if !d.bool(forKey: "axisCleanIceV2") {
            // Real-control build: Clean Ice stays, dark side is Clean Ice dark.
            d.set(true, forKey: "axisCleanIceV2")
            d.set(true, forKey: "autoTheme")
            autoTheme = true
            accentName = "Blue"
            d.set("Blue", forKey: "accentName")
        }
    }

    private func save(_ key: String, _ value: String) {
        UserDefaults.standard.set(value, forKey: key)
    }

    var family: ThemeFamily { ThemeFamily(rawValue: familyRaw) ?? .pureBlack }
    var accent: Color {
        switch accentName {
        case "Blue": return AxisTokens.blue
        case "Indigo": return AxisTokens.indigo
        case "Terracotta": return AxisTokens.blue
        case "Deep Red": return AxisTokens.deepRed
        case "Pink": return Color(red: 1.0, green: 0.22, blue: 0.37)
        case "Green": return Color(red: 0.20, green: 0.78, blue: 0.35)
        case "Orange": return Color(red: 1.0, green: 0.58, blue: 0.0)
        case "Purple": return Color(red: 0.69, green: 0.32, blue: 0.87)
        case "White": return family.isDark ? .white : .black
        default: return AxisTokens.blue
        }
    }
    var theme: PanelTheme {
        PanelTheme(
            family: family,
            glass: GlassStyle(rawValue: glassRaw) ?? .solid,
            tint: TintChoice(rawValue: tintRaw) ?? .none,
            density: Density(rawValue: densityRaw) ?? .regular,
            corners: CornerStyle(rawValue: cornersRaw) ?? .soft,
            accent: accent
        )
    }
    func applyAutoIfNeeded() {
        guard autoTheme else { return }
        let hour = Calendar.current.component(.hour, from: Date())
        let wantDark = hour >= 20 || hour < 8
        if wantDark && !family.isDark { familyRaw = ThemeFamily.frostedGlass.rawValue }
        if !wantDark && family.isDark { familyRaw = ThemeFamily.cleanLight.rawValue }
    }
    func reset() {
        familyRaw = ThemeFamily.cleanLight.rawValue
        glassRaw = GlassStyle.frosted.rawValue
        tintRaw = TintChoice.none.rawValue
        densityRaw = Density.regular.rawValue
        cornersRaw = CornerStyle.soft.rawValue
        accentName = "Blue"
    }
    func tapSound() {
        guard soundsOn else { return }
        AudioServicesPlaySystemSound(1104)
    }
}

struct PanelBackground: View {
    var theme: PanelTheme
    var body: some View {
        theme.bg.ignoresSafeArea() // flat canvas, no glow gradient
    }
}

struct CardBackground: ViewModifier {
    var theme: PanelTheme
    func body(content: Content) -> some View {
        content.background {
            RoundedRectangle(cornerRadius: theme.radius)
                .fill(theme.card)
                .overlay(RoundedRectangle(cornerRadius: theme.radius).stroke(theme.line, lineWidth: 1))
        }
        .animation(AxisTokens.spring, value: theme.family)
    }
}

extension View {
    func panelCard(_ theme: PanelTheme) -> some View { modifier(CardBackground(theme: theme)) }
}

// One header pattern for every screen. Same kind of element, same style, everywhere.
struct ScreenHeader: View {
    let title: String
    let subtitle: String
    let theme: PanelTheme
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("AXIS")
                .font(AxisTokens.uiFont(13, weight: .semibold))
                .tracking(1)
                .foregroundStyle(theme.secondary)
            Text(title)
                .font(AxisTokens.uiFont(34, weight: .bold))
                .tracking(-0.5)
                .foregroundStyle(theme.text)
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(AxisTokens.uiFont(15))
                    .foregroundStyle(theme.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// The axis: Axis's one deliberate distinctive choice, a hairline timeline with nodes.
struct AxisLine: View {
    let theme: PanelTheme
    var body: some View {
        Rectangle()
            .fill(theme.line)
            .frame(width: 1)
    }
}

// Native iPhone feel: real haptics, the way Apple apps respond to touch.
import UIKit
enum Haptics {
    static var on: Bool { UserDefaults.standard.object(forKey: "hapticsOn") as? Bool ?? true }
    static func tap() { if on { UIImpactFeedbackGenerator(style: .light).impactOccurred() } }
    static func success() { if on { UINotificationFeedbackGenerator().notificationOccurred(.success) } }
    static func select() { if on { UISelectionFeedbackGenerator().selectionChanged() } }
}
