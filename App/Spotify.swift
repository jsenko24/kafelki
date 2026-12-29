import AppKit
import WidgetKit

/// Czyta i steruje lokalną aplikacją Spotify przez AppleScript. Bez kluczy API.
@MainActor
final class Spotify: ObservableObject {
    @Published var summary = "Spotify: sprawdzam…"
    private var last: NowPlaying?
    private var artworkURL = ""
    private var timer: Timer?

    init() {
        try? FileManager.default.createDirectory(at: Store.folder, withIntermediateDirectories: true)
        let center = DistributedNotificationCenter.default()
        center.addObserver(forName: .init("com.spotify.client.PlaybackStateChanged"), object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        for command in Command.allCases {
            center.addObserver(forName: command.notification, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.run(command) }
            }
        }
        // Zapas na przewijanie i zamknięcie Spotify, o których nie ma powiadomienia.
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        refresh(force: true)
    }

    private var isRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: "com.spotify.client").isEmpty
    }

    func run(_ command: Command) {
        let verb = switch command {
        case .playPause: "playpause"
        case .next: "next track"
        case .previous: "previous track"
        }
        // Klik w widżet przy zamkniętym Spotify: uruchamiamy je.
        _ = script("tell application \"Spotify\" to \(verb)")
        refresh(force: true)
    }

    func refresh(force: Bool = false) {
        var now = NowPlaying(status: .notRunning)
        var art = ""
        if isRunning {
            let source = """
            tell application "Spotify"
                if player state is stopped then return {"stopped", "", "", 0, 0, ""}
                set t to current track
                return {player state as text, name of t, artist of t, duration of t, player position, artwork url of t}
            end tell
            """
            let (result, error) = script(source)
            if let r = result, r.numberOfItems == 6 {
                func text(_ i: Int) -> String { r.atIndex(i)?.stringValue ?? "" }
                func number(_ i: Int) -> Double { r.atIndex(i)?.coerce(toDescriptorType: typeIEEE64BitFloatingPoint)?.doubleValue ?? 0 }
                now = NowPlaying(status: NowPlaying.Status(rawValue: text(1)) ?? .stopped,
                                 title: text(2), artist: text(3),
                                 duration: number(4) / 1000, position: number(5))
                art = text(6)
            } else if error == -1743 {
                now.status = .noPermission
            } else {
                return
            }
        }
        summary = switch now.status {
        case .playing, .paused: "\(now.title) – \(now.artist)"
        case .stopped: "Spotify: nic nie gra"
        case .notRunning: "Spotify jest zamknięte"
        case .noPermission: "Brak zgody: Ustawienia → Prywatność → Automatyzacja"
        }
        let changed = force || isDifferent(now)
        if art != artworkURL { loadArtwork(art) }
        guard changed else { return }
        save(now)
    }

    private func isDifferent(_ now: NowPlaying) -> Bool {
        guard let last else { return true }
        if (last.status, last.title, last.artist) != (now.status, now.title, now.artist) { return true }
        let expected = last.position + (last.status == .playing ? now.updated.timeIntervalSince(last.updated) : 0)
        return abs(expected - now.position) > 3
    }

    private func save(_ now: NowPlaying) {
        last = now
        try? JSONEncoder().encode(now).write(to: Store.state, options: .atomic)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func loadArtwork(_ address: String) {
        artworkURL = address
        try? FileManager.default.removeItem(at: Store.artwork)
        guard let url = URL(string: address), url.scheme == "https" else { return }
        Task {
            guard let (data, _) = try? await URLSession.shared.data(from: url), address == artworkURL else { return }
            try? data.write(to: Store.artwork, options: .atomic)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    private func script(_ source: String) -> (NSAppleEventDescriptor?, Int) {
        var error: NSDictionary?
        let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
        if let error { return (nil, error[NSAppleScript.errorNumber] as? Int ?? -1) }
        return (result, 0)
    }
}
