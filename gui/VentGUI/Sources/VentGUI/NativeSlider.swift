import SwiftUI
import AppKit

struct NativeSlider: NSViewRepresentable {
    @Environment(\.ventTheme) private var theme
    @Binding var value: Double
    var range: ClosedRange<Double> { scale.range }
    let scale: SliderScale
    let labels: [Double: String]
    let isEnabled: Bool
    let onEditingChanged: ((Bool) -> Void)?

    static func temperature(_ value: Binding<Double>, range: ClosedRange<Double>, unit: TemperatureUnit,
                            onEditingChanged: ((Bool) -> Void)? = nil) -> some View {
        let ticks = unit.sliderTicks(in: range)
        let interval = unit == .celsius ? 10 : 20
        let labels = ticks.reduce(into: [Double: String]()) { labels, tick in
            let displayed = Int(unit.convert(tick).rounded())
            if displayed.isMultiple(of: interval) || tick == ticks.first || tick == ticks.last {
                labels[tick] = String(displayed)
            }
        }
        return NativeSlider(value: value, range: range, step: 1, ticks: ticks, labels: labels,
                            onEditingChanged: onEditingChanged)
            .accessibilityLabel(Text("Target temperature"))
            .accessibilityValue(Text("\(Int(unit.convert(value.wrappedValue).rounded())) \(unit.symbol)"))
    }

    static func rpm(_ value: Binding<Double>, range: ClosedRange<Int>, title: Text, isEnabled: Bool = true,
                    onEditingChanged: ((Bool) -> Void)? = nil) -> some View {
        let bounds = Double(range.lowerBound)...Double(range.upperBound)
        let labels = Set(SliderScale.multiples(of: 1000, in: bounds) + [bounds.lowerBound, bounds.upperBound])
        return NativeSlider(value: value, range: bounds, step: 50,
                            ticks: SliderScale.multiples(of: 500, in: bounds),
                            labels: Dictionary(uniqueKeysWithValues: labels.map { ($0, String(Int($0))) }),
                            isEnabled: isEnabled, onEditingChanged: onEditingChanged)
            .padding(.bottom, 6)
            .accessibilityLabel(title)
            .accessibilityValue(Text("\(Int(value.wrappedValue)) RPM"))
    }

    init(
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        ticks: [Double],
        labels: [Double: String],
        isEnabled: Bool = true,
        onEditingChanged: ((Bool) -> Void)? = nil
    ) {
        self._value = value
        self.scale = SliderScale(range: range, step: step, ticks: ticks)
        self.labels = labels
        self.isEnabled = isEnabled
        self.onEditingChanged = onEditingChanged
    }

    func makeNSView(context: Context) -> TrackingSlider {
        let slider = TrackingSlider()
        slider.sliderType = .linear
        slider.controlSize = .regular
        slider.minValue = range.lowerBound
        slider.maxValue = range.upperBound
        slider.doubleValue = value
        slider.allowsTickMarkValuesOnly = false
        slider.isContinuous = true
        slider.target = context.coordinator
        slider.action = #selector(Coordinator.sliderChanged(_:))

        slider.onTrackingEnded = { [weak coordinator = context.coordinator] in
            coordinator?.finishEditing()
        }
        slider.step = scale.step
        slider.ticks = scale.ticks
        slider.labels = labels

        return slider
    }

    func updateNSView(_ nsView: TrackingSlider, context: Context) {
        context.coordinator.parent = self
        nsView.minValue = range.lowerBound
        nsView.maxValue = range.upperBound
        if !context.coordinator.isEditing {
            nsView.doubleValue = value
        }
        nsView.isEnabled = isEnabled
        nsView.illustrated = theme.accent != nil
        nsView.scaleInk = NSColor(theme.caption)
        nsView.trackFillColor = theme.accent.map { NSColor($0) }
        nsView.step = scale.step
        nsView.ticks = scale.ticks
        nsView.labels = labels
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject {
        var parent: NativeSlider
        fileprivate(set) var isEditing = false

        init(_ parent: NativeSlider) {
            self.parent = parent
        }

        func finishEditing() {
            guard isEditing else { return }
            isEditing = false
            parent.onEditingChanged?(false)
        }

        @objc func sliderChanged(_ sender: TrackingSlider) {
            if !isEditing {
                isEditing = true
                parent.onEditingChanged?(true)
            }
            let value = parent.scale.selection(
                at: sender.doubleValue, magnetize: sender.isTrackingMouse
            )
            sender.doubleValue = value
            parent.value = value

            // A delayed write could overwrite a profile selected immediately after the drag.
            if !sender.isTrackingMouse { finishEditing() }
        }
    }
}

final class TrackingSlider: NSSlider {
    private(set) var isTrackingMouse = false
    var onTrackingEnded: (() -> Void)?
    var step: Double = 1

