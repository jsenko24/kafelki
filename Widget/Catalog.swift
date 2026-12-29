import SwiftUI
import WidgetKit

struct Spec {
    enum Refresh { case minute, hour, data }
    let id: String
    let name: String
    let about: String
    let theme: Theme
    var refresh: Refresh = .hour
    var families: [WidgetFamily] = [.systemSmall, .systemMedium]
    let card: (Date) -> Card
}

// MARK: - Pomocnicze

private let pl = Locale(identifier: "pl_PL")
private let warsaw = TimeZone(identifier: "Europe/Warsaw")!
private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.locale = pl; c.firstWeekday = 2; c.minimumDaysInFirstWeek = 4; return c }

private func fmt(_ date: Date, _ pattern: String, _ zone: TimeZone = .current) -> String {
    let f = DateFormatter(); f.locale = pl; f.timeZone = zone; f.dateFormat = pattern; return f.string(from: date)
}
private func num(_ value: Double, _ digits: Int = 0) -> String {
    value.formatted(.number.precision(.fractionLength(digits)).locale(pl))
}
private func days(_ n: Int) -> String { n == 1 ? "1 dzień" : "\(n) dni" }
private func date(_ y: Int, _ m: Int, _ d: Int) -> Date { cal.date(from: DateComponents(year: y, month: m, day: d))! }
private func daysUntil(_ from: Date, _ to: Date) -> Int { cal.dateComponents([.day], from: cal.startOfDay(for: from), to: cal.startOfDay(for: to)).day! }

private func easter(_ year: Int) -> Date {
    let a = year % 19, b = year / 100, c = year % 100, d = b / 4, e = b % 4
    let f = (b + 8) / 25, g = (b - f + 1) / 3, h = (19 * a + b - d - g + 15) % 30
    let i = c / 4, k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7, m = (a + 11 * h + 22 * l) / 451
    return date(year, (h + l - 7 * m + 114) / 31, (h + l - 7 * m + 114) % 31 + 1)
}
private func plus(_ date: Date, _ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: date)! }

private func holidays(_ y: Int) -> [(Date, String)] {
    let e = easter(y)
    return [(date(y,1,1), "Nowy Rok"), (date(y,1,6), "Trzech Króli"), (e, "Wielkanoc"), (plus(e,1), "Lany Poniedziałek"),
            (date(y,5,1), "Święto Pracy"), (date(y,5,3), "Konstytucja 3 Maja"), (plus(e,49), "Zielone Świątki"), (plus(e,60), "Boże Ciało"),
            (date(y,8,15), "Wniebowzięcie"), (date(y,11,1), "Wszystkich Świętych"), (date(y,11,11), "Niepodległość"),
            (date(y,12,24), "Wigilia"), (date(y,12,25), "Boże Narodzenie"), (date(y,12,26), "Drugi dzień świąt")].sorted { $0.0 < $1.0 }
}

// MARK: - Zegary

private func clock(_ id: String, _ city: String, _ zoneName: String) -> Spec {
    let zone = TimeZone(identifier: zoneName)!
    return Spec(id: id, name: "Zegar: \(city)", about: "Aktualna godzina, \(city).", theme: .clock, refresh: .minute) { now in
        let hours = Double(zone.secondsFromGMT(for: now) - TimeZone.current.secondsFromGMT(for: now)) / 3600
        return Card(title: city, symbol: "globe", value: fmt(now, "HH:mm", zone),
                    note: "\(fmt(now, "EEEE", zone)), \(hours >= 0 ? "+" : "")\(num(hours, hours == hours.rounded() ? 0 : 1)) h")
    }
}

private func timeInWords(_ now: Date) -> String {
    let h = cal.component(.hour, from: now), m = cal.component(.minute, from: now)
    let hours = ["dwunasta","pierwsza","druga","trzecia","czwarta","piąta","szósta","siódma","ósma","dziewiąta","dziesiąta","jedenasta"]
    let past = ["dwunastej","pierwszej","drugiej","trzeciej","czwartej","piątej","szóstej","siódmej","ósmej","dziewiątej","dziesiątej","jedenastej"]
    let step = Int((Double(m) / 5).rounded()) * 5
    let next = (h + 1) % 12, this = h % 12
    let minutes = [5: "pięć", 10: "dziesięć", 15: "kwadrans", 20: "dwadzieścia", 25: "dwadzieścia pięć"]
    switch step {
    case 0: return hours[this]
    case 60: return hours[next]
    case 30: return "wpół do \(past[next])"
    case ..<30: return "\(minutes[step]!) po \(past[this])"
    default: return "za \(minutes[60 - step]!) \(hours[next])"
    }
}

private func roman(_ n: Int) -> String {
    if n == 0 { return "N" }
    var n = n, out = ""
    for (v, s) in [(50,"L"),(40,"XL"),(10,"X"),(9,"IX"),(5,"V"),(4,"IV"),(1,"I")] { while n >= v { out += s; n -= v } }
    return out
}

private let clocks: [Spec] = [
    Spec(id: "clock.digital", name: "Zegar: Cyfrowy", about: "Duża godzina i data.", theme: .clock, refresh: .minute) {
        Card(title: "Teraz", symbol: "clock", value: fmt($0, "HH:mm"), note: fmt($0, "EEEE, d MMMM")) },
    Spec(id: "clock.analog", name: "Zegar: Analogowy", about: "Klasyczna tarcza.", theme: .clock, refresh: .minute, families: [.systemSmall, .systemLarge]) {
        Card(title: "Zegar", symbol: "clock", art: .analog($0, .current)) },
    Spec(id: "clock.binary", name: "Zegar: Binarny", about: "Godzina z kropek.", theme: .clock, refresh: .minute) {
        Card(title: "Binarny", symbol: "circle.grid.3x3.fill", art: .binary($0)) },
    Spec(id: "clock.words", name: "Zegar: Słowny", about: "Godzina po polsku, słowami.", theme: .clock, refresh: .minute) {
        Card(title: "Jest około", symbol: "text.quote", value: timeInWords($0)) },
    Spec(id: "clock.roman", name: "Zegar: Rzymski", about: "Godzina cyframi rzymskimi.", theme: .clock, refresh: .minute) {
        Card(title: "Hora", symbol: "building.columns", value: "\(roman(cal.component(.hour, from: $0))) : \(roman(cal.component(.minute, from: $0)))") },
    clock("clock.london", "Londyn", "Europe/London"), clock("clock.newyork", "Nowy Jork", "America/New_York"),
    clock("clock.la", "Los Angeles", "America/Los_Angeles"), clock("clock.tokyo", "Tokio", "Asia/Tokyo"),
    clock("clock.dubai", "Dubaj", "Asia/Dubai"), clock("clock.sydney", "Sydney", "Australia/Sydney"),
    Spec(id: "clock.world", name: "Zegar: Świat", about: "Kilka miast naraz.", theme: .clock, refresh: .minute, families: [.systemSmall, .systemMedium]) { now in
        let zones = [("Warszawa","Europe/Warsaw"),("Londyn","Europe/London"),("Nowy Jork","America/New_York"),("Tokio","Asia/Tokyo"),("Sydney","Australia/Sydney")]
        return Card(title: "Świat", symbol: "globe.europe.africa", rows: zones.map { ($0.0, fmt(now, "HH:mm", TimeZone(identifier: $0.1)!)) }) },
]

