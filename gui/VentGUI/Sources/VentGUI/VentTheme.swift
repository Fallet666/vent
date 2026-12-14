import SwiftUI

enum VentTheme: String, CaseIterable {
    static let key = "ventTheme"
    case system, light, dark, bornInVoid, neon, gothic, sunrise, sakura, newYear

    var title: LocalizedStringKey {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        case .bornInVoid: return "Born In Void"
        case .neon: return "Neon"
        case .gothic: return "Gothic"
        case .newYear: return "New Year"
        case .sunrise: return "Sunrise"
        case .sakura: return "Sakura"
        }
    }

    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark, .bornInVoid, .neon, .gothic, .sunrise, .sakura, .newYear: return .dark
        }
    }

    var accent: Color? {
        switch self {
        case .system, .light, .dark: return nil
        case .bornInVoid: return Self.lilac
        case .neon: return Color(rgb: 0x43F7FF)
        case .gothic: return Color(rgb: 0xFFE2DC)
        case .newYear: return Color(rgb: 0xFFE083)
        case .sunrise: return Color(rgb: 0xFFCE29)
        case .sakura: return Color(rgb: 0xFF85CD)
        }
    }

    var highlight: Color {
        switch self {
        case .bornInVoid: return Self.lime
        case .neon: return Color(rgb: 0xFF54D4)
        case .gothic: return Color(rgb: 0xFF5970)
        case .newYear: return Color(rgb: 0x85EBFF)
        case .sunrise: return Color(rgb: 0xFF8661)
        case .sakura: return Color(rgb: 0xFFD4EC)
        default: return accent ?? .accentColor
        }
    }

    var background: LinearGradient {
        let stops: [Int]
        switch self {
        case .system: stops = [0xE2E9F5, 0xCBD9F0]
        case .light: stops = [0xFFFFFF, 0xF2F3F7]
        case .dark: stops = [0x37373D, 0x19191E]
        case .bornInVoid: stops = [0x1B0E2B, 0x07050C, 0x130920]
        case .neon: stops = [0x031E35, 0x08051D, 0x480133]
        case .gothic: stops = [0x470513, 0x09050E, 0x350009]
        case .newYear: stops = [0x05366B, 0x001330, 0x0C3566]
        case .sunrise: stops = [0x530B27, 0x210520, 0x420E01]
        case .sakura: stops = [0x430C36, 0x1B071D, 0x3D0C22]
        }
        return LinearGradient(colors: stops.map(Color.init(rgb:)), startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var design: Font.Design {
        switch self {
        case .bornInVoid, .gothic, .sakura: return .serif
        case .neon: return .monospaced
        case .newYear, .sunrise: return .rounded
        default: return .default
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
    var settings = false
    @Environment(\.ventTheme) private var theme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        if let accent = theme.accent {
            shape.fill(.black.opacity(settings ? 0.81 : 0.73))
                .overlay(shape.fill(LinearGradient(colors: [accent.opacity(0.105), theme.highlight.opacity(0.045)],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing)))
                .overlay(shape.strokeBorder(accent.opacity(0.2), lineWidth: 0.6))
        } else if settings {
            RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.065))
        } else if #available(macOS 26, *) {
            shape.fill(.white.opacity(0.1))
                .glassEffect(.regular, in: .rect(cornerRadius: 12))
        } else {
            shape.fill(.white.opacity(0.08))
        }
    }
}

extension VentTheme {
    private static func image(_ name: String) -> NSImage? {
        var url = Bundle.main.url(forResource: name, withExtension: "png")
        #if SWIFT_PACKAGE
        if url == nil && Bundle.main.bundleURL.pathExtension != "app" {
            url = Bundle.module.url(forResource: name, withExtension: "png")
        }
        #endif
        return url.flatMap { NSImage(contentsOf: $0) }
    }

    private static let voidImage = image("BornInVoid")
    // Slice once, keeping the boundary pixels between panoramas out of the previews.
    private static func tiles(_ name: String, columns: Int, order: [VentTheme]) -> [VentTheme: NSImage] {
        guard let atlas = image(name)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return [:] }
        let width = atlas.width / columns
        let height = atlas.height / (order.count / columns)
        var result: [VentTheme: NSImage] = [:]
        for (index, theme) in order.enumerated() {
            let rect = CGRect(x: index % columns * width, y: index / columns * height,
                              width: width, height: height).insetBy(dx: 3, dy: 3)
            if let crop = atlas.cropping(to: rect) {
                result[theme] = NSImage(cgImage: crop, size: rect.size)
            }
        }
        return result
    }

    private static let banners: [VentTheme] = [.neon, .gothic, .sunrise, .sakura, .newYear]
    private static let scenes = tiles("ThemeArt", columns: 1, order: banners)
    private static let wallpapers = tiles("ThemeWallpapers", columns: 3, order: banners + [.bornInVoid])

    var wallpaper: NSImage? { Self.wallpapers[self] }

    var artwork: NSImage? {
        switch self {
        case .system, .light, .dark: return nil
        case .bornInVoid: return Self.voidImage
        default: return Self.scenes[self]
        }
    }
}

