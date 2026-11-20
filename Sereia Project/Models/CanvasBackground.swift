import AppKit
import SwiftUI

/// The four canvas backgrounds. Each one comes with its own arrow color, so arrows stay visible on every
/// background. The values live in this one table, so they are easy to adjust.
///
/// | Background | Arrows              |
/// |------------|---------------------|
/// | Dark       | light gray          |
/// | Light      | dark gray           |
/// | Solarized  | green               |
/// | Sepia      | red                 |
enum CanvasBackground: String, CaseIterable, Identifiable {
    case dark, light, solarized, sepia

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dark: "Dark"
        case .light: "Light"
        case .solarized: "Solarized"
        case .sepia: "Sepia"
        }
    }

    /// Background color as 0xRRGGBB.
    var backgroundHex: UInt32 {
        switch self {
        case .dark: 0x1E1E1E      // dark gray
        case .light: 0xF5F5F5     // soft white, so it never gets close to pure white
        case .solarized: 0x002B36 // Solarized Dark base
        case .sepia: 0xD8C3A0     // dark beige
        }
    }

    /// Arrow, line, and arrowhead color as 0xRRGGBB.
    var arrowHex: UInt32 {
        switch self {
        case .dark: 0xBDBDBD      // light gray
        case .light: 0x4A4A4A     // dark gray
        case .solarized: 0x859900 // Solarized green
        case .sepia: 0x9C2F2F     // dark red
        }
    }

    /// Highlight color, as 0xRRGGBB, for the lines that go out of the selected node (blue).
    /// Each background has its own pair, chosen so the lines stand out from the normal arrows.
    var highlightOutHex: UInt32 {
        switch self {
        case .dark: 0x5AA9FF
        case .light: 0x1A5FB4
        case .solarized: 0x4FA3FF
        case .sepia: 0x0B3F8A
        }
    }

    /// Highlight color, as 0xRRGGBB, for the lines that come into the selected node (orange).
    var highlightInHex: UInt32 {
        switch self {
        case .dark: 0xFF8A4C
        case .light: 0xC2410C
        case .solarized: 0xFF7A3D
        case .sepia: 0x8A3A00   // the hardest one: Sepia's normal arrows are red, so check this on screen
        }
    }

    /// Dark backgrounds need light toolbar text, and the other way around.
    var isDark: Bool { self == .dark || self == .solarized }

    var backgroundColor: Color { Color(hex: backgroundHex) }
    var arrowColor: Color { Color(hex: arrowHex) }

    /// The grid dots are the arrow color, faded.
    static let gridDotOpacity = 0.35
    var gridDotColor: Color { arrowColor.opacity(Self.gridDotOpacity) }

    // MARK: Colors for the web page

    var backgroundCSS: String { Self.css(backgroundHex) }
    var arrowCSS: String { Self.css(arrowHex) }
    var highlightOutCSS: String { Self.css(highlightOutHex) }
    var highlightInCSS: String { Self.css(highlightInHex) }

    var gridDotCSS: String {
        let red = (arrowHex >> 16) & 0xFF, green = (arrowHex >> 8) & 0xFF, blue = arrowHex & 0xFF
        return "rgba(\(red), \(green), \(blue), \(Self.gridDotOpacity))"
    }

    private static func css(_ hex: UInt32) -> String {
        String(format: "#%06X", hex)
    }

    // MARK: Contrast

    /// WCAG contrast ratio between the arrows and the background. Arrows must stay at 3 : 1 or better.
    var contrastRatio: Double { contrast(with: arrowHex) }

    /// WCAG contrast ratio between any color (0xRRGGBB) and this background.
    func contrast(with hex: UInt32) -> Double {
        let first = Self.luminance(backgroundHex), second = Self.luminance(hex)
        return (max(first, second) + 0.05) / (min(first, second) + 0.05)
    }

    private static func luminance(_ hex: UInt32) -> Double {
        func channel(_ value: UInt32) -> Double {
            let srgb = Double(value) / 255
            return srgb <= 0.03928 ? srgb / 12.92 : pow((srgb + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel((hex >> 16) & 0xFF) + 0.7152 * channel((hex >> 8) & 0xFF) + 0.0722 * channel(hex & 0xFF)
    }

    // MARK: Default

    /// A new diagram starts as Dark or Light to match the Mac's appearance.
    static var systemDefault: CanvasBackground {
        let match = NSApp?.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua])
        return match == .darkAqua ? .dark : .light
    }
}

extension Color {
    /// A color from a 0xRRGGBB value.
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}