// MARK: - Data

private func moon(_ now: Date) -> (name: String, lit: Double, symbol: String) {
    let synodic = 29.530588853
    var age = (now.timeIntervalSince1970 - 947182440) / 86400
    age = age.truncatingRemainder(dividingBy: synodic); if age < 0 { age += synodic }
    let i = Int((age / synodic * 8).rounded()) % 8
    let names = ["Nów","Przybywający sierp","Pierwsza kwadra","Przybywający garb","Pełnia","Ubywający garb","Ostatnia kwadra","Ubywający sierp"]
    let symbols = ["moonphase.new.moon","moonphase.waxing.crescent","moonphase.first.quarter","moonphase.waxing.gibbous","moonphase.full.moon","moonphase.waning.gibbous","moonphase.last.quarter","moonphase.waning.crescent"]
    return (names[i], (1 - cos(2 * .pi * age / synodic)) / 2, symbols[i])
}

private let dates: [Spec] = [
    Spec(id: "date.today", name: "Data: Dzisiaj", about: "Dzień i miesiąc.", theme: .date) {
        Card(title: fmt($0, "EEEE"), symbol: "calendar", value: fmt($0, "d"), note: fmt($0, "LLLL yyyy")) },
    Spec(id: "date.month", name: "Data: Kalendarz", about: "Cały miesiąc.", theme: .date, families: [.systemSmall, .systemMedium]) {
        Card(title: fmt($0, "LLLL yyyy"), symbol: "calendar", art: .month($0)) },
    Spec(id: "date.weekday", name: "Data: Dzień tygodnia", about: "Jaki dziś dzień.", theme: .date) {
        Card(title: "Dziś jest", symbol: "sun.horizon", value: fmt($0, "EEEE"), note: fmt($0, "d MMMM")) },
    Spec(id: "date.week", name: "Data: Numer tygodnia", about: "Który tydzień roku.", theme: .date) {
        Card(title: "Tydzień", symbol: "number", value: "\(cal.component(.weekOfYear, from: $0))", note: "tydzień roku") },
    Spec(id: "date.dayofyear", name: "Data: Dzień roku", about: "Który dzień roku.", theme: .date) {
        let day = cal.ordinality(of: .day, in: .year, for: $0)!, all = cal.range(of: .day, in: .year, for: $0)!.count
        return Card(title: "Dzień roku", symbol: "number.square", value: "\(day)", note: "zostało \(days(all - day))", progress: Double(day) / Double(all)) },
    Spec(id: "date.season", name: "Data: Pora roku", about: "Kalendarzowa pora roku.", theme: .date) { now in
        let y = cal.component(.year, from: now)
        let marks = [(date(y-1,12,22),"Zima"),(date(y,3,21),"Wiosna"),(date(y,6,22),"Lato"),(date(y,9,23),"Jesień"),(date(y,12,22),"Zima"),(date(y+1,3,21),"Wiosna")]
        let i = marks.lastIndex { $0.0 <= now }!
        return Card(title: "Pora roku", symbol: "leaf", value: marks[i].1, note: "\(marks[i+1].1) za \(days(daysUntil(now, marks[i+1].0)))") },
    Spec(id: "date.zodiac", name: "Data: Znak zodiaku", about: "Aktualny znak zodiaku.", theme: .date) {
        let md = cal.component(.month, from: $0) * 100 + cal.component(.day, from: $0)
        let signs = [(120,"Wodnik"),(219,"Ryby"),(321,"Baran"),(420,"Byk"),(521,"Bliźnięta"),(621,"Rak"),(723,"Lew"),(823,"Panna"),(923,"Waga"),(1023,"Skorpion"),(1122,"Strzelec"),(1222,"Koziorożec")]
        return Card(title: "Zodiak", symbol: "sparkles", value: signs.last { $0.0 <= md }?.1 ?? "Koziorożec", note: fmt($0, "d MMMM")) },
    Spec(id: "date.moon", name: "Data: Faza Księżyca", about: "Faza i oświetlenie (w przybliżeniu).", theme: .date) {
        let m = moon($0)
        return Card(title: "Księżyc", symbol: m.symbol, value: "\(num(m.lit * 100))%", note: m.name, progress: m.lit) },
]

// MARK: - Postęp

private func progress(_ id: String, _ name: String, _ unit: Calendar.Component) -> Spec {
    Spec(id: id, name: "Postęp: \(name)", about: "Ile już minęło.", theme: .progress, refresh: .hour) { now in
        let span: DateInterval
        if unit == .quarter {
            let y = cal.component(.year, from: now), q = (cal.component(.month, from: now) - 1) / 3
            let start = date(y, q * 3 + 1, 1)
            span = DateInterval(start: start, end: cal.date(byAdding: .month, value: 3, to: start)!)
        } else { span = cal.dateInterval(of: unit, for: now)! }
        let p = now.timeIntervalSince(span.start) / span.duration
        let left = daysUntil(now, span.end)
        return Card(title: name, symbol: "chart.bar.fill", value: "\(num(floor(p * 100)))%",
                    note: unit == .day ? "zostało \(num(span.end.timeIntervalSince(now) / 3600)) h" : "zostało \(days(left))", progress: p)
    }
}
private func workProgress(_ now: Date, week: Bool) -> Double {
    let weekday = (cal.component(.weekday, from: now) + 5) % 7
    let hour = Double(cal.component(.hour, from: now)) + Double(cal.component(.minute, from: now)) / 60
    let today = min(1, max(0, (hour - 9) / 8))
    if !week { return weekday < 5 ? today : 0 }
    return weekday < 5 ? (Double(weekday) + today) / 5 : 1
}

private let progresses: [Spec] = [
    progress("progress.day", "Dzień", .day), progress("progress.week", "Tydzień", .weekOfYear),
    progress("progress.month", "Miesiąc", .month), progress("progress.quarter", "Kwartał", .quarter),
    progress("progress.year", "Rok", .year),
    Spec(id: "progress.workday", name: "Postęp: Dzień pracy", about: "Od 9:00 do 17:00.", theme: .progress, refresh: .minute) {
        let p = workProgress($0, week: false)
        return Card(title: "Praca 9–17", symbol: "briefcase", value: "\(num(p * 100))%", note: p >= 1 ? "fajrant!" : p > 0 ? "jeszcze trochę" : "poza godzinami", progress: p) },
    Spec(id: "progress.workweek", name: "Postęp: Tydzień pracy", about: "Od poniedziałku do piątku.", theme: .progress) {
        let p = workProgress($0, week: true)
        return Card(title: "Tydzień pracy", symbol: "briefcase.fill", value: "\(num(p * 100))%", note: p >= 1 ? "weekend!" : "do piątku 17:00", progress: p) },
]