struct ThemeBanner: View {
    let theme: VentTheme

    var body: some View {
        Color.black.overlay {
            if let image = theme.artwork {
                Image(nsImage: image).resizable().scaledToFill()
                    .mask(LinearGradient(stops: [
                        .init(color: .clear, location: 0.29),
                        .init(color: .black, location: 0.43),
                        .init(color: .black, location: 0.57),
                        .init(color: .clear, location: 0.77)
                    ], startPoint: .leading, endPoint: .trailing))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(theme.highlight.opacity(0.48), lineWidth: 0.7)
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

private extension Color {
    init(rgb: Int) {
        self.init(red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255)
    }
}

struct ThemeSample: View {
    let theme: VentTheme
    let compact: Bool
    let selected: Bool

    var body: some View {
        let ink = theme.accent ?? (theme == .dark ? Color.white : Color(rgb: 0x192139))
        let shape = RoundedRectangle(cornerRadius: compact ? 7 : 11, style: .continuous)
        HStack(spacing: 5) {
            if let image = theme.artwork {
                Color.black
                    .overlay { Image(nsImage: image).resizable().scaledToFill() }
                    .frame(width: compact ? 29 : 36, height: compact ? 22 : 38)
                    .clipShape(RoundedRectangle(cornerRadius: compact ? 5 : 8))
                    .accessibilityHidden(true)
            } else if compact {
                Image(systemName: theme == .system ? "circle.lefthalf.filled" : theme == .light ? "sun.max.fill" : "moon.stars.fill")
                    .frame(width: compact ? 29 : 36)
                    .accessibilityHidden(true)
            }
            if !compact && theme.accent == nil { Spacer(minLength: 0) }
            Text(theme.title)
                .font(.system(size: 12, weight: .semibold, design: theme.design))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Spacer(minLength: 0)
            if compact {
                Image(systemName: "chevron.up.chevron.down").font(.caption2)
            } else if selected {
                Image(systemName: "checkmark").font(.caption.bold())
            }
        }
        .foregroundStyle(ink)
        .padding(.leading, 3).padding(.trailing, 7)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background, in: shape)
        .overlay(shape.strokeBorder(ink.opacity(selected ? 0.95 : 0.2), lineWidth: selected ? 2 : 0.7))
        .contentShape(shape)
    }
}

struct ThemeChooser: View {
    @Binding var selection: VentTheme
    @Binding var isPresented: Bool
    @Environment(\.colorScheme) private var scheme

    private func option(_ item: VentTheme) -> some View {
        Button {
            selection = item
            isPresented = false
        } label: {
            ThemeSample(theme: item, compact: false, selected: selection == item)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(item.title))
        .accessibilityAddTraits(selection == item ? .isSelected : [])
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.black.opacity(0.38))
                .onTapGesture { isPresented = false }
                .accessibilityHidden(true)
            VStack(spacing: 8) {
                HStack {
                    Text("Appearance").font(.headline)
                    Spacer()
                    Button { isPresented = false } label: {
                        Image(systemName: "xmark.circle.fill").frame(width: 24, height: 24)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Cancel"))
                    .keyboardShortcut(.cancelAction)
                }
                HStack(spacing: 4) {
                    ForEach([VentTheme.system, .light, .dark], id: \.self) { item in
                        option(item).frame(width: 88, height: 32)
                    }
                }
                ForEach([[VentTheme.neon, .gothic], [.sunrise, .sakura], [.bornInVoid, .newYear]], id: \.self) { row in
                    HStack(spacing: 8) {
                        ForEach(row, id: \.self) { item in
                            option(item).frame(width: 132, height: 44)
                        }
                    }
                }
            }
            .frame(width: 272)
            .padding(10)
            .background(scheme == .dark ? Color(rgb: 0x24242D) : Color(rgb: 0xF6F6FA),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: .black.opacity(0.22), radius: 12, y: 5)
        }
    }
}
