import SwiftUI

/// The dotted grid behind the diagram, like a Freeform board. It moves and zooms with the diagram.
struct GridDots: View {
    let transform: CanvasTransform
    let color: Color

    /// The distance between dots at 100%, in points.
    private static let baseSpacing: CGFloat = 24

    var body: some View {
        Canvas { context, size in
            // Keep the dots from getting too crowded or too sparse: the spacing doubles or halves as you zoom,
            // so the dots always stay on the same underlying grid.
            var spacing = Self.baseSpacing * transform.scale
            while spacing < 18 { spacing *= 2 }
            while spacing >= 36 { spacing /= 2 }

            let radius: CGFloat = 1.4
            let startX = Self.firstPosition(offset: transform.offset.x, spacing: spacing)
            let startY = Self.firstPosition(offset: transform.offset.y, spacing: spacing)

            var dots = Path()
            for x in stride(from: startX, to: size.width + spacing, by: spacing) {
                for y in stride(from: startY, to: size.height + spacing, by: spacing) {
                    dots.addEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
                }
            }
            context.fill(dots, with: .color(color))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// The first dot position at or after 0 that lines up with the diagram's origin.
    private static func firstPosition(offset: CGFloat, spacing: CGFloat) -> CGFloat {
        let remainder = offset.truncatingRemainder(dividingBy: spacing)
        return remainder < 0 ? remainder + spacing : remainder
    }
}