// MARK: - Odliczania

private func countdown(_ id: String, _ name: String, _ symbol: String, _ next: @escaping (Int) -> Date) -> Spec {
    Spec(id: id, name: "Odliczanie: \(name)", about: "Ile dni zostało.", theme: .countdown) { now in
        let y = cal.component(.year, from: now)
        let target = [next(y), next(y + 1)].first { daysUntil(now, $0) >= 0 }!
        let left = daysUntil(now, target)
        return Card(title: name, symbol: symbol, value: left == 0 ? "Dziś!" : days(left), note: fmt(target, "EEEE, d MMMM yyyy"))
    }
}

private let countdowns: [Spec] = [
    Spec(id: "count.weekend", name: "Odliczanie: Weekend", about: "Do weekendu.", theme: .countdown) {
        let weekday = (cal.component(.weekday, from: $0) + 5) % 7
        return Card(title: "Weekend", symbol: "party.popper", value: weekday >= 5 ? "Jest!" : days(5 - weekday), note: weekday >= 5 ? "odpoczywaj" : "do soboty") },
    countdown("count.newyear", "Nowy Rok", "fireworks") { date($0, 1, 1) },
    countdown("count.christmas", "Wigilia", "gift") { date($0, 12, 24) },
    countdown("count.easter", "Wielkanoc", "hare") { easter($0) },
    countdown("count.fatthursday", "Tłusty czwartek", "birthday.cake") { plus(easter($0), -52) },
    countdown("count.valentine", "Walentynki", "heart.fill") { date($0, 2, 14) },
    countdown("count.halloween", "Halloween", "theatermasks") { date($0, 10, 31) },
    countdown("count.kids", "Dzień Dziecka", "balloon") { date($0, 6, 1) },
    countdown("count.summer", "Lato", "sun.max") { date($0, 6, 22) },
    countdown("count.holidays", "Lipiec i wakacje", "beach.umbrella") { date($0, 7, 1) },
    Spec(id: "count.payday", name: "Odliczanie: Wypłata", about: "Do 10. dnia miesiąca.", theme: .countdown) { now in
        let c = cal.dateComponents([.year, .month, .day], from: now)
        let target = date(c.year!, c.month! + (c.day! > 10 ? 1 : 0), 10), left = daysUntil(now, target)
        return Card(title: "Wypłata", symbol: "banknote", value: left == 0 ? "Dziś!" : days(left), note: "10. dnia miesiąca") },
    Spec(id: "count.holiday", name: "Odliczanie: Święta w Polsce", about: "Najbliższe dni wolne.", theme: .countdown, families: [.systemSmall, .systemMedium]) { now in
        let y = cal.component(.year, from: now)
        let next = (holidays(y) + holidays(y + 1)).filter { daysUntil(now, $0.0) >= 0 }
        return Card(title: "Najbliższe wolne", symbol: "flag", value: days(daysUntil(now, next[0].0)), note: next[0].1,
                    rows: next.prefix(5).map { ($0.1, fmt($0.0, "d.MM")) }) },
]

// MARK: - System

private func system(_ id: String, _ name: String, _ symbol: String, _ make: @escaping (SystemStats, Date) -> Card) -> Spec {
    Spec(id: id, name: "Mac: \(name)", about: "Stan Maca, odświeżany co kilka minut.", theme: .system, refresh: .data) { now in
        guard let s = Store.read(SystemStats.self, Store.stats) else { return Card(title: name, symbol: symbol, value: "Otwórz Kafelki") }
        var card = make(s, now)
        if now.timeIntervalSince(s.updated) > 1800 { card.note = "dane z \(fmt(s.updated, "HH:mm"))" }
        return card
    }
}
private func gb(_ bytes: Int64) -> String { "\(num(Double(bytes) / 1e9)) GB" }
private func speed(_ b: Double) -> String { b > 1e6 ? "\(num(b / 1e6, 1)) MB/s" : "\(num(b / 1e3)) KB/s" }
private let thermals = ["W normie", "Lekko ciepły", "Gorący", "Bardzo gorący"]
private func uptime(_ s: SystemStats, _ now: Date) -> String {
    let hours = Int(now.timeIntervalSince(s.bootDate) / 3600)
    return hours >= 24 ? "\(days(hours / 24)) \(hours % 24) h" : "\(hours) h"
}

private let systems: [Spec] = [
    system("mac.battery", "Bateria", "battery.75percent") { s, _ in
        guard let b = s.battery else { return Card(title: "Bateria", symbol: "powerplug", value: "Brak", note: "ten Mac nie ma baterii") }
        return Card(title: "Bateria", symbol: s.charging ? "battery.100percent.bolt" : "battery.75percent", value: "\(b)%", note: s.charging ? "ładuje się" : "nie ładuje", progress: Double(b) / 100) },
    system("mac.disk", "Dysk", "internaldrive") { s, _ in
        Card(title: "Wolne miejsce", symbol: "internaldrive", value: gb(s.diskFree), note: "z \(gb(s.diskTotal))", progress: 1 - Double(s.diskFree) / Double(s.diskTotal)) },
    system("mac.ram", "Pamięć RAM", "memorychip") { s, _ in
        let p = Double(s.ramUsed) / Double(s.ramTotal)
        return Card(title: "RAM", symbol: "memorychip", value: "\(num(p * 100))%", note: "\(num(Double(s.ramUsed) / 1_073_741_824, 1)) z \(num(Double(s.ramTotal) / 1_073_741_824)) GB", progress: p) },
    system("mac.cpu", "Procesor", "cpu") { s, _ in
        Card(title: "Procesor", symbol: "cpu", value: "\(num(s.cpu * 100))%", note: "\(s.cores) rdzeni", progress: s.cpu) },
    system("mac.uptime", "Czas pracy", "timer") { s, now in
        Card(title: "Włączony od", symbol: "power", value: uptime(s, now), note: fmt(s.bootDate, "d MMMM, HH:mm")) },
    system("mac.network", "Ruch w sieci", "network") { s, _ in
        Card(title: "Sieć", symbol: "arrow.up.arrow.down", value: speed(s.received), note: "pobieranie, wysyłanie \(speed(s.sent))") },
    system("mac.ip", "Adres w sieci", "wifi") { s, _ in Card(title: "Lokalne IP", symbol: "wifi", value: s.ip, note: "w Twojej sieci") },
    system("mac.thermal", "Temperatura", "thermometer.medium") { s, _ in
        Card(title: "Stan cieplny", symbol: "thermometer.medium", value: thermals[min(3, s.thermal)], progress: Double(s.thermal + 1) / 4) },
    system("mac.version", "Wersja systemu", "apple.logo") { s, _ in
        Card(title: "macOS", symbol: "apple.logo", value: s.system.replacingOccurrences(of: "Version ", with: "").components(separatedBy: " (").first ?? "", note: "\(s.cores) rdzeni") },
    system("mac.overview", "Przegląd", "gauge.medium") { s, now in
        Card(title: "Mac", symbol: "gauge.medium", rows: [("Procesor", "\(num(s.cpu * 100))%"), ("RAM", "\(num(Double(s.ramUsed) / Double(s.ramTotal) * 100))%"),
            ("Wolne", gb(s.diskFree)), ("Bateria", s.battery.map { "\($0)%" } ?? "brak"), ("Włączony", uptime(s, now))]) },
]

