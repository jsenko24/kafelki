import Foundation

struct City { let name: String; let lat: Double; let lon: Double }
let cities: [City] = [
    City(name: "Warszawa", lat: 52.23, lon: 21.01), City(name: "Kraków", lat: 50.06, lon: 19.94),
    City(name: "Łódź", lat: 51.76, lon: 19.46), City(name: "Wrocław", lat: 51.11, lon: 17.04),
    City(name: "Poznań", lat: 52.41, lon: 16.93), City(name: "Gdańsk", lat: 54.35, lon: 18.65),
    City(name: "Szczecin", lat: 53.43, lon: 14.55), City(name: "Lublin", lat: 51.25, lon: 22.57),
    City(name: "Katowice", lat: 50.26, lon: 19.02), City(name: "Białystok", lat: 53.13, lon: 23.16),
    City(name: "Rzeszów", lat: 50.04, lon: 22.00), City(name: "Zakopane", lat: 49.30, lon: 19.95),
]

struct Weather: Codable {
    var city = ""
    var temp = 0.0, feels = 0.0, humidity = 0.0, wind = 0.0, windDirection = 0.0, pressure = 0.0
    var code = 0
    var isDay = true
    var hours: [Hour] = []
    var days: [Day] = []
    struct Hour: Codable { var time: Date; var temp: Double; var code: Int; var rain: Double }
    struct Day: Codable { var time: Date; var min: Double; var max: Double; var code: Int; var rain: Double; var uv: Double; var sunrise: Date; var sunset: Date }
}
struct Air: Codable { var aqi = 0.0, pm10 = 0.0, pm25 = 0.0 }
struct CityNow: Codable { var temp: Double; var feels: Double; var code: Int }
struct Rate: Codable { var value: Double; var previous: Double? }

struct Feed: Codable {
    var weather: Weather?
    var air: Air?
    var rates: [String: Rate] = [:]   // waluty z NBP, "XAU" = gram złota, krypto z Coinbase
    var towns: [String: CityNow]?
    var updated = Date()
}

struct SystemStats: Codable {
    var battery: Int?
    var charging = false
    var diskFree: Int64 = 0, diskTotal: Int64 = 1
    var ramUsed: Int64 = 0, ramTotal: Int64 = 1
    var cpu = 0.0
    var bootDate = Date()
    var ip = "—"
    var received: Double = 0, sent: Double = 0   // bajty na sekundę
    var thermal = 0
    var cores = 0
    var system = ""
    var updated = Date()
}

extension Store {
    static var feed: URL { folder.appendingPathComponent("feed.json") }
    static var stats: URL { folder.appendingPathComponent("system.json") }
    static func read<T: Decodable>(_ type: T.Type, _ url: URL) -> T? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
    static func write<T: Encodable>(_ value: T, _ url: URL) {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? JSONEncoder().encode(value).write(to: url, options: .atomic)
    }
}

/// Jedyne adresy, które widżety mogą otworzyć.
let launchTargets: [String: String] = [
    "youtube": "https://www.youtube.com", "gmail": "https://mail.google.com", "github": "https://github.com",
    "google": "https://www.google.com", "maps": "https://maps.google.com", "translate": "https://translate.google.com",
    "allegro": "https://allegro.pl", "netflix": "https://www.netflix.com", "calendar": "https://calendar.google.com",
    "facebook": "https://www.facebook.com", "instagram": "https://www.instagram.com", "x": "https://x.com", "reddit": "https://www.reddit.com", "wikipedia": "https://pl.wikipedia.org", "duolingo": "https://www.duolingo.com", "scholar": "https://scholar.google.com", "drive": "https://drive.google.com", "docs": "https://docs.google.com", "notion": "https://www.notion.so", "twitch": "https://www.twitch.tv", "soundcloud": "https://soundcloud.com", "ytmusic": "https://music.youtube.com", "olx": "https://www.olx.pl", "ceneo": "https://www.ceneo.pl", "amazon": "https://www.amazon.pl", "desktop": "~/Desktop", "pictures": "~/Pictures", "movies": "~/Movies", 
    "downloads": "~/Downloads", "documents": "~/Documents", "apps": "/Applications",
]
