import Foundation
import Combine

enum TimerSession {
    case work
    case shortBreak
    case longBreak
}

enum TimerStatus {
    case idle
    case running
    case paused
}

class TimerViewModel: ObservableObject {
    @Published var timeRemaining: Int = 25 * 60
    @Published var totalTime: Int = 25 * 60
    @Published var status: TimerStatus = .idle
    @Published var session: TimerSession = .work
    @Published var completedPomodoros: Int = 0

    let workDuration: Int = 25 * 60
    let shortBreakDuration: Int = 5 * 60
    let longBreakDuration: Int = 15 * 60

    var onTick: (() -> Void)?
    var onComplete: (() -> Void)?

    private var timer: Timer?

    var isRunning: Bool { status == .running }

    var statusText: String {
        let prefix = session == .work ? "🍅" : "☕"
        return String(format: "%@ %02d:%02d", prefix, timeRemaining / 60, timeRemaining % 60)
    }

    var progress: Double {
        guard totalTime > 0 else { return 0 }
        return 1.0 - Double(timeRemaining) / Double(totalTime)
    }

    var sessionTitle: String {
        switch session {
        case .work: return "专注时间"
        case .shortBreak: return "短休时间"
        case .longBreak: return "长休时间"
        }
    }

    var sessionLabel: String {
        switch session {
        case .work: return "专注模式"
        case .shortBreak: return "短休模式"
        case .longBreak: return "长休模式"
        }
    }

    var sessionSubtitle: String {
        switch session {
        case .work: return "专注于当下"
        case .shortBreak: return "放松一下"
        case .longBreak: return "充分休息"
        }
    }

    func start() {
        guard status != .running else { return }
        status = .running
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    func pause() {
        guard status == .running else { return }
        status = .paused
        timer?.invalidate()
        timer = nil
    }

    func reset() {
        stopTimer()
        status = .idle
        timeRemaining = durationFor(session: session)
        totalTime = timeRemaining
    }

    func togglePlayPause() {
        if isRunning {
            pause()
        } else {
            start()
        }
    }

    func skipSession() {
        stopTimer()
        status = .idle
        moveToNextSession()
        start()
    }

    private func tick() {
        if timeRemaining > 0 {
            timeRemaining -= 1
            onTick?()
        } else {
            completeSession()
        }
    }

    private func completeSession() {
        stopTimer()
        status = .idle
        onComplete?()
        moveToNextSession()
    }

    private func moveToNextSession() {
        if session == .work {
            completedPomodoros += 1
            session = (completedPomodoros % 4 == 0) ? .longBreak : .shortBreak
        } else {
            session = .work
        }
        timeRemaining = durationFor(session: session)
        totalTime = timeRemaining
    }

    private func durationFor(session: TimerSession) -> Int {
        switch session {
        case .work: return workDuration
        case .shortBreak: return shortBreakDuration
        case .longBreak: return longBreakDuration
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    deinit {
        stopTimer()
    }
}
