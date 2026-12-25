import SwiftUI

struct SceneryStyle {
    enum Plants { case bushes, orchard, trees, reeds, flowers, pines, cactus, canopy }
    let sky: [UInt32]
    let sun: UInt32
    let hills: [UInt32]
    let plants: Plants
    let seed: UInt64
}

extension Habitat {
    var scenery: SceneryStyle {
        switch id {
        case 0: return .init(sky: [0x7FC4C8, 0xBFE0CB, 0xFBE3A8], sun: 0xFFD25E, hills: [0x9CC79A, 0x5E9F78, 0x2F6F5B], plants: .bushes, seed: 3)
        case 1: return .init(sky: [0xF3A68A, 0xF9CBA0, 0xFCE8BE], sun: 0xFFF0C4, hills: [0xD9B06A, 0xA98A46, 0x5F6B38], plants: .orchard, seed: 14)
        case 2: return .init(sky: [0x4E8F92, 0x8DBBA5, 0xE6DDAE], sun: 0xFFE08A, hills: [0x6FA08A, 0x3B7362, 0x1E4A43], plants: .trees, seed: 25)
        case 3: return .init(sky: [0x6E7FB5, 0xB7A6C9, 0xF5C9B4], sun: 0xFFD9A0, hills: [0x8C93B3, 0x5C7389, 0x34505E], plants: .reeds, seed: 36)
        case 4: return .init(sky: [0x74B4E4, 0xB5DAEC, 0xFBEFC5], sun: 0xFFE27A, hills: [0xB9D27A, 0x86B45A, 0x4C8246], plants: .flowers, seed: 47)
        case 5: return .init(sky: [0x3C5B7C, 0x7F93A8, 0xE9C9A9], sun: 0xFFC98B, hills: [0x7691A0, 0x44687A, 0x1F3F50], plants: .pines, seed: 58)
        case 6: return .init(sky: [0xD9694F, 0xF09E6A, 0xFBD592], sun: 0xFFE9A8, hills: [0xDD9560, 0xB5653F, 0x7A3E30], plants: .cactus, seed: 69)
        default: return .init(sky: [0x3A3560, 0x7C5C86, 0xEFA08A], sun: 0xFFC27A, hills: [0x6A5B85, 0x3E4A6B, 0x1F2D47], plants: .canopy, seed: 80)
        }
    }
}

