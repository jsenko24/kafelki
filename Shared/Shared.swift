import Foundation

struct NowPlaying: Codable, Equatable {
    enum Status: String, Codable { case playing, paused, stopped, notRunning, noPermission }
    var status: Status
    var title = ""
    var artist = ""
    var duration: Double = 0   // sekundy
    var position: Double = 0   // sekundy w chwili `updated`
    var updated = Date()
}

enum Store {
    // Sandbox podmienia katalog domowy, więc pytamy system o prawdziwy.
    static var folder: URL {
        // Tylko dla tools/screenshots.sh: przykładowe dane zamiast prawdziwych.
        if let sample = ProcessInfo.processInfo.environment["KAFELKI_SAMPLE"] { return URL(fileURLWithPath: sample, isDirectory: true) }
        let home = String(cString: getpwuid(getuid()).pointee.pw_dir)
        return URL(fileURLWithPath: home).appendingPathComponent("Library/Application Support/Pulpit", isDirectory: true)
    }
    static var state: URL { folder.appendingPathComponent("now.json") }
    static var artwork: URL { folder.appendingPathComponent("artwork.jpg") }

    static func load() -> NowPlaying? {
        guard let data = try? Data(contentsOf: state) else { return nil }
        return try? JSONDecoder().decode(NowPlaying.self, from: data)
    }
}

enum Command: String, CaseIterable {
    case playPause, next, previous
    var notification: Notification.Name { .init("pl.pulpit.command.\(rawValue)") }
}
