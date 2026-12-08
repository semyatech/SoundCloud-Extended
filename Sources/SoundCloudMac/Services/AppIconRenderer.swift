import AppKit
import SwiftUI

enum AppIconStyle: String, CaseIterable, Identifiable {
    case orange
    case obsidian
    case liquid
    case sunset

    var id: String { rawValue }

    var resourceName: String {
        "icon_\(rawValue)"
    }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .orange: return L("Классическая", "Classic", lang: lang)
        case .obsidian: return L("Тёмная", "Obsidian", lang: lang)
        case .liquid: return "Liquid Glass"
        case .sunset: return L("Закат", "Sunset", lang: lang)
        }
    }
}

enum AppIconTint: String, CaseIterable, Identifiable {
    case original
    case orange
    case blue
    case purple
    case pink
    case green
    case silver

    var id: String { rawValue }

    var previewColor: Color {
        switch self {
        case .original: return .clear
        case .orange: return .orange
        case .blue: return .blue
        case .purple: return .purple
        case .pink: return .pink
        case .green: return .green
        case .silver: return Color(white: 0.78)
        }
    }

    var nsColors: (NSColor, NSColor)? {
        switch self {
        case .original:
            return nil
        case .orange:
            return (NSColor(red: 1.0, green: 0.45, blue: 0.08, alpha: 1), NSColor(red: 0.85, green: 0.18, blue: 0.02, alpha: 1))
        case .blue:
            return (NSColor(red: 0.22, green: 0.58, blue: 0.98, alpha: 1), NSColor(red: 0.08, green: 0.28, blue: 0.78, alpha: 1))
        case .purple:
            return (NSColor(red: 0.62, green: 0.30, blue: 0.96, alpha: 1), NSColor(red: 0.30, green: 0.12, blue: 0.66, alpha: 1))
        case .pink:
            return (NSColor(red: 0.96, green: 0.30, blue: 0.54, alpha: 1), NSColor(red: 0.68, green: 0.12, blue: 0.38, alpha: 1))
        case .green:
            return (NSColor(red: 0.18, green: 0.80, blue: 0.46, alpha: 1), NSColor(red: 0.06, green: 0.44, blue: 0.24, alpha: 1))
        case .silver:
            return (NSColor(white: 0.72, alpha: 1), NSColor(white: 0.36, alpha: 1))
        }
    }
}

@MainActor
enum AppIconRenderer {
    static func render(style: AppIconStyle, tint: AppIconTint, isLiquidGlass: Bool) -> NSImage {
        let baseColors: (NSColor, NSColor, NSColor)
        switch style {
        case .orange:
            baseColors = (
                NSColor(red: 1.0, green: 0.44, blue: 0.08, alpha: 1),
                NSColor(red: 0.88, green: 0.18, blue: 0.02, alpha: 1),
                .white
            )
        case .obsidian:
            baseColors = (
                NSColor(red: 0.18, green: 0.18, blue: 0.21, alpha: 1),
                NSColor(red: 0.09, green: 0.09, blue: 0.11, alpha: 1),
                tint.nsColors?.0 ?? NSColor(red: 1.0, green: 0.42, blue: 0.08, alpha: 1)
            )
        case .liquid:
            baseColors = (
                NSColor(red: 0.16, green: 0.16, blue: 0.18, alpha: 1),
                NSColor(red: 0.10, green: 0.10, blue: 0.12, alpha: 1),
                tint.nsColors?.0 ?? NSColor(white: 0.64, alpha: 1)
            )
        case .sunset:
            baseColors = (
                NSColor(red: 0.92, green: 0.28, blue: 0.46, alpha: 1),
                NSColor(red: 0.34, green: 0.16, blue: 0.66, alpha: 1),
                .white
            )
        }

        let c1 = tint.nsColors?.0 ?? baseColors.0
        let c2 = tint.nsColors?.1 ?? baseColors.1
        let fgTop: NSColor
        let fgBottom: NSColor
        if style == .liquid && tint == .original {
            fgTop = NSColor(white: 0.68, alpha: 1)
            fgBottom = NSColor(white: 0.48, alpha: 1)
        } else if style == .obsidian && tint == .original {
            fgTop = baseColors.2
            fgBottom = baseColors.2.blended(withFraction: 0.2, of: .black) ?? baseColors.2
        } else if isLiquidGlass && tint != .original {
            fgTop = tint.nsColors?.0 ?? .white
            fgBottom = tint.nsColors?.1 ?? .white
        } else {
            fgTop = .white
            fgBottom = NSColor(white: 0.88, alpha: 1)
        }

        let bgAlpha1: CGFloat = isLiquidGlass ? (style == .liquid ? 0.96 : 0.82) : 1.0
        let bgAlpha2: CGFloat = isLiquidGlass ? (style == .liquid ? 0.98 : 0.78) : 1.0

        let size = NSSize(width: 512, height: 512)
        let img = NSImage(size: size)
        img.lockFocus()

        // Match standard macOS Dock icon grid (416x416 centered in 512x512)
        let rect = NSRect(origin: .zero, size: size)
        let insetRect = rect.insetBy(dx: 48, dy: 48)
        let clipPath = NSBezierPath(roundedRect: insetRect, xRadius: 94, yRadius: 94)
        clipPath.addClip()

        let grad = NSGradient(
            starting: c1.withAlphaComponent(bgAlpha1),
            ending: c2.withAlphaComponent(bgAlpha2)
        )
        grad?.draw(in: insetRect, angle: -90)

        // Subtle rim matching macOS Tahoe Dock icons
        let rimPath = NSBezierPath(roundedRect: insetRect.insetBy(dx: 1.5, dy: 1.5), xRadius: 92.5, yRadius: 92.5)
        rimPath.lineWidth = 1.5
        NSColor.white.withAlphaComponent(isLiquidGlass ? 0.14 : 0.10).setStroke()
        rimPath.stroke()

        // Waveform bars centered cleanly inside 416x416 squircle with subtle metallic gradient
        let heights: [CGFloat] = [56, 108, 176, 132, 204, 150, 98, 160, 78]
        let barWidth: CGFloat = 18
        let gap: CGFloat = 12
        let totalW = CGFloat(heights.count) * barWidth + CGFloat(heights.count - 1) * gap
        let startX = (512 - totalW) / 2
        let fgGrad = NSGradient(starting: fgTop, ending: fgBottom)
        for (i, h) in heights.enumerated() {
            let x = startX + CGFloat(i) * (barWidth + gap)
            let y = (512 - h) / 2
            let bar = NSBezierPath(
                roundedRect: NSRect(x: x, y: y, width: barWidth, height: h),
                xRadius: barWidth / 2,
                yRadius: barWidth / 2
            )
            fgGrad?.draw(in: bar, angle: -90)
        }

        img.unlockFocus()
        return img
    }
}