    override func keyDown(with event: NSEvent) {
        let modifiers = event.modifierFlags.intersection([.command, .control, .option, .shift])
        guard modifiers.isEmpty, let key = event.specialKey else { return super.keyDown(with: event) }
        switch key {
        case .rightArrow, .upArrow: _ = adjust(increasing: true)
        case .leftArrow, .downArrow: _ = adjust(increasing: false)
        default: super.keyDown(with: event)
        }
    }

    override func accessibilityPerformIncrement() -> Bool { adjust(increasing: true) }
    override func accessibilityPerformDecrement() -> Bool { adjust(increasing: false) }

    private func adjust(increasing: Bool) -> Bool {
        guard isEnabled else { return false }
        // Hardware limits can lie between steps. Move to the first grid point inside the range.
        let index = increasing ? floor(doubleValue / step) + 1 : ceil(doubleValue / step) - 1
        let next = min(max(index * step, minValue), maxValue)
        guard next != doubleValue else { return false }
        doubleValue = next
        return sendAction(action, to: target)
    }

    var ticks: [Double] = [] {
        didSet {
            if oldValue != ticks { needsDisplay = true }
        }
    }

    var labels: [Double: String] = [:] {
        didSet {
            guard oldValue != labels else { return }
            if oldValue.isEmpty != labels.isEmpty { invalidateIntrinsicContentSize() }
            needsDisplay = true
        }
    }

    var scaleInk = NSColor.secondaryLabelColor {
        didSet { if scaleInk != oldValue { needsDisplay = true } }
    }

    var illustrated = false {
        didSet { if illustrated != oldValue { needsDisplay = true } }
    }

    private var tickOffset: CGFloat { labels.isEmpty ? 4 : (illustrated ? 17 : 15) }

    override var intrinsicContentSize: NSSize {
        let size = super.intrinsicContentSize
        return NSSize(width: size.width, height: max(labels.isEmpty ? 28 : 48, size.height))
    }

    override func mouseDown(with event: NSEvent) {
        isTrackingMouse = true
        defer {
            isTrackingMouse = false
            onTrackingEnded?()
        }
        super.mouseDown(with: event)
    }

    private func trackX(for value: Double) -> CGFloat {
        guard let cell = cell as? NSSliderCell, maxValue > minValue else { return bounds.midX }
        let track = cell.trackRect.insetBy(dx: cell.knobThickness / 2, dy: 0)
        return track.minX + track.width * (value - minValue) / (maxValue - minValue)
    }

    func tickRects() -> [NSRect] {
        guard maxValue > minValue else { return [] }
        let y = isFlipped ? bounds.maxY - tickOffset : bounds.minY + tickOffset - 2
        return ticks.map { NSRect(x: trackX(for: $0) - 0.5, y: y, width: 1, height: 2) }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let ink = illustrated ? scaleInk : NSColor.secondaryLabelColor
        let color = isEnabled ? ink : NSColor.disabledControlTextColor
        color.setFill()
        for rect in tickRects() {
            NSBezierPath(rect: rect).fill()
        }

        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: illustrated ? 10 : 9, weight: illustrated ? .medium : .regular),
            .foregroundColor: color
        ]
        // Give endpoints priority so the hardware range stays visible on short sliders.
        let values = labels.keys.sorted {
            let leftEndpoint = $0 == minValue || $0 == maxValue
            let rightEndpoint = $1 == minValue || $1 == maxValue
            return leftEndpoint == rightEndpoint ? $0 < $1 : leftEndpoint
        }
        var drawn: [NSRect] = []
        for value in values {
            guard let label = labels[value] else { continue }
            let size = label.size(withAttributes: attributes)
            guard size.width <= bounds.width else { continue }
            let x = min(max(trackX(for: value) - size.width / 2, bounds.minX), bounds.maxX - size.width)
            let y = isFlipped ? bounds.maxY - tickOffset + 4 : bounds.minY + tickOffset - 4 - size.height
            let rect = NSRect(origin: NSPoint(x: x, y: y), size: size)
            guard !drawn.contains(where: { $0.insetBy(dx: -3, dy: 0).intersects(rect) }) else { continue }
            label.draw(at: rect.origin, withAttributes: attributes)
            drawn.append(rect)
        }
    }
}

struct SliderScale {
    let range: ClosedRange<Double>
    let step: Double
    let ticks: [Double]

    static func multiples(of interval: Double, in range: ClosedRange<Double>) -> [Double] {
        let first = ceil(range.lowerBound / interval) * interval
        guard first <= range.upperBound else { return [] }
        return Array(stride(from: first, through: range.upperBound, by: interval))
    }

    func selection(at raw: Double, magnetize: Bool) -> Double {
        if raw <= range.lowerBound { return range.lowerBound }
        if raw >= range.upperBound { return range.upperBound }
        if magnetize, let nearest = ticks.min(by: { abs(raw - $0) < abs(raw - $1) }),
           abs(raw - nearest) <= step * 1.25 {
            return nearest
        }
        return min(max((raw / step).rounded() * step, range.lowerBound), range.upperBound)
    }
}
