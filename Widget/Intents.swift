import AppIntents
import Foundation

// Widżet działa w sandboxie, więc tylko prosi aplikację Kafelki o wykonanie polecenia.
private func send(_ command: Command) async {
    DistributedNotificationCenter.default().postNotificationName(command.notification, object: nil, userInfo: nil, deliverImmediately: true)
    try? await Task.sleep(for: .milliseconds(700))
}

struct PlayPauseIntent: AppIntent {
    static let title: LocalizedStringResource = "Odtwórz lub wstrzymaj"
    func perform() async throws -> some IntentResult { await send(.playPause); return .result() }
}
struct NextIntent: AppIntent {
    static let title: LocalizedStringResource = "Następny utwór"
    func perform() async throws -> some IntentResult { await send(.next); return .result() }
}
struct PreviousIntent: AppIntent {
    static let title: LocalizedStringResource = "Poprzedni utwór"
    func perform() async throws -> some IntentResult { await send(.previous); return .result() }
}
