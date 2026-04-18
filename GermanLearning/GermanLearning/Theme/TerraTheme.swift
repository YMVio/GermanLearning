import SwiftUI
#if canImport(AppKit)
import AppKit
#endif

// MARK: - Readable text on cream / materials (macOS)
//
// On macOS, `.primary` / sidebar vibrancy can render as low-contrast or “invisible” on light
// custom backgrounds. Use semantic AppKit label colors for guaranteed contrast.

enum TerraReadable {
    static var primary: Color {
        #if os(macOS)
        Color(nsColor: .labelColor)
        #else
        Color.primary
        #endif
    }

    static var secondary: Color {
        #if os(macOS)
        Color(nsColor: .secondaryLabelColor)
        #else
        Color.secondary
        #endif
    }
}

// MARK: - Colors
// Terra* named colors live in Assets.xcassets; Xcode generates `Color.terraPrimary`, etc.
// Palette: warm cream surfaces + duck-egg teal CTAs (vocabulary-app inspired).

// MARK: - Typography

/// **Sans** for UI chrome; **serif** for German/Chinese headwords and example sentences.
enum TerraType {
    /// Hero titles (onboarding-style headlines).
    static let title1: Font = .system(size: 30, weight: .semibold, design: .serif)

    /// Section titles — sans, bold.
    static let headline: Font = .system(size: 17, weight: .bold, design: .default)

    /// Body — sans.
    static let body: Font = .system(size: 14, weight: .regular, design: .default)

    /// Caption — sans.
    static let caption: Font = .system(size: 12, weight: .regular, design: .default)

    /// Small uppercase labels (e.g. GERMAN / CHINESE).
    static let overline: Font = .system(size: 10, weight: .semibold, design: .default)

    /// German / Chinese lemma on cards.
    static func lemma(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    /// German example on card back (serif, slightly smaller than body UI).
    static let exampleSerif: Font = .system(size: 15, weight: .regular, design: .serif)
}

// MARK: - Surfaces

/// Soft elevated card — large radius like the reference vocabulary UI.
struct TerraCardStyle: ViewModifier {
    var cornerRadius: CGFloat = 24

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.terraSurface)
                    .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
                    .shadow(color: Color.black.opacity(0.06), radius: 16, x: 0, y: 8)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.terraStone.opacity(0.55), lineWidth: 1)
            )
    }
}

extension View {
    func terraCard(cornerRadius: CGFloat = 24) -> some View {
        modifier(TerraCardStyle(cornerRadius: cornerRadius))
    }
}

// MARK: - Pill buttons (teal primary + muted secondary)

struct TerraPrimaryPillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold, design: .default))
            .padding(.vertical, 12)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.terraPrimary.opacity(configuration.isPressed ? 0.85 : 1.0))
            )
            .foregroundStyle(Color.white)
    }
}

/// Desktop-friendly primary button: constrained radius (10–12) instead of a full pill.
struct TerraPrimaryRoundedButtonStyle: ButtonStyle {
    var cornerRadius: CGFloat = 12

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold, design: .default))
            .padding(.vertical, 12)
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.terraPrimary.opacity(configuration.isPressed ? 0.85 : 1.0))
            )
            .foregroundStyle(Color.white)
    }
}

struct TerraSecondaryRoundedButtonStyle: ButtonStyle {
    var cornerRadius: CGFloat = 12

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold, design: .default))
            .padding(.vertical, 12)
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.terraStone.opacity(configuration.isPressed ? 0.35 : 0.22))
            )
            .foregroundStyle(TerraReadable.primary)
    }
}

struct TerraTertiaryRoundedOutlineButtonStyle: ButtonStyle {
    var cornerRadius: CGFloat = 12

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold, design: .default))
            .padding(.vertical, 12)
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.terraError.opacity(0.55), lineWidth: 1.5)
                    .background(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).fill(Color.terraSurface.opacity(0.001)))
            )
            .foregroundStyle(Color.terraError)
            .opacity(configuration.isPressed ? 0.75 : 1.0)
    }
}

struct TerraSecondaryPillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold, design: .default))
            .padding(.vertical, 12)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.terraStone.opacity(configuration.isPressed ? 0.35 : 0.22))
            )
            .foregroundStyle(Color.primary)
    }
}

struct TerraMutedOutlinePillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold, design: .default))
            .padding(.vertical, 12)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity)
            .background(
                Capsule(style: .continuous)
                    .strokeBorder(Color.terraError.opacity(0.55), lineWidth: 1.5)
                    .background(Capsule(style: .continuous).fill(Color.terraSurface.opacity(0.001)))
            )
            .foregroundStyle(Color.terraError)
            .opacity(configuration.isPressed ? 0.75 : 1.0)
    }
}
