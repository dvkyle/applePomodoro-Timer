import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: TimerViewModel

    @State private var hoverReset = false
    @State private var hoverPlay = false
    @State private var hoverMode = false

    private var accentColor: Color {
        switch viewModel.session {
        case .work: return .red
        case .shortBreak: return .green
        case .longBreak: return .blue
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Text(viewModel.sessionTitle)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary.opacity(0.85))
                    .padding(.top, 24)
                Spacer()
            }

            Spacer()

            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.07), lineWidth: 14)

                Circle()
                    .trim(from: 0, to: CGFloat(viewModel.progress))
                    .stroke(
                        accentColor.gradient,
                        style: StrokeStyle(lineWidth: 14, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.5), value: viewModel.progress)
                    .shadow(color: accentColor.opacity(0.35), radius: 12, x: 0, y: 0)

                VStack(spacing: 6) {
                    Text(timeString)
                        .font(.system(size: 56, weight: .thin, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText())

                    Text(viewModel.sessionSubtitle)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 220, height: 220)

            Spacer()

            HStack(spacing: 36) {
                ControlButton(
                    icon: "arrow.counterclockwise",
                    hover: $hoverReset
                ) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        viewModel.reset()
                    }
                }

                ControlButton(
                    icon: viewModel.isRunning ? "pause.fill" : "play.fill",
                    hover: $hoverPlay,
                    isPrimary: true,
                    accent: accentColor
                ) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        viewModel.togglePlayPause()
                    }
                }

                ControlButton(
                    icon: "arrow.right.arrow.left",
                    hover: $hoverMode
                ) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        viewModel.skipSession()
                    }
                }
            }
            .padding(.bottom, 32)
        }
        .frame(width: 340, height: 420)
    }

    private var timeString: String {
        let m = viewModel.timeRemaining / 60
        let s = viewModel.timeRemaining % 60
        return String(format: "%02d:%02d", m, s)
    }
}

struct ControlButton: View {
    let icon: String
    @Binding var hover: Bool
    var isPrimary: Bool = false
    var accent: Color = .blue
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: isPrimary ? 22 : 16, weight: .semibold))
                .foregroundStyle(isPrimary ? .white : .primary.opacity(0.8))
                .frame(width: isPrimary ? 60 : 42, height: isPrimary ? 60 : 42)
                .background(
                    Circle()
                        .fill(isPrimary ? accent.gradient : Color.primary.opacity(0.06).gradient)
                )
                .overlay(
                    Circle()
                        .stroke(isPrimary ? accent.opacity(0.3) : Color.primary.opacity(0.05), lineWidth: 1)
                )
                .scaleEffect(hover ? 1.12 : 1.0)
                .animation(.spring(response: 0.35, dampingFraction: 0.5), value: hover)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            hover = hovering
        }
    }
}