// MARK: - Pogoda

private func sky(_ code: Int) -> (String, String) {
    switch code {
    case 0: ("Bezchmurnie", "sun.max.fill")
    case 1, 2: ("Częściowe chmury", "cloud.sun.fill")
    case 3: ("Pochmurno", "cloud.fill")
    case 45, 48: ("Mgła", "cloud.fog.fill")
    case 51...57: ("Mżawka", "cloud.drizzle.fill")
    case 61...67, 80...82: ("Deszcz", "cloud.rain.fill")
    case 71...77, 85, 86: ("Śnieg", "cloud.snow.fill")
    case 95...99: ("Burza", "cloud.bolt.rain.fill")
    default: ("—", "cloud")
    }
}
private func deg(_ v: Double) -> String { "\(num(v.rounded() == 0 ? 0 : v))°" }

private func weather(_ id: String, _ name: String, _ symbol: String, _ make: @escaping (Weather, Air?, Date) -> Card) -> Spec {
    Spec(id: id, name: "Pogoda: \(name)", about: "Miasto wybierzesz w ikonce Kafelków. Dane: Open-Meteo.", theme: .weather, refresh: .data) { now in
        let feed = Store.read(Feed.self, Store.feed)
        guard let w = feed?.weather, !w.days.isEmpty else { return Card(title: name, symbol: symbol, value: "Brak danych", note: "otwórz Kafelki") }
        var card = make(w, feed?.air, now)
        if now.timeIntervalSince(feed!.updated) > 7200 { card.note = "dane z \(fmt(feed!.updated, "d.MM HH:mm"))" }
        return card
    }
}
private func today(_ w: Weather, _ now: Date) -> Weather.Day { w.days.first { cal.isDate($0.time, inSameDayAs: now) } ?? w.days[0] }

private let weathers: [Spec] = [
    weather("weather.now", "Teraz", "cloud.sun") { w, _, now in
        Card(title: w.city, symbol: sky(w.code).1, value: deg(w.temp), note: "\(sky(w.code).0), \(deg(today(w, now).min)) / \(deg(today(w, now).max))") },
    weather("weather.hours", "Godzinowa", "clock") { w, _, now in
        Card(title: "\(w.city): godziny", symbol: "clock", rows: w.hours.filter { $0.time > now }.prefix(5).map { (fmt($0.time, "HH:mm"), "\(deg($0.temp)) · \(num($0.rain))%") }) },
    weather("weather.days", "5 dni", "calendar") { w, _, now in
        Card(title: w.city, symbol: "calendar", rows: w.days.filter { daysUntil(now, $0.time) >= 0 }.prefix(5).map { (fmt($0.time, "EEE"), "\(deg($0.min)) / \(deg($0.max))") }) },
    weather("weather.feels", "Odczuwalna", "thermometer") { w, _, _ in
        Card(title: "Odczuwalna", symbol: "thermometer", value: deg(w.feels), note: "na termometrze \(deg(w.temp))") },
    weather("weather.wind", "Wiatr", "wind") { w, _, _ in
        let dirs = ["północny","płn.-wsch.","wschodni","płd.-wsch.","południowy","płd.-zach.","zachodni","płn.-zach."]
        return Card(title: "Wiatr", symbol: "wind", value: "\(num(w.wind)) km/h", note: dirs[Int((w.windDirection / 45).rounded()) % 8]) },
    weather("weather.humidity", "Wilgotność", "humidity") { w, _, _ in
        Card(title: "Wilgotność", symbol: "humidity", value: "\(num(w.humidity))%", progress: w.humidity / 100) },
    weather("weather.rain", "Szansa opadów", "umbrella") { w, _, now in
        let r = today(w, now).rain
        return Card(title: "Opady dziś", symbol: "umbrella", value: "\(num(r))%", note: r >= 50 ? "weź parasol" : "parasol raczej zbędny", progress: r / 100) },
    weather("weather.uv", "Indeks UV", "sun.max") { w, _, now in
        let u = today(w, now).uv
        return Card(title: "UV dziś", symbol: "sun.max", value: num(u, 1), note: u >= 6 ? "użyj kremu z filtrem" : u >= 3 ? "umiarkowane" : "niskie", progress: u / 11) },
    weather("weather.pressure", "Ciśnienie", "barometer") { w, _, _ in
        Card(title: "Ciśnienie", symbol: "barometer", value: num(w.pressure), note: "hPa") },
    weather("weather.sun", "Wschód i zachód", "sunrise") { w, _, now in
        let d = today(w, now)
        return Card(title: "Słońce", symbol: "sunrise", value: fmt(d.sunset, "HH:mm"), note: "zachód, wschód \(fmt(d.sunrise, "HH:mm"))",
                    progress: now.timeIntervalSince(d.sunrise) / d.sunset.timeIntervalSince(d.sunrise)) },
    weather("weather.air", "Jakość powietrza", "aqi.medium") { _, a, _ in
        guard let a else { return Card(title: "Powietrze", symbol: "aqi.medium", value: "Brak danych") }
        let label = a.aqi <= 20 ? "bardzo dobre" : a.aqi <= 40 ? "dobre" : a.aqi <= 60 ? "średnie" : a.aqi <= 80 ? "słabe" : "bardzo słabe"
        return Card(title: "Powietrze", symbol: "aqi.medium", value: num(a.aqi), note: "\(label), PM2.5 \(num(a.pm25)) µg", progress: a.aqi / 100) },
    weather("weather.outfit", "Co ubrać", "tshirt") { w, _, now in
        let t = w.feels
        let advice = t < 0 ? "Czapka i gruba kurtka" : t < 8 ? "Ciepła kurtka" : t < 15 ? "Bluza i kurtka" : t < 22 ? "Lekka bluza" : "Koszulka i krótko"
        return Card(title: "Co ubrać", symbol: "tshirt", value: advice, note: "odczuwalna \(deg(t))\(today(w, now).rain >= 50 ? ", weź parasol" : "")") },
]

// MARK: - Pieniądze

