import SwiftUI

/// Section title with optional trailing action.
struct SectionHeader<Trailing: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder var trailing: () -> Trailing

    init(_ title: String, subtitle: String? = nil, @ViewBuilder trailing: @escaping () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            trailing()
        }
    }
}

extension SectionHeader where Trailing == EmptyView {
    init(_ title: String, subtitle: String? = nil) {
        self.init(title, subtitle: subtitle) { EmptyView() }
    }
}

/// A soft, circular icon.
struct IconBadge: View {
    let symbol: String
    var tint: Color = Theme.accent
    var size: CGFloat = 36

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.15), in: Circle())
            .accessibilityHidden(true)
    }
}

/// Animated ring used for streak and routine progress.
struct ProgressRing: View {
    var progress: Double
    var lineWidth: CGFloat = 12
    var tint: AnyShapeStyle = AnyShapeStyle(Theme.accentGradient)

    var body: some View {
        ZStack {
            Circle()
                .stroke(Theme.surfaceRaised, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(progress, 1)))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.smooth(duration: 0.8), value: progress)
        }
        .accessibilityHidden(true)
    }
}

/// A compact metric tile.
struct StatTile: View {
    let value: String
    let label: String
    var symbol: String?
    var tint: Color = Theme.accent

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)
            }
            Text(value)
                .font(.title2.weight(.semibold))
                .fontDesign(.rounded)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.surfaceRaised.opacity(0.6), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Selectable capsule chip used for triggers, locations, and actions.
struct SelectableChip: View {
    let title: String
    var symbol: String?
    let isSelected: Bool
    var tint: Color = Theme.accent
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.subheadline)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .foregroundStyle(isSelected ? Theme.onAccent : Color.primary)
            .background {
                Capsule().fill(isSelected ? tint : Theme.surfaceRaised)
            }
            .overlay {
                Capsule().strokeBorder(isSelected ? Color.clear : Theme.stroke, lineWidth: 1)
            }
        }
        .buttonStyle(PressableStyle())
        .sensoryFeedback(.selection, trigger: isSelected)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

/// Wraps its children onto multiple lines, like tags.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var widest: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
            if x > 0, x + size.width > maxWidth {
                y += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
            if x > bounds.minX, x + size.width > bounds.maxX {
                y += rowHeight + spacing
                x = bounds.minX
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: ProposedViewSize(width: min(size.width, bounds.width), height: size.height))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// 0–10 intensity selector. Tap or drag across the bars; VoiceOver users can swipe up/down.
struct IntensityPicker: View {
    @Binding var value: Int
    var showsDescription = true

    var body: some View {
        VStack(spacing: 18) {
            if showsDescription {
                VStack(spacing: 4) {
                    Text("\(value)")
                        .font(.system(size: 64, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.intensityColor(value))
                        .contentTransition(.numericText(value: Double(value)))
                    Text(Theme.intensityLabel(value))
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .animation(.snappy, value: value)
            }

            GeometryReader { proxy in
                let spacing: CGFloat = 5
                let barWidth = (proxy.size.width - spacing * 10) / 11
                HStack(alignment: .bottom, spacing: spacing) {
                    ForEach(0...10, id: \.self) { level in
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(level <= value ? Theme.intensityColor(level) : Theme.surfaceRaised)
                            .frame(width: barWidth, height: 18 + CGFloat(level) * 4.2)
                    }
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { gesture in
                            let step = barWidth + spacing
                            let index = Int((gesture.location.x / step).rounded(.down))
                            let clamped = min(10, max(0, index))
                            if clamped != value { value = clamped }
                        }
                )
            }
            .frame(height: 64)
            .animation(.snappy(duration: 0.2), value: value)

            HStack {
                Text("0 · none")
                Spacer()
                Text("10 · overwhelming")
            }
            .font(.caption)
            .foregroundStyle(.tertiary)
            .accessibilityHidden(true)
        }
        .sensoryFeedback(.selection, trigger: value)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Intensity")
        .accessibilityValue("\(value) out of 10, \(Theme.intensityLabel(value))")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(10, value + 1)
            case .decrement: value = max(0, value - 1)
            @unknown default: break
            }
        }
    }
}

/// A compact 0–10 picker for forms (stress, ratings).
struct ScaleRow: View {
    let title: String
    @Binding var value: Int?
    var lowLabel = "Low"
    var highLabel = "High"

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                Spacer()
                if let value {
                    Text("\(value)/10")
                        .foregroundStyle(Theme.intensityColor(value))
                        .fontDesign(.rounded)
                        .monospacedDigit()
                    Button("Clear") { self.value = nil }
                        .font(.caption)
                        .buttonStyle(.borderless)
                } else {
                    Text("Not logged").foregroundStyle(.secondary)
                }
            }
            Slider(
                value: Binding(
                    get: { Double(value ?? 5) },
                    set: { value = Int($0.rounded()) }
                ),
                in: 0...10,
                step: 1
            ) {
                Text(title)
            } minimumValueLabel: {
                Text(lowLabel).font(.caption2).foregroundStyle(.secondary)
            } maximumValueLabel: {
                Text(highLabel).font(.caption2).foregroundStyle(.secondary)
            }
            .tint(Theme.intensityColor(value ?? 5))
            .opacity(value == nil ? 0.5 : 1)
        }
        .padding(.vertical, 4)
    }
}

/// Lets the person tap a number to reveal it when discreet mode is on.
struct DiscreetValue: ViewModifier {
    let isDiscreet: Bool
    @State private var revealed = false

    func body(content: Content) -> some View {
        content
            .blur(radius: isDiscreet && !revealed ? 9 : 0)
            .overlay {
                if isDiscreet && !revealed {
                    Image(systemName: "eye")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                guard isDiscreet else { return }
                withAnimation(.easeInOut(duration: 0.25)) { revealed.toggle() }
            }
            .accessibilityHint(isDiscreet && !revealed ? "Hidden. Double-tap to reveal." : "")
    }
}

extension View {
    func discreet(_ isDiscreet: Bool) -> some View {
        modifier(DiscreetValue(isDiscreet: isDiscreet))
    }
}

/// Wraps an error message for `.errorAlert`.
struct AppError: Identifiable {
    let id = UUID()
    let message: String

    init(_ message: String) {
        self.message = message
    }

    init(_ error: Error, action: String) {
        self.message = "\(action) failed: \(error.localizedDescription)"
    }
}

extension View {
    func errorAlert(_ error: Binding<AppError?>) -> some View {
        alert(
            "Something went wrong",
            isPresented: Binding(
                get: { error.wrappedValue != nil },
                set: { if !$0 { error.wrappedValue = nil } }
            ),
            presenting: error.wrappedValue
        ) { _ in
            Button("OK", role: .cancel) {}
        } message: { error in
            Text(error.message)
        }
    }
}
