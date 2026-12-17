import SwiftUI

// The GitHub and X marks for the About pane, as Koban draws them.

/// Official GitHub Invertocat mark (24×24 viewBox).
struct GitHubGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 24, sy = rect.height / 24
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        var path = Path()
        path.move(to: p(12, 0.297))
        path.addCurve(to: p(0.000, 12.297), control1: p(5.370, 0.297), control2: p(0.000, 5.670))
        path.addCurve(to: p(8.205, 23.682), control1: p(0.000, 17.600), control2: p(3.438, 22.097))
        path.addCurve(to: p(9.025, 23.105), control1: p(8.805, 23.795), control2: p(9.025, 23.424))
        path.addCurve(to: p(9.010, 21.065), control1: p(9.025, 22.820), control2: p(9.015, 22.065))
        path.addCurve(to: p(4.968, 19.455), control1: p(5.672, 21.789), control2: p(4.968, 19.455))
        path.addCurve(to: p(3.633, 17.700), control1: p(4.422, 18.070), control2: p(3.633, 17.700))
        path.addCurve(to: p(3.717, 16.971), control1: p(2.546, 16.956), control2: p(3.717, 16.971))
        path.addCurve(to: p(5.555, 18.207), control1: p(4.922, 17.055), control2: p(5.555, 18.207))
        path.addCurve(to: p(9.050, 19.205), control1: p(6.625, 20.042), control2: p(8.364, 19.512))
        path.addCurve(to: p(9.810, 17.600), control1: p(9.158, 18.429), control2: p(9.467, 17.900))
        path.addCurve(to: p(4.344, 11.670), control1: p(7.145, 17.300), control2: p(4.344, 16.268))
        path.addCurve(to: p(5.579, 8.450), control1: p(4.344, 10.360), control2: p(4.809, 9.290))
        path.addCurve(to: p(5.684, 5.274), control1: p(5.444, 8.147), control2: p(5.039, 6.927))
        path.addCurve(to: p(8.984, 6.504), control1: p(5.684, 5.274), control2: p(6.689, 4.952))
        path.addCurve(to: p(11.984, 6.099), control1: p(9.944, 6.237), control2: p(10.964, 6.105))
        path.addCurve(to: p(14.984, 6.504), control1: p(13.004, 6.105), control2: p(14.024, 6.237))
        path.addCurve(to: p(18.269, 5.274), control1: p(17.264, 4.952), control2: p(18.269, 5.274))
        path.addCurve(to: p(18.389, 8.450), control1: p(18.914, 6.927), control2: p(18.509, 8.147))
        path.addCurve(to: p(19.619, 11.670), control1: p(19.154, 9.290), control2: p(19.619, 10.360))
        path.addCurve(to: p(14.144, 17.590), control1: p(19.619, 16.280), control2: p(16.814, 17.295))
        path.addCurve(to: p(14.954, 19.810), control1: p(14.564, 17.950), control2: p(14.954, 18.686))
        path.addCurve(to: p(14.939, 23.096), control1: p(14.954, 21.416), control2: p(14.939, 22.706))
        path.addCurve(to: p(15.764, 23.666), control1: p(14.939, 23.411), control2: p(15.149, 23.786))
        path.addCurve(to: p(24.000, 12.297), control1: p(20.565, 22.092), control2: p(24.000, 17.592))
        path.addCurve(to: p(12.000, 0.297), control1: p(24.000, 5.670), control2: p(18.627, 0.297))
        path.closeSubpath()
        return path
    }
}

/// Official X logo mark (24×24 viewBox, even-odd fill for the inner diagonal bar).
struct XGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 24, sy = rect.height / 24
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        var path = Path()
        path.move(to: p(18.244, 2.25))
        path.addLine(to: p(21.552, 2.25))
        path.addLine(to: p(14.325, 10.51))
        path.addLine(to: p(22.827, 21.75))
        path.addLine(to: p(16.17, 21.75))
        path.addLine(to: p(10.956, 14.933))
        path.addLine(to: p(4.99, 21.75))
        path.addLine(to: p(1.68, 21.75))
        path.addLine(to: p(9.41, 12.915))
        path.addLine(to: p(1.254, 2.25))
        path.addLine(to: p(8.08, 2.25))
        path.addLine(to: p(12.793, 8.481))
        path.closeSubpath()

        path.move(to: p(17.083, 19.77))
        path.addLine(to: p(18.916, 19.77))
        path.addLine(to: p(7.084, 4.126))
        path.addLine(to: p(5.117, 4.126))
        path.closeSubpath()
        return path
    }
}