private func price(_ v: Double) -> String { num(v, v < 0.1 ? 4 : v < 100 ? 3 : v < 1000 ? 2 : 0) + " zł" }
private func change(_ r: Rate) -> String {
    guard let p = r.previous, p > 0 else { return "" }
    let c = (r.value - p) / p * 100
    return "\(c > 0 ? "▲" : c < 0 ? "▼" : "•") \(num(abs(c), 2))%"
}
private func money(_ code: String, _ name: String, _ symbol: String, _ about: String) -> Spec {
    Spec(id: "money.\(code.lowercased())", name: "Kurs: \(name)", about: about, theme: .money, refresh: .data) { _ in
        let feed = Store.read(Feed.self, Store.feed)
        guard let r = feed?.rates[code] else { return Card(title: name, symbol: symbol, value: "Brak danych", note: "otwórz Kafelki") }
        return Card(title: name, symbol: symbol, value: price(r.value), note: "\(change(r)) \(fmt(feed!.updated, "HH:mm"))")
    }
}
private func table(_ id: String, _ name: String, _ codes: [String]) -> Spec {
    Spec(id: id, name: "Kurs: \(name)", about: "Kilka kursów naraz.", theme: .money, refresh: .data) { _ in
        let feed = Store.read(Feed.self, Store.feed)
        let rows = codes.compactMap { c in feed?.rates[c].map { (c, price($0.value)) } }
        return Card(title: name, symbol: "chart.line.uptrend.xyaxis", value: rows.isEmpty ? "Brak danych" : "", rows: rows)
    }
}
private let nbp = "Średni kurs NBP w złotych."
private let cb = "Cena z Coinbase w złotych."
private let moneys: [Spec] = [
    money("EUR", "Euro", "eurosign", nbp), money("USD", "Dolar", "dollarsign", nbp), money("GBP", "Funt", "sterlingsign", nbp),
    money("CHF", "Frank", "francsign", nbp), money("CZK", "Korona czeska", "banknote", nbp), money("NOK", "Korona norweska", "banknote", nbp),
    money("SEK", "Korona szwedzka", "banknote", nbp), money("JPY", "Jen", "yensign", nbp),
    money("XAU", "Złoto (gram)", "medal", "Cena grama złota według NBP."),
    money("BTC", "Bitcoin", "bitcoinsign", cb), money("ETH", "Ethereum", "diamond", cb), money("SOL", "Solana", "s.circle", cb),
    money("XRP", "XRP", "x.circle", cb), money("DOGE", "Dogecoin", "pawprint", cb),
    table("money.fiat", "Waluty", ["EUR","USD","GBP","CHF","CZK"]), table("money.crypto", "Krypto", ["BTC","ETH","SOL","XRP","DOGE"]),
]

// MARK: - Liczniki

private func counter(_ key: String, _ name: String, _ symbol: String, goal: Int?, daily: Bool, step: Int = 1) -> Spec {
    Spec(id: "counter.\(key)", name: "Licznik: \(name)", about: daily ? "Zeruje się codziennie." : "Liczy do wyzerowania.", theme: .counter) { _ in
        let n = Memory.count(key, daily: daily), op = daily ? "daily" : "add"
        var buttons = [(label: "Odejmij", symbol: "minus", action: "\(op):\(key):-\(step)"), (label: "Dodaj", symbol: "plus", action: "\(op):\(key):\(step)")]
        if !daily { buttons.append((label: "Wyzeruj", symbol: "arrow.counterclockwise", action: "reset:\(key)")) }
        return Card(title: name, symbol: symbol, value: goal.map { "\(n) / \($0)" } ?? "\(n)", note: daily ? "dzisiaj" : "razem",
                    progress: goal.map { Double(n) / Double($0) }, buttons: buttons)
    }
}

private let counters: [Spec] = [
    counter("water", "Szklanki wody", "drop.fill", goal: 8, daily: true),
    counter("coffee", "Kawy", "cup.and.saucer.fill", goal: nil, daily: true),
    counter("pierogi", "Pierogi", "fork.knife", goal: nil, daily: true),
    counter("pushups", "Pompki", "figure.strengthtraining.traditional", goal: 50, daily: true, step: 5),
    counter("pages", "Przeczytane strony", "book.fill", goal: 30, daily: true, step: 5),
    counter("steps", "Przerwy od ekranu", "figure.walk", goal: 6, daily: true),
    counter("tally", "Dowolny", "number.circle", goal: nil, daily: false),
    Spec(id: "counter.mood", name: "Licznik: Nastrój", about: "Zaznacz, jak mija dzień.", theme: .counter) { _ in
        let m = Memory.count("mood", daily: true)
        return Card(title: "Nastrój", symbol: "face.smiling", value: ["?", "😞", "😐", "😄"][min(3, m)], note: "jak dzisiaj?",
                    buttons: [("Źle", "hand.thumbsdown", "mood:mood:1"), ("Tak sobie", "minus", "mood:mood:2"), ("Świetnie", "hand.thumbsup", "mood:mood:3")]) },
]

// MARK: - Czas: minutniki

private func timerSpec(_ key: String, _ name: String, _ symbol: String, seconds: Int) -> Spec {
    Spec(id: "timer.\(key)", name: "Czas: \(name)", about: "Start i stop jednym kliknięciem. Bez dźwięku.", theme: .timer) { now in
        let started = Memory.defaults.double(forKey: "timer.\(key)")
        var card = Card(title: name, symbol: symbol, value: "\(seconds / 60):00", note: "gotowy",
                        buttons: [("Start", "play.fill", "start:timer.\(key)"), ("Stop", "stop.fill", "stop:timer.\(key)")])
        guard started > 0 else { return card }
        let start = Date(timeIntervalSince1970: started), end = start.addingTimeInterval(Double(seconds))
        if now < end { card.timer = start...end; card.note = "koniec o \(fmt(end, "HH:mm"))" } else { card.value = "Koniec!"; card.note = "minął o \(fmt(end, "HH:mm"))" }
        return card
    }
}

private let timers: [Spec] = [
    timerSpec("focus", "Pomodoro 25 min", "brain.head.profile", seconds: 1500),
    timerSpec("break", "Przerwa 5 min", "cup.and.saucer", seconds: 300),
    timerSpec("tea", "Herbata 3 min", "mug", seconds: 180),
    timerSpec("egg", "Jajko 7 min", "frying.pan", seconds: 420),
    Spec(id: "timer.stopwatch", name: "Czas: Stoper", about: "Stoper na pulpicie.", theme: .timer) { _ in
        let started = Memory.defaults.double(forKey: "stopwatch")
        var card = Card(title: "Stoper", symbol: "stopwatch", value: "0:00", countsDown: false,
                        buttons: [("Start od zera", "play.fill", "start:stopwatch"), ("Wyzeruj", "stop.fill", "stop:stopwatch")])
        if started > 0 { let s = Date(timeIntervalSince1970: started); card.timer = s...s.addingTimeInterval(86400) }
        return card },
]

// MARK: - Zabawa

private let proverbs = ["Bez pracy nie ma kołaczy.", "Kto rano wstaje, temu Pan Bóg daje.", "Co nagle, to po diable.", "Apetyt rośnie w miarę jedzenia.",
    "Darowanemu koniowi w zęby się nie zagląda.", "Gdzie kucharek sześć, tam nie ma co jeść.", "Nie chwal dnia przed zachodem słońca.",
    "Przyjaciół poznaje się w biedzie.", "Lepszy wróbel w garści niż gołąb na dachu.", "Ziarnko do ziarnka, a zbierze się miarka."]
