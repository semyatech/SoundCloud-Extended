import SwiftUI

struct AdaptiveGlassModifier<S: Shape>: ViewModifier {
    let shape: S
    let tint: Color?
    let interactive: Bool

    @AppStorage("sc_liquid_glass_amount") private var glassAmount: Double = 0.0
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content.glassEffect(resolvedGlass(isLight: colorScheme == .light), in: shape)
    }

    private func resolvedGlass(isLight: Bool) -> Glass {
        var base: Glass
        if glassAmount >= 0.8 {
            base = .regular
        } else if glassAmount <= 0.25 {
            base = isLight ? .clear.tint(Color.black.opacity(0.06)) : .clear
        } else {
            let progress = (glassAmount - 0.25) / 0.55
            let opacity = progress * (isLight ? 0.32 : 0.40)
            let frostTint = isLight ? Color.white.opacity(opacity) : Color.black.opacity(opacity)
            base = .clear.tint(frostTint)
        }

        if let tint {
            base = base.tint(tint)
        }
        if interactive {
            base = base.interactive()
        }
        return base
    }
}

extension View {
    func adaptiveGlass<S: Shape>(in shape: S, tint: Color? = nil, interactive: Bool = false) -> some View {
        modifier(AdaptiveGlassModifier(shape: shape, tint: tint, interactive: interactive))
    }
}
