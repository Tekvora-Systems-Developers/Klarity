import SwiftUI

struct PieProgressView: View {
    let progress: Double
    var size: CGFloat = 15
    var strokeColor: Color = Color(red: 0.16, green: 0.48, blue: 0.88)

    var body: some View {
        ZStack {
            Circle()
                .stroke(strokeColor.opacity(0.65), lineWidth: size > 18 ? 1.8 : 1.35)

            if progress > 0 {
                PieSliceShape(progress: min(max(progress, 0), 1))
                    .fill(strokeColor)
                    .padding(size > 18 ? 2.5 : 1.8)
            }
        }
        .frame(width: size, height: size)
    }
}

private struct PieSliceShape: Shape {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        let startAngle = Angle.degrees(-90)
        let endAngle = Angle.degrees(-90 + 360 * progress)
        path.move(to: center)
        path.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        path.closeSubpath()
        return path
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