private let tasks = ["Zrób jedną rzecz do końca.", "Wypij szklankę wody.", "Napisz do kogoś miłego.", "Przewietrz pokój.", "Odłóż telefon na godzinę.",
    "Posprzątaj biurko.", "Wyjdź na krótki spacer.", "Zapisz trzy dobre rzeczy z dzisiaj.", "Połóż się wcześniej spać.", "Rozciągnij plecy."]

private func dayIndex(_ now: Date) -> Int { cal.ordinality(of: .day, in: .era, for: now)! }
private func rolled(_ key: String) -> Int { Memory.defaults.integer(forKey: key) }
private func roll(_ key: String, _ label: String) -> [(label: String, symbol: String, action: String)] { [(label, "dice", "roll:\(key)")] }

private func picker(_ key: String, _ name: String, _ symbol: String, _ options: [String], _ label: String) -> Spec {
    Spec(id: "fun.\(key)", name: "Zabawa: \(name)", about: "Kliknij, żeby wylosować.", theme: .fun) { _ in
        let n = rolled(key)
        return Card(title: name, symbol: symbol, value: n == 0 ? "?" : options[n % options.count], buttons: roll(key, label))
    }
}

private let funs: [Spec] = [
    picker("dice", "Kostka", "die.face.5", ["⚀","⚁","⚂","⚃","⚄","⚅"], "Rzuć"),
    picker("coin", "Orzeł czy reszka", "circle.circle", ["Orzeł","Reszka"], "Rzuć"),
    picker("yesno", "Tak czy nie", "questionmark.circle", ["Tak","Nie"], "Losuj"),
    picker("oracle", "Magiczna kula", "8.circle", ["Zdecydowanie tak","Raczej tak","Zapytaj później","Kto wie","Raczej nie","Nie licz na to"], "Zapytaj"),
    picker("food", "Co zjeść", "fork.knife.circle", ["Pierogi","Pizza","Ramen","Schabowy","Sałatka","Naleśniki","Tacos","Zupa","Sushi","Burger"], "Losuj"),
    picker("movie", "Co obejrzeć", "film", ["Komedia","Thriller","Science fiction","Dokument","Animacja","Kryminał","Przygodowy","Horror"], "Losuj"),
    Spec(id: "fun.lotto", name: "Zabawa: Liczby na chybił trafił", about: "Sześć liczb z 49.", theme: .fun) { _ in
        var pool = Array(1...49), seed = UInt64(rolled("lotto")), out: [Int] = []
        for _ in 0..<6 where seed > 0 { seed = seed &* 6364136223846793005 &+ 1442695040888963407; out.append(pool.remove(at: Int((seed >> 33) % UInt64(pool.count)))) }
        return Card(title: "6 z 49", symbol: "ticket", value: out.isEmpty ? "?" : out.sorted().map(String.init).joined(separator: "  "), buttons: roll("lotto", "Losuj")) },
    Spec(id: "fun.proverb", name: "Zabawa: Przysłowie dnia", about: "Polskie przysłowie na dziś.", theme: .fun) {
        Card(title: "Przysłowie dnia", symbol: "quote.opening", value: proverbs[dayIndex($0) % proverbs.count]) },
    Spec(id: "fun.task", name: "Zabawa: Małe zadanie", about: "Jedno drobne zadanie dziennie.", theme: .fun) {
        Card(title: "Zadanie na dziś", symbol: "checkmark.seal", value: tasks[dayIndex($0) % tasks.count]) },
    Spec(id: "fun.color", name: "Zabawa: Kolor dnia", about: "Kolor i jego kod.", theme: .fun) {
        let v = (dayIndex($0) &* 2654435761) & 0xFFFFFF
        let color = Color(red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255)
        return Card(title: "Kolor dnia", symbol: "paintpalette", note: String(format: "#%06X", v), art: .swatch(color)) },
]

// MARK: - Skróty

private func launcher(_ id: String, _ name: String, _ links: [(label: String, symbol: String, target: String)]) -> Spec {
    Spec(id: "launch.\(id)", name: "Skróty: \(name)", about: "Otwiera jednym kliknięciem.", theme: .launcher, families: [.systemMedium]) { _ in
        Card(title: name, symbol: "bolt.fill", links: links)
    }
}
private let launchers: [Spec] = [
    launcher("web", "Internet", [("Google","magnifyingglass","google"),("YouTube","play.rectangle","youtube"),("Gmail","envelope","gmail"),("Kalendarz","calendar","calendar")]),
    launcher("fun", "Rozrywka", [("YouTube","play.rectangle","youtube"),("Netflix","tv","netflix"),("Allegro","cart","allegro")]),
    launcher("tools", "Narzędzia", [("Mapy","map","maps"),("Tłumacz","character.bubble","translate"),("GitHub","chevron.left.forwardslash.chevron.right","github")]),
    launcher("folders", "Foldery", [("Pobrane","arrow.down.circle","downloads"),("Dokumenty","doc","documents"),("Programy","square.grid.3x3","apps")]),
]

// MARK: - Druga porcja

private let moreClocks: [Spec] = [
    clock("clock.paris", "Paryż", "Europe/Paris"), clock("clock.berlin", "Berlin", "Europe/Berlin"), clock("clock.rome", "Rzym", "Europe/Rome"),
    clock("clock.kyiv", "Kijów", "Europe/Kyiv"), clock("clock.reykjavik", "Reykjavík", "Atlantic/Reykjavik"), clock("clock.hongkong", "Hongkong", "Asia/Hong_Kong"),
    clock("clock.singapore", "Singapur", "Asia/Singapore"), clock("clock.delhi", "Delhi", "Asia/Kolkata"),
    clock("clock.saopaulo", "São Paulo", "America/Sao_Paulo"), clock("clock.toronto", "Toronto", "America/Toronto"),
    Spec(id: "clock.unix", name: "Zegar: Uniksowy", about: "Sekundy od 1970 roku, co minutę.", theme: .clock, refresh: .minute) {
        Card(title: "Czas Unix", symbol: "terminal", value: String(Int($0.timeIntervalSince1970)), note: "stan na \(fmt($0, "HH:mm"))") },
    Spec(id: "clock.beat", name: "Zegar: Internetowy (beat)", about: "Doba podzielona na 1000 części.", theme: .clock, refresh: .minute) {
        let beat = Int(($0.timeIntervalSince1970 + 3600).truncatingRemainder(dividingBy: 86400) / 86.4)
        return Card(title: "Beat", symbol: "network", value: String(format: "@%03d", beat), note: "czas Swatcha") },
    Spec(id: "clock.color", name: "Zegar: Kolorowy", about: "Godzina zamieniona w kolor.", theme: .clock, refresh: .minute) {
        let h = cal.component(.hour, from: $0), m = cal.component(.minute, from: $0)
        return Card(title: "Kolor czasu", symbol: "paintbrush", note: fmt($0, "HH:mm"), art: .swatch(Color(hue: Double(m) / 60, saturation: 0.75, brightness: 0.35 + Double(h) / 40))) },
]