/// Layered hills at sunrise, drawn from a few colors so every habitat has its own morning.
struct Scenery: View {
    let style: SceneryStyle
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                Gradient(colors: style.sky.map { Color(hex: $0) }), startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height * 0.8)))
            let w = Double(size.width), h = Double(size.height)
            var random = SeededRandom(seed: style.seed)
            let r = min(w, h * 1.6) * 0.17
            let sunAt = CGPoint(x: w * (0.60 + Double(random.below(20)) / 100), y: h * 0.50)
            for k in [2.3, 1.6] {
                ctx.fill(Path(ellipseIn: CGRect(x: sunAt.x - r * k, y: sunAt.y - r * k, width: r * k * 2, height: r * k * 2)),
                         with: .color(Color(hex: style.sun).opacity(0.22)))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: sunAt.x - r, y: sunAt.y - r, width: r * 2, height: r * 2)), with: .color(Color(hex: style.sun)))

            for (i, hex) in style.hills.enumerated() {
                let base = h * (0.60 + 0.145 * Double(i)), amp = h * (0.075 - 0.012 * Double(i))
                let phase = Double(random.below(628)) / 100, waves = 1.1 + Double(random.below(90)) / 100
                func ridge(_ x: Double) -> Double {
                    let t = x / max(w, 1) * .pi * waves
                    return base + sin(t + phase) * amp + sin(t * 2.3 + phase * 1.7) * amp * 0.4
                }
                if i > 0 {
                    let count = max(4, Int(w / (i == 1 ? 34 : 58)))
                    for _ in 0..<count {
                        let x = Double(random.below(1000)) / 1000 * w
                        plant(&ctx, at: CGPoint(x: x, y: ridge(x) + 3), height: h * (i == 1 ? 0.10 : 0.17) * (0.7 + Double(random.below(60)) / 100),
                              color: Color(hex: hex), pick: random.below(4))
                    }
                }
                var path = Path()
                path.move(to: CGPoint(x: 0, y: h))
                for x in stride(from: 0.0, through: w + 6, by: 6) { path.addLine(to: CGPoint(x: x, y: ridge(x))) }
                path.addLine(to: CGPoint(x: w + 6, y: h))
                path.closeSubpath()
                ctx.fill(path, with: .color(Color(hex: hex)))
            }
        }
        .overlay { if scheme == .dark { Color(hex: 0x0B1524).opacity(0.5) } }
        .accessibilityHidden(true)
    }

    private func plant(_ ctx: inout GraphicsContext, at p: CGPoint, height h: Double, color: Color, pick: Int) {
        func oval(_ x: Double, _ y: Double, _ w: Double, _ hh: Double) -> Path { Path(ellipseIn: CGRect(x: p.x + x - w / 2, y: p.y + y - hh / 2, width: w, height: hh)) }
        func bar(_ x: Double, _ w: Double, _ hh: Double, _ y: Double = 0) -> Path {
            Path(roundedRect: CGRect(x: p.x + x - w / 2, y: p.y + y - hh, width: w, height: hh), cornerRadius: w / 2)
        }
        var shape = Path()
        switch style.plants {
        case .bushes:
            shape.addPath(oval(0, -h * 0.25, h * 0.9, h * 0.7)); shape.addPath(oval(h * 0.4, -h * 0.12, h * 0.6, h * 0.45))
        case .orchard, .trees:
            shape.addPath(bar(0, h * 0.1, h * 0.6))
            shape.addPath(oval(0, -h * 0.75, h * (style.plants == .orchard ? 0.85 : 0.6), h * (style.plants == .orchard ? 0.65 : 0.95)))
        case .canopy:
            shape.addPath(bar(0, h * 0.09, h * 1.1)); shape.addPath(oval(0, -h * 1.15, h * 1.15, h * 0.5)); shape.addPath(oval(h * 0.2, -h * 0.9, h * 0.7, h * 0.3))
        case .reeds:
            for (dx, k) in [(-0.18, 0.8), (0, 1.0), (0.2, 0.7)] {
                shape.addPath(bar(dx * h, h * 0.035, h * k)); shape.addPath(bar(dx * h, h * 0.10, h * 0.26, -h * k * 0.72))
            }
        case .flowers:
            shape.addPath(bar(0, h * 0.04, h * 0.6)); shape.addPath(oval(0, -h * 0.62, h * 0.24, h * 0.24))
            shape.addPath(bar(h * 0.2, h * 0.04, h * 0.42)); shape.addPath(oval(h * 0.2, -h * 0.44, h * 0.18, h * 0.18))
        case .pines:
            for k in 0..<3 {
                let y = -h * (0.15 + 0.3 * Double(k)), half = h * (0.32 - 0.08 * Double(k))
                shape.addPath(Path { q in
                    q.move(to: CGPoint(x: p.x - half, y: p.y + y)); q.addLine(to: CGPoint(x: p.x + half, y: p.y + y))
                    q.addLine(to: CGPoint(x: p.x, y: p.y + y - h * 0.48)); q.closeSubpath()
                })
            }
            shape.addPath(bar(0, h * 0.08, h * 0.3))
        case .cactus:
            guard pick < 2 else { shape.addPath(oval(0, 0, h * 0.5, h * 0.25)); break }
            shape.addPath(bar(0, h * 0.17, h)); shape.addPath(bar(-h * 0.24, h * 0.13, h * 0.38, -h * 0.35)); shape.addPath(bar(h * 0.24, h * 0.13, h * 0.32, -h * 0.5))
            shape.addPath(Path(roundedRect: CGRect(x: p.x - h * 0.3, y: p.y - h * 0.47, width: h * 0.3, height: h * 0.12), cornerRadius: h * 0.06))
            shape.addPath(Path(roundedRect: CGRect(x: p.x, y: p.y - h * 0.62, width: h * 0.3, height: h * 0.12), cornerRadius: h * 0.06))
        }
        ctx.fill(shape, with: .color(color))
    }
}
