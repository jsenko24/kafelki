import AppKit
import IOKit.ps
import WidgetKit

/// Pobiera pogodę, kursy i stan Maca, a widżety tylko czytają gotowe pliki.
@MainActor
final class Feeds: ObservableObject {
    @Published var city = UserDefaults.standard.string(forKey: "city") ?? "Warszawa" {
        didSet { UserDefaults.standard.set(city, forKey: "city"); Task { await download() } }
    }
    private var timers: [Timer] = []
    private var lastCPU: (busy: Double, total: Double)?
    private var lastNet: (received: UInt64, sent: UInt64, date: Date)?

    init() {
        timers = [
            Timer.scheduledTimer(withTimeInterval: 900, repeats: true) { [weak self] _ in Task { @MainActor in await self?.download() } },
            Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in Task { @MainActor in self?.measure() } },
        ]
        measure()
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            measure()
            await download()
        }
    }

    func refresh() { measure(); Task { await download() } }

    private func json(_ address: String) async -> Any? {
        guard let url = URL(string: address), let (data, _) = try? await URLSession.shared.data(from: url) else { return nil }
        return try? JSONSerialization.jsonObject(with: data)
    }

    func download() async {
        var feed = Store.read(Feed.self, Store.feed) ?? Feed()
        let place = cities.first { $0.name == city } ?? cities[0]
        let at = "latitude=\(place.lat)&longitude=\(place.lon)"
        if feed.weather?.city != place.name { feed.weather = nil; feed.air = nil }

        if let root = await json("https://api.open-meteo.com/v1/forecast?\(at)&current=temperature_2m,relative_humidity_2m,apparent_temperature,wind_speed_10m,wind_direction_10m,pressure_msl,weather_code,is_day&hourly=temperature_2m,weather_code,precipitation_probability&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,precipitation_probability_max&timezone=auto&timeformat=unixtime&forecast_days=6") as? [String: Any],
           let current = root["current"] as? [String: Any], let hourly = root["hourly"] as? [String: Any], let daily = root["daily"] as? [String: Any] {
            func number(_ key: String) -> Double { (current[key] as? NSNumber)?.doubleValue ?? 0 }
            func list(_ block: [String: Any], _ key: String) -> [Double] { (block[key] as? [Any] ?? []).map { ($0 as? NSNumber)?.doubleValue ?? 0 } }
            var w = Weather(city: place.name, temp: number("temperature_2m"), feels: number("apparent_temperature"),
                            humidity: number("relative_humidity_2m"), wind: number("wind_speed_10m"),
                            windDirection: number("wind_direction_10m"), pressure: number("pressure_msl"),
                            code: Int(number("weather_code")), isDay: number("is_day") == 1)
            let (ht, hv, hc, hr) = (list(hourly, "time"), list(hourly, "temperature_2m"), list(hourly, "weather_code"), list(hourly, "precipitation_probability"))
            w.hours = ht.indices.filter { $0 < min(hv.count, hc.count, hr.count) }.map {
                .init(time: Date(timeIntervalSince1970: ht[$0]), temp: hv[$0], code: Int(hc[$0]), rain: hr[$0])
            }
            let d = ["time", "temperature_2m_min", "temperature_2m_max", "weather_code", "precipitation_probability_max", "uv_index_max", "sunrise", "sunset"].map { list(daily, $0) }
            let count = d.map(\.count).min() ?? 0
            w.days = (0..<count).map { i in
                .init(time: Date(timeIntervalSince1970: d[0][i]), min: d[1][i], max: d[2][i], code: Int(d[3][i]), rain: d[4][i], uv: d[5][i],
                      sunrise: Date(timeIntervalSince1970: d[6][i]), sunset: Date(timeIntervalSince1970: d[7][i]))
            }
            feed.weather = w
        }
        if let root = await json("https://air-quality-api.open-meteo.com/v1/air-quality?\(at)&current=european_aqi,pm10,pm2_5") as? [String: Any],
           let c = root["current"] as? [String: Any], let aqi = c["european_aqi"] as? NSNumber {
            feed.air = Air(aqi: aqi.doubleValue, pm10: (c["pm10"] as? NSNumber)?.doubleValue ?? 0, pm25: (c["pm2_5"] as? NSNumber)?.doubleValue ?? 0)
        }
        if let tables = await json("https://api.nbp.pl/api/exchangerates/tables/A/last/2/?format=json") as? [[String: Any]] {
            let parsed = tables.map { table in
                Dictionary((table["rates"] as? [[String: Any]] ?? []).compactMap { r -> (String, Double)? in
                    guard let code = r["code"] as? String, let mid = r["mid"] as? Double else { return nil }
                    return (code, mid)
                }, uniquingKeysWith: { a, _ in a })
            }
            for (code, value) in parsed.last ?? [:] { feed.rates[code] = Rate(value: value, previous: parsed.first?[code]) }
        }
        if let gold = await json("https://api.nbp.pl/api/cenyzlota/last/2/?format=json") as? [[String: Any]], let value = gold.last?["cena"] as? Double {
            feed.rates["XAU"] = Rate(value: value, previous: gold.first?["cena"] as? Double)
        }
        for coin in ["BTC", "ETH", "SOL", "XRP", "DOGE", "ADA", "LINK", "LTC", "AVAX", "DOT"] {
            if let root = await json("https://api.coinbase.com/v2/prices/\(coin)-PLN/spot") as? [String: Any],
               let amount = (root["data"] as? [String: Any])?["amount"] as? String, let value = Double(amount) {
                feed.rates[coin] = Rate(value: value, previous: nil)
            }
        }
        let lats = cities.map { "\($0.lat)" }.joined(separator: ","), lons = cities.map { "\($0.lon)" }.joined(separator: ",")
        if let list = await json("https://api.open-meteo.com/v1/forecast?latitude=\(lats)&longitude=\(lons)&current=temperature_2m,apparent_temperature,weather_code") as? [[String: Any]], list.count == cities.count {
            var towns: [String: CityNow] = [:]
            for (town, item) in zip(cities, list) {
                guard let c = item["current"] as? [String: Any], let t = c["temperature_2m"] as? NSNumber else { continue }
                towns[town.name] = CityNow(temp: t.doubleValue, feels: (c["apparent_temperature"] as? NSNumber)?.doubleValue ?? t.doubleValue,
                                           code: (c["weather_code"] as? NSNumber)?.intValue ?? 0)
            }
            feed.towns = towns
        }
        feed.updated = Date()
        Store.write(feed, Store.feed)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func measure() {
        var s = SystemStats()
        if let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
           let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] {
            for source in sources {
                guard let d = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                      d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                      let now = d[kIOPSCurrentCapacityKey] as? Int, let max = d[kIOPSMaxCapacityKey] as? Int, max > 0 else { continue }
                s.battery = now * 100 / max
                s.charging = d[kIOPSIsChargingKey] as? Bool ?? false
            }
        }
        if let v = try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]) {
            s.diskFree = v.volumeAvailableCapacityForImportantUsage ?? 0
            s.diskTotal = Int64(v.volumeTotalCapacity ?? 1)
        }
        s.ramTotal = Int64(ProcessInfo.processInfo.physicalMemory)
        var vm = vm_statistics64()
        var vmCount = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        _ = withUnsafeMutablePointer(to: &vm) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(vmCount)) {
            host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &vmCount) } }
        s.ramUsed = (Int64(vm.active_count) + Int64(vm.wire_count) + Int64(vm.compressor_page_count)) * Int64(getpagesize())
        var load = host_cpu_load_info()
        var loadCount = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size)
        _ = withUnsafeMutablePointer(to: &load) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(loadCount)) {
            host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &loadCount) } }
        let ticks = [load.cpu_ticks.0, load.cpu_ticks.1, load.cpu_ticks.2, load.cpu_ticks.3].map(Double.init)
        let cpu = (busy: ticks[0] + ticks[1] + ticks[3], total: ticks.reduce(0, +))
        if let last = lastCPU, cpu.total > last.total { s.cpu = (cpu.busy - last.busy) / (cpu.total - last.total) }
        lastCPU = cpu

        var received: UInt64 = 0, sent: UInt64 = 0
        var first: UnsafeMutablePointer<ifaddrs>?
        if getifaddrs(&first) == 0 {
            var pointer = first
            while let item = pointer?.pointee {
                defer { pointer = item.ifa_next }
                let name = String(cString: item.ifa_name)
                guard name.hasPrefix("en"), let address = item.ifa_addr else { continue }
                if address.pointee.sa_family == UInt8(AF_LINK), let data = item.ifa_data?.assumingMemoryBound(to: if_data.self) {
                    received += UInt64(data.pointee.ifi_ibytes); sent += UInt64(data.pointee.ifi_obytes)
                } else if address.pointee.sa_family == UInt8(AF_INET), s.ip == "—" {
                    var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    getnameinfo(address, socklen_t(address.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST)
                    s.ip = String(cString: host)
                }
            }
            freeifaddrs(first)
        }
        if let last = lastNet, received >= last.received, sent >= last.sent {
            let seconds = max(1, Date().timeIntervalSince(last.date))
            s.received = Double(received - last.received) / seconds
            s.sent = Double(sent - last.sent) / seconds
        }
        lastNet = (received, sent, Date())
        s.bootDate = Date(timeIntervalSinceNow: -ProcessInfo.processInfo.systemUptime)
        s.thermal = ProcessInfo.processInfo.thermalState.rawValue
        s.cores = ProcessInfo.processInfo.processorCount
        s.system = ProcessInfo.processInfo.operatingSystemVersionString
        Store.write(s, Store.stats)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    // Kliknięcia w widżety-skróty: pulpit://open/<nazwa z listy>
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where url.scheme == "pulpit" && url.host == "open" {
            guard let target = launchTargets[url.lastPathComponent] else { continue }
            if target.hasPrefix("http"), let web = URL(string: target) {
                NSWorkspace.shared.open(web)
            } else {
                NSWorkspace.shared.open(URL(fileURLWithPath: (target as NSString).expandingTildeInPath))
            }
        }
    }
}