private func town(_ id: String, _ name: String) -> Spec {
    Spec(id: "town.\(id)", name: "Pogoda w mieście: \(name)", about: "Temperatura teraz. Dane: Open-Meteo.", theme: .weather, refresh: .data) { now in
        let feed = Store.read(Feed.self, Store.feed)
        guard let t = feed?.towns?[name] else { return Card(title: name, symbol: "cloud", value: "Brak danych", note: "otwórz Kafelki") }
        let stale = now.timeIntervalSince(feed!.updated) > 7200
        return Card(title: name, symbol: sky(t.code).1, value: deg(t.temp), note: stale ? "dane z \(fmt(feed!.updated, "d.MM HH:mm"))" : "\(sky(t.code).0), odczuwalna \(deg(t.feels))")
    }
}
private func townTable(_ id: String, _ name: String, _ names: [String]) -> Spec {
    Spec(id: "town.\(id)", name: "Pogoda w mieście: \(name)", about: "Kilka miast naraz.", theme: .weather, refresh: .data) { _ in
        let towns = Store.read(Feed.self, Store.feed)?.towns ?? [:]
        let rows = names.compactMap { n in towns[n].map { (n, deg($0.temp)) } }
        return Card(title: name, symbol: "map", value: rows.isEmpty ? "Brak danych" : "", rows: rows)
    }
}
private let towns: [Spec] = [
    town("warsaw", "Warszawa"), town("krakow", "Kraków"), town("lodz", "Łódź"), town("wroclaw", "Wrocław"), town("poznan", "Poznań"),
    town("gdansk", "Gdańsk"), town("szczecin", "Szczecin"), town("lublin", "Lublin"), town("katowice", "Katowice"), town("bialystok", "Białystok"),
    town("rzeszow", "Rzeszów"), town("zakopane", "Zakopane"),
    townTable("big", "Duże miasta", ["Warszawa","Kraków","Łódź","Wrocław","Poznań"]),
    townTable("trip", "Góry i morze", ["Zakopane","Gdańsk","Szczecin","Rzeszów","Białystok"]),
]

private func amount(_ code: String, _ n: Double, _ symbol: String) -> Spec {
    Spec(id: "money.amount.\(code)", name: "Kurs: \(num(n)) \(code) w złotych", about: "Przelicznik po średnim kursie NBP.", theme: .money, refresh: .data) { _ in
        guard let r = Store.read(Feed.self, Store.feed)?.rates[code] else { return Card(title: "\(num(n)) \(code)", symbol: symbol, value: "Brak danych", note: "otwórz Kafelki") }
        return Card(title: "\(num(n)) \(code) to", symbol: symbol, value: "\(num(r.value * n, 2)) zł", note: "kurs średni NBP")
    }
}
private let moreMoney: [Spec] = [
    money("AUD", "Dolar australijski", "dollarsign", nbp), money("CAD", "Dolar kanadyjski", "dollarsign", nbp), money("DKK", "Korona duńska", "banknote", nbp),
    money("HUF", "Forint", "banknote", nbp), money("UAH", "Hrywna", "banknote", nbp), money("CNY", "Juan", "yensign", nbp),
    money("TRY", "Lira turecka", "turkishlirasign", nbp), money("HKD", "Dolar hongkoński", "dollarsign", nbp), money("NZD", "Dolar nowozelandzki", "dollarsign", nbp),
    money("ADA", "Cardano", "a.circle", cb), money("LINK", "Chainlink", "link", cb), money("LTC", "Litecoin", "l.circle", cb),
    money("AVAX", "Avalanche", "mountain.2", cb), money("DOT", "Polkadot", "circle.circle", cb),
    amount("EUR", 100, "eurosign.circle"), amount("USD", 100, "dollarsign.circle"), amount("GBP", 100, "sterlingsign.circle"),
    table("money.north", "Północ", ["NOK","SEK","DKK"]), table("money.neighbours", "Sąsiedzi", ["EUR","CZK","UAH","HUF"]),
]

private func longWeekend(_ now: Date) -> (Date, Int) {
    let y = cal.component(.year, from: now)
    let free = Set((holidays(y) + holidays(y + 1)).map { cal.startOfDay(for: $0.0) })
    func off(_ d: Date) -> Bool { free.contains(cal.startOfDay(for: d)) || cal.isDateInWeekend(d) }
    var day = cal.startOfDay(for: now)
    for _ in 0..<500 {
        if off(day) && !off(plus(day, -1)) {
            var length = 1
            while off(plus(day, length)) { length += 1 }
            if length >= 3 { return (day, length) }
        }
        day = plus(day, 1)
    }
    return (day, 0)
}
private func blackFriday(_ y: Int) -> Date {
    let first = date(y, 11, 1)
    let toThursday = (5 - cal.component(.weekday, from: first) + 7) % 7
    return plus(first, toThursday + 22)
}
private let moreCountdowns: [Spec] = [
    countdown("count.women", "Dzień Kobiet", "camera.macro") { date($0, 3, 8) },
    countdown("count.mother", "Dzień Matki", "heart.circle") { date($0, 5, 26) },
    countdown("count.father", "Dzień Ojca", "figure.and.child.holdinghands") { date($0, 6, 23) },
    countdown("count.aprilfools", "Prima Aprilis", "face.smiling.inverse") { date($0, 4, 1) },
    countdown("count.school", "1 września", "backpack") { date($0, 9, 1) },
    countdown("count.andrzejki", "Andrzejki", "wand.and.stars") { date($0, 11, 30) },
    countdown("count.mikolaj", "Mikołajki", "gift.fill") { date($0, 12, 6) },
    countdown("count.sylwester", "Sylwester", "wineglass") { date($0, 12, 31) },
    countdown("count.blackfriday", "Black Friday", "tag") { blackFriday($0) },
    Spec(id: "count.dst", name: "Odliczanie: Zmiana czasu", about: "Kiedy przestawiamy zegary w Polsce.", theme: .countdown) { now in
        guard let next = warsaw.nextDaylightSavingTimeTransition(after: now) else { return Card(title: "Zmiana czasu", symbol: "clock.arrow.2.circlepath", value: "—") }
        let summer = warsaw.isDaylightSavingTime(for: next.addingTimeInterval(60))
        return Card(title: "Zmiana czasu", symbol: "clock.arrow.2.circlepath", value: days(daysUntil(now, next)), note: "\(fmt(next, "d MMMM")), na \(summer ? "letni" : "zimowy")") },
    Spec(id: "count.longweekend", name: "Odliczanie: Długi weekend", about: "Co najmniej 3 wolne dni z rzędu.", theme: .countdown) { now in
        let (start, length) = longWeekend(now), left = daysUntil(now, start)
        return Card(title: "Długi weekend", symbol: "suitcase", value: left <= 0 ? "Trwa!" : days(left), note: "od \(fmt(start, "d MMMM")), wolne: \(days(length))") },
]

