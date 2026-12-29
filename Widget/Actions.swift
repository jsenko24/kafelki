import AppIntents
import Foundation

/// Pamięć liczników, minutników i losowań. Leży w kontenerze samego widżetu.
enum Memory {
    static var defaults: UserDefaults { .standard }
    static func day(_ date: Date = .now) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(c.year!)-\(c.month!)-\(c.day!)"
    }
    static func count(_ key: String, daily: Bool) -> Int { defaults.integer(forKey: daily ? "\(key).\(day())" : key) }
}

struct ActionIntent: AppIntent {
    static let title: LocalizedStringResource = "Akcja widżetu"
    static let isDiscoverable = false

    // Format: "add:klucz:1", "daily:klucz:-1", "reset:klucz", "start:klucz:sekundy", "stop:klucz", "roll:klucz", "mood:klucz:2"
    @Parameter(title: "Akcja") var action: String
    init() {}
    init(action: String) { self.action = action }

    func perform() async throws -> some IntentResult {
        let p = action.split(separator: ":").map(String.init)
        guard p.count >= 2 else { return .result() }
        let d = Memory.defaults, key = p[1], amount = p.count > 2 ? Int(p[2]) ?? 0 : 0
        switch p[0] {
        case "add": d.set(max(0, d.integer(forKey: key) + amount), forKey: key)
        case "daily":
            let k = "\(key).\(Memory.day())"
            d.set(max(0, d.integer(forKey: k) + amount), forKey: k)
        case "reset": d.set(0, forKey: key)
        case "start": d.set(Date.now.timeIntervalSince1970, forKey: key)
        case "stop": d.removeObject(forKey: key)
        case "roll": d.set(Int.random(in: 1...1_000_000), forKey: key)
        case "mood": d.set(amount, forKey: "\(key).\(Memory.day())")
        default: break
        }
        return .result()
    }
}
