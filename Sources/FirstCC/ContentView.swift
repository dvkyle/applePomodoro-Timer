import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: TimerViewModel
    let onClose: () -> Void
    let onMinimize: () -> Void

    @State private var hoverReset = false
    @State private var hoverMode = false
    @State private var hoverClose = false
    @State private var hoverMinimize = false

    // 奶油橙色系
    private let bgColor = Color(red: 254/255, green: 248/255, blue: 243/255)
    private let btnColor = Color(red: 1.0, green: 140/255, blue: 66/255)
    private let ringBgColor = Color(red: 1.0, green: 232/255, blue: 179/255)
    private let textPrimary = Color(red: 0.29, green: 0.29, blue: 0.4)

    private var accentColor: Color {
        switch viewModel.session {
        case .work: return btnColor
        case .shortBreak, .longBreak: return btnColor
        }
    }

    private var buttonText: String {
        if viewModel.isRunning { return "暂停" }
        switch viewModel.session {
        case .work: return "开始专注"
        case .shortBreak, .longBreak: return "开始休息"
        }
    }

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                // 顶部标题
                HStack {
                    Spacer()
                    Text(viewModel.sessionTitle)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(textPrimary.opacity(0.9))
                        .padding(.top, 20)
                    Spacer()
                }

                Spacer()

                // 中间大圆环
                ZStack {
                    Circle()
                        .fill(bgColor)
                        .frame(width: 207, height: 207)
                        .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 6)

                    Circle()
                        .stroke(ringBgColor, lineWidth: 8)

                    Circle()
                        .trim(from: 0, to: CGFloat(viewModel.progress))
                        .stroke(
                            accentColor,
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut(duration: 0.5), value: viewModel.progress)

                    VStack(spacing: 5) {
                        Text(viewModel.sessionLabel)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)

                        Text(timeString)
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(textPrimary)
                            .contentTransition(.numericText())

                        Text(viewModel.sessionSubtitle)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 207, height: 207)

                Spacer()

                // 底部按钮区
                HStack(spacing: 18) {
                    SmallIconButton(
                        icon: "arrow.counterclockwise",
                        hover: $hoverReset
                    ) {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                            viewModel.reset()
                        }
                    }

                    Button(action: {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                            viewModel.togglePlayPause()
                        }
                    }) {
                        Text(buttonText)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 144, height: 42)
                            .background(accentColor)
                            .clipShape(RoundedRectangle(cornerRadius: 21))
                            .shadow(color: accentColor.opacity(0.35), radius: 8, x: 0, y: 4)
                    }
                    .buttonStyle(.plain)

                    SmallIconButton(
                        icon: "arrow.right.arrow.left",
                        hover: $hoverMode
                    ) {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                            viewModel.skipSession()
                        }
                    }
                }
                .padding(.bottom, 28)
            }
            .frame(width: 306, height: 420)

            // 右上角关闭/最小化
            VStack {
                HStack(spacing: 8) {
                    Spacer()

                    WindowButton(icon: "minus", hover: $hoverMinimize, action: onMinimize)
                    WindowButton(icon: "xmark", hover: $hoverClose, action: onClose)
                }
                .padding(.top, 12)
                .padding(.trailing, 16)

                Spacer()
            }
        }
    }

    private var timeString: String {
        let m = viewModel.timeRemaining / 60
        let s = viewModel.timeRemaining % 60
        return String(format: "%02d:%02d", m, s)
    }
}

struct WindowButton: View {
    let icon: String
    @Binding var hover: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.secondary.opacity(hover ? 0.9 : 0.55))
                .frame(width: 22, height: 22)
                .background(
                    Circle()
                        .fill(Color.primary.opacity(hover ? 0.1 : 0.04))
                )
                .scaleEffect(hover ? 1.12 : 1.0)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: hover)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            hover = hovering
        }
    }
}

struct SmallIconButton: View {
    let icon: String
    @Binding var hover: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.primary.opacity(0.6))
                .frame(width: 36, height: 36)
                .background(
                    Circle()
                        .fill(Color.primary.opacity(hover ? 0.08 : 0.04))
                )
                .scaleEffect(hover ? 1.1 : 1.0)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: hover)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            hover = hovering
        }
    }
}