private func span(_ id: String, _ name: String, _ title: String, _ range: @escaping (Date) -> (Date, Date)) -> Spec {
    Spec(id: "progress.\(id)", name: "Postęp: \(name)", about: "Ile już minęło.", theme: .progress, refresh: .minute) { now in
        let (a, b) = range(now), p = now.timeIntervalSince(a) / b.timeIntervalSince(a)
        return Card(title: title, symbol: "hourglass", value: "\(num(floor(p * 1000) / 10, 1))%", progress: p)
    }
}
private let moreProgress: [Spec] = [
    span("hour", "Godzina", "Ta godzina") { let i = cal.dateInterval(of: .hour, for: $0)!; return (i.start, i.end) },
    span("decade", "Dekada", "Lata 2020.–2030.") { _ in (date(2020, 1, 1), date(2030, 1, 1)) },
    span("century", "Wiek", "XXI wiek") { _ in (date(2001, 1, 1), date(2101, 1, 1)) },
    span("payday", "Do wypłaty", "Od wypłaty do wypłaty") {
        let c = cal.dateComponents([.year, .month, .day], from: $0), m = c.month! - (c.day! < 10 ? 1 : 0)
        return (date(c.year!, m, 10), date(c.year!, m + 1, 10)) },
]

private let moreCounters: [Spec] = [
    counter("meditation", "Minuty medytacji", "figure.mind.and.body", goal: 10, daily: true),
    counter("veggies", "Warzywa i owoce", "carrot", goal: 5, daily: true),
    counter("meds", "Leki", "pills", goal: nil, daily: true),
    counter("workouts", "Treningi", "dumbbell", goal: nil, daily: false),
    counter("words", "Nowe słówka", "textformat.abc", goal: 10, daily: true),
    counter("nosweets", "Dni bez słodyczy", "nosign", goal: nil, daily: false),
    counter("nosmoke", "Dni bez papierosa", "lungs", goal: nil, daily: false),
    counter("dog", "Spacery z psem", "pawprint.fill", goal: 3, daily: true),
    counter("energy", "Energetyki", "bolt.fill", goal: nil, daily: true),
    counter("pizza", "Zjedzone pizze", "circle.grid.cross", goal: nil, daily: false),
    counter("deeds", "Dobre uczynki", "hands.clap", goal: nil, daily: false),
    counter("minutes", "Minuty ruchu", "figure.run", goal: 30, daily: true, step: 10),
    Spec(id: "counter.score", name: "Licznik: Wynik meczu", about: "Dwie drużyny, przyciski dodają punkt.", theme: .counter, families: [.systemSmall, .systemMedium]) { _ in
        Card(title: "My : Oni", symbol: "sportscourt", value: "\(Memory.count("us", daily: false)) : \(Memory.count("them", daily: false))",
             buttons: [("Punkt dla nas", "plus", "add:us:1"), ("Wyzeruj nas", "arrow.counterclockwise", "reset:us"), ("Wyzeruj ich", "arrow.clockwise", "reset:them"), ("Punkt dla nich", "plus.circle", "add:them:1")]) },
]

private let moreTimers: [Spec] = [
    timerSpec("pasta", "Makaron 9 min", "fork.knife", seconds: 540),
    timerSpec("rice", "Ryż 15 min", "takeoutbag.and.cup.and.straw", seconds: 900),
    timerSpec("pizza", "Pizza 12 min", "oven", seconds: 720),
    timerSpec("coffee", "Kawa 4 min", "cup.and.saucer.fill", seconds: 240),
    timerSpec("teeth", "Zęby 2 min", "mouth", seconds: 120),
    timerSpec("plank", "Deska 1 min", "figure.core.training", seconds: 60),
    timerSpec("nap", "Drzemka 20 min", "bed.double", seconds: 1200),
    timerSpec("deep", "Skupienie 50 min", "scope", seconds: 3000),
    timerSpec("long", "Długa przerwa 15 min", "figure.walk", seconds: 900),
    timerSpec("laundry", "Pranie 1 godz.", "washer", seconds: 3600),
]

private let moreFun: [Spec] = [
    picker("card", "Karta z talii", "suit.spade", ["♠︎","♥︎","♦︎","♣︎"].flatMap { s in ["A","2","3","4","5","6","7","8","9","10","J","Q","K"].map { $0 + s } }, "Ciągnij"),
    picker("number", "Liczba od 1 do 100", "number", (1...100).map(String.init), "Losuj"),
    picker("rps", "Kamień, papier, nożyce", "hand.raised", ["Kamień","Papier","Nożyce"], "Zagraj"),
    picker("direction", "Kierunek", "location.north", ["⬆︎","➡︎","⬇︎","⬅︎"], "Losuj"),
    picker("pays", "Kto płaci", "creditcard", ["Ty","Ja","Na pół","Kto ostatni wstał"], "Losuj"),
    picker("exercise", "Losowe ćwiczenie", "figure.strengthtraining.functional", ["10 przysiadów","10 pompek","20 pajacyków","30 s deski","10 brzuszków","Rozciąganie","10 wykroków"], "Losuj"),
    picker("drink", "Co wypić", "mug.fill", ["Kawa","Herbata","Woda","Sok","Kakao","Lemoniada"], "Losuj"),
    picker("chore", "Kto sprząta co", "bubbles.and.sparkles", ["Kuchnia","Łazienka","Odkurzanie","Pranie","Śmieci","Kurze"], "Losuj"),
    picker("date", "Pomysł na wyjście", "figure.2", ["Kino","Spacer","Kręgle","Muzeum","Kawiarnia","Rower","Planszówki","Koncert"], "Losuj"),
    picker("genre", "Czego posłuchać", "headphones", ["Rock","Pop","Hip-hop","Jazz","Klasyka","Elektronika","Metal","Lo-fi"], "Losuj"),
]

private let moreLaunchers: [Spec] = [
    launcher("social", "Społeczności", [("Facebook","person.2","facebook"),("Instagram","camera","instagram"),("X","bubble.left","x"),("Reddit","text.bubble","reddit")]),
    launcher("study", "Nauka", [("Wikipedia","book","wikipedia"),("Duolingo","character.book.closed","duolingo"),("Scholar","graduationcap","scholar")]),
    launcher("work", "Praca", [("Dysk","externaldrive","drive"),("Dokumenty","doc.text","docs"),("Notion","note.text","notion"),("Kalendarz","calendar","calendar")]),
    launcher("media", "Muzyka i live", [("YT Music","music.note","ytmusic"),("SoundCloud","waveform","soundcloud"),("Twitch","play.tv","twitch")]),
    launcher("shop", "Zakupy", [("Allegro","cart","allegro"),("OLX","tag","olx"),("Ceneo","percent","ceneo"),("Amazon","shippingbox","amazon")]),
    launcher("files", "Pliki", [("Biurko","menubar.dock.rectangle","desktop"),("Zdjęcia","photo","pictures"),("Filmy","film","movies")]),
]

let catalog: [Spec] = clocks + moreClocks + dates + progresses + moreProgress + countdowns + moreCountdowns + systems + weathers + towns
    + moneys + moreMoney + counters + moreCounters + timers + moreTimers + funs + moreFun + launchers + moreLaunchers
