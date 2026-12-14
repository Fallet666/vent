import SwiftUI

enum VentTheme: String, CaseIterable {
    static let key = "ventTheme"
    case system, light, dark, bornInVoid

    var title: LocalizedStringKey {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        case .bornInVoid: return "Born In Void"
        }
    }

    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark, .bornInVoid: return .dark
        }
    }

    static let lime = Color(red: 0.79, green: 1, blue: 0.29)
    static let lilac = Color(red: 0.78, green: 0.60, blue: 1)
}

private struct VentThemeKey: EnvironmentKey {
    static let defaultValue = VentTheme.system
}

extension EnvironmentValues {
    var ventTheme: VentTheme {
        get { self[VentThemeKey.self] }
        set { self[VentThemeKey.self] = newValue }
    }
}

struct ModeCardBackground: View {
    @Environment(\.ventTheme) private var theme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        if theme == .bornInVoid {
            shape.fill(VentTheme.lilac.opacity(0.10))
                .overlay(shape.strokeBorder(VentTheme.lilac.opacity(0.2), lineWidth: 0.6))
        } else if #available(macOS 26, *) {
            shape.fill(.white.opacity(0.1))
                .glassEffect(.regular, in: .rect(cornerRadius: 12))
        } else {
            shape.fill(.white.opacity(0.08))
        }
    }
}

struct VoidBanner: View {
    private static let artwork: NSImage? = {
        var url = Bundle.main.url(forResource: "BornInVoid", withExtension: "png")
        #if SWIFT_PACKAGE
        if url == nil && Bundle.main.bundleURL.pathExtension != "app" {
            url = Bundle.module.url(forResource: "BornInVoid", withExtension: "png")
        }
        #endif
        return url.flatMap { NSImage(contentsOf: $0) }
    }()

    var body: some View {
        Color.black.overlay {
            if let image = Self.artwork {
                Image(nsImage: image).resizable().scaledToFill()
                    .mask(LinearGradient(stops: [
                        .init(color: .clear, location: 0.29),
                        .init(color: .black, location: 0.40),
                        .init(color: .black, location: 0.60),
                        .init(color: .clear, location: 0.71)
                    ], startPoint: .leading, endPoint: .trailing))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(VentTheme.lilac.opacity(0.38), lineWidth: 0.7)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct VoidStars: View {
    var body: some View {
        Canvas { context, size in
            // Mirror the tracery and leave the middle third free for localized titles.
            let span = size.width * 0.32
            let mid = size.height / 2
            for _ in 0..<2 {
                var arch = Path()
                arch.move(to: CGPoint(x: 0, y: mid))
                arch.addCurve(to: CGPoint(x: span * 0.68, y: mid * 0.19),
                              control1: CGPoint(x: span * 0.40, y: mid),
                              control2: CGPoint(x: span * 0.55, y: mid * 1.65))
                arch.addQuadCurve(to: CGPoint(x: span, y: mid),
                                  control: CGPoint(x: span * 0.73, y: mid))
                arch.move(to: CGPoint(x: span * 0.48, y: mid))
                arch.addQuadCurve(to: CGPoint(x: span * 0.68, y: mid * 1.81),
                                  control: CGPoint(x: span * 0.64, y: mid))
                arch.addQuadCurve(to: CGPoint(x: span, y: mid),
                                  control: CGPoint(x: span * 0.73, y: mid))
                context.stroke(arch, with: .color(VentTheme.lilac.opacity(0.58)), lineWidth: 0.55)
                context.draw(Text(verbatim: "✦").font(.system(size: 9)).foregroundColor(VentTheme.lilac),
                             at: CGPoint(x: span * 0.68, y: mid))
                context.translateBy(x: size.width, y: 0)
                context.scaleBy(x: -1, y: 1)
            }
            for index in 0..<34 {
                let x = CGFloat((index * 37) % 101) / 101
                guard abs(x - 0.5) > 0.19 else { continue }
                let y = CGFloat((index * index * 13 + 19) % 71) / 100 + 0.12
                let diameter: CGFloat = index.isMultiple(of: 3) ? 1.4 : 0.8
                let rect = CGRect(x: size.width * x, y: size.height * y, width: diameter, height: diameter)
                context.fill(Path(ellipseIn: rect), with: .color(VentTheme.lilac.opacity(0.7)))
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
