import SwiftUI

// The building blocks of the settings window, after Koban's SettingsKit: headed
// sections, cards of hairline-separated rows, a switch that keeps its colour,
// capsule buttons and squircle icons.

struct SettingsSection<Content: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13.5, weight: .bold))
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.leading, 2)
            content
        }
    }
}

/// A rounded card one step apart from the window. Rows are split with
/// `CardDivider`, written out between them: the automatic version needs
/// `Group(subviews:)`, which is macOS 15.
struct SettingsCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct CardDivider: View {
    var body: some View {
        Rectangle()
            .fill(.primary.opacity(0.08))
            .frame(height: 0.5)
            .padding(.leading, 14)
    }
}

struct SettingRow<Control: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder var control: Control

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13))
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .layoutPriority(1)
            Spacer(minLength: 8)
            control
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(minHeight: 44)
    }
}

struct ToggleRow: View {
    let title: String
    var subtitle: String?
    @Binding var isOn: Bool

    var body: some View {
        SettingRow(title: title, subtitle: subtitle) {
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(SteadySwitch())
        }
    }
}

/// A switch that keeps its colour in a window that is not key. The system one
/// greys out there, so every switch blinked each time the window lost focus.
struct SteadySwitch: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Track(configuration: configuration)
    }

    private struct Track: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            Button {
                configuration.isOn.toggle()
            } label: {
                EmptyView()
            }
            .buttonStyle(SwitchButtonStyle(isOn: configuration.isOn))
            .opacity(isEnabled ? 1 : 0.45)
            // VoiceOver and Full Keyboard Access get the system switch this
            // stands in for.
            .accessibilityRepresentation {
                Toggle(isOn: configuration.$isOn) { configuration.label }
            }
        }
    }

    private struct SwitchButtonStyle: ButtonStyle {
        let isOn: Bool

        func makeBody(configuration: Configuration) -> some View {
            let pressed = configuration.isPressed
            let thumbWidth: CGFloat = pressed ? 27 : 24
            let thumbOffset: CGFloat = isOn ? (34 - thumbWidth) : 0

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.primary.opacity(0.16))
                Capsule()
                    .fill(Palette.accent)
                    .opacity(isOn ? 1 : 0)
                Capsule()
                    .fill(.white)
                    .frame(width: thumbWidth, height: 16)
                    .shadow(color: .black.opacity(0.18), radius: 1.5, y: 0.5)
                    .offset(x: thumbOffset)
                    .padding(2)
            }
            .frame(width: 38, height: 20)
            .contentShape(Capsule())
            .animation(Motion.spring, value: isOn)
            .animation(Motion.hover, value: pressed)
        }
    }
}

/// A capsule action button.
struct PillButton: View {
    let title: String
    var systemImage: String?
    var prominent = false
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let systemImage {
                    Image(systemName: systemImage).font(.system(size: 11, weight: .semibold))
                }
                Text(title)
            }
            .font(.system(size: 12.5, weight: .medium))
            .padding(.horizontal, 14)
            .frame(height: 28)
            .foregroundStyle(prominent ? AnyShapeStyle(Palette.onAccent) : AnyShapeStyle(.primary))
            .background(
                prominent ? AnyShapeStyle(Palette.accent) : AnyShapeStyle(.primary.opacity(colorScheme == .dark ? 0.1 : 0.07)),
                in: Capsule()
            )
            .contentShape(Capsule())
            .opacity(isEnabled ? 1 : 0.45)
        }
        .buttonStyle(PressScale())
    }
}

struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(Motion.hover, value: configuration.isPressed)
    }
}

/// A 20 pt squircle with a gradient and a white symbol, lit from the top.
struct SquircleIcon: View {
    let symbol: String
    let colors: [Color]
    var size: CGFloat = 20

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
            .fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
            .overlay {
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom),
                        lineWidth: 0.5
                    )
            }
            .overlay {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.55, weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.2), radius: 0.5, y: 0.5)
            }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// A small informational footnote under a card.
struct Footnote: View {
    let text: String
    var systemImage = "info.circle"

    var body: some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: systemImage)
        }
        .font(.system(size: 11.5))
        .foregroundStyle(.secondary)
        .padding(.leading, 2)
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct StatusDot: View {
    let color: Color

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 6, height: 6)
            .overlay { Circle().stroke(color.opacity(0.25), lineWidth: 3) }
            .accessibilityHidden(true)
    }
}

/// A shortcut drawn as keycaps: `⌘` `O`.
struct Keycaps: View {
    let caps: [String]
    var size: CGFloat = 12.5

    var body: some View {
        HStack(spacing: 3) {
            ForEach(Array(caps.enumerated()), id: \.offset) { _, cap in
                Text(cap)
                    .font(.system(size: size, weight: .semibold, design: .rounded))
                    .frame(minWidth: size + 8)
                    .padding(.horizontal, cap.count > 1 ? 5 : 0)
                    .frame(height: size + 9)
                    .background(.primary.opacity(0.09), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    .overlay(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(.primary.opacity(0.12), lineWidth: 0.5)
                    }
            }
        }
        .fixedSize()
    }
}

/// `−  50 ms  +` on one capsule. The value is a label rather than a field:
/// these numbers move in tens, and a field would invite `47`.
struct NumberStepper: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    var step = 1
    var unit: String?

    var body: some View {
        HStack(spacing: 0) {
            button("minus", enabled: value > range.lowerBound) { value = max(range.lowerBound, value - step) }
            Text(unit.map { "\(value) \($0)" } ?? "\(value)")
                .font(.system(size: 13, weight: .medium).monospacedDigit())
                .frame(minWidth: unit == nil ? 28 : 58)
                .contentTransition(.numericText(value: Double(value)))
                .animation(Motion.hover, value: value)
            button("plus", enabled: value < range.upperBound) { value = min(range.upperBound, value + step) }
        }
        .padding(2)
        .background(.primary.opacity(0.07), in: Capsule())
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityValue(unit.map { "\(value) \($0)" } ?? "\(value)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(range.upperBound, value + step)
            case .decrement: value = max(range.lowerBound, value - step)
            @unknown default: break
            }
        }
    }

    private func button(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .bold))
                .frame(width: 24, height: 24)
                .contentShape(Circle())
        }
        .buttonStyle(PressScale())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
    }
}
