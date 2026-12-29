// Obrazki do README i strony, na przykładowych danych: tools/screenshots.sh
import SwiftUI
import WidgetKit

let gap: CGFloat = 18, unit: CGFloat = 170

struct Tile: View {
    let id: String
    var wide = false
    var body: some View {
        let spec = catalog.first { $0.id == id }!
        CardContent(card: spec.card(.now), family: wide ? .systemMedium : .systemSmall)
            .padding(16).frame(width: wide ? unit * 2 + gap : unit, height: unit)
            .background(LinearGradient(colors: spec.theme.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.35), radius: 12, y: 8)
    }
}

/// Zmyślony utwór i narysowana okładka, żeby nie publikować cudzych grafik.
@MainActor func cover() -> NSImage {
    let art = ZStack {
        LinearGradient(colors: [.orange, .pink, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
        Circle().stroke(.white.opacity(0.8), lineWidth: 14).frame(width: 190)
        Image(systemName: "waveform").font(.system(size: 90, weight: .bold)).foregroundStyle(.white)
    }
    .frame(width: 300, height: 300)
    let renderer = ImageRenderer(content: art); renderer.scale = 2
    return renderer.nsImage!
}

struct Player: View {
    let image: NSImage
    var body: some View {
        let now = NowPlaying(status: .paused, title: "Nocny tramwaj", artist: "Przykładowy zespół", duration: 214, position: 88)
        SpotifyView(entry: Entry(date: .now, now: now, artwork: image), preview: .systemMedium)
            .padding(16).frame(width: unit * 2 + gap, height: unit)
            .background(LinearGradient(colors: [Color(red: 0.07, green: 0.32, blue: 0.18), Color(red: 0.04, green: 0.05, blue: 0.06)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.35), radius: 12, y: 8)
    }
}

struct Wallpaper<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        VStack(spacing: gap) { content }
            .padding(40)
            .background(LinearGradient(colors: [Color(red: 0.11, green: 0.10, blue: 0.29), Color(red: 0.49, green: 0.23, blue: 0.93), Color(red: 0.93, green: 0.35, blue: 0.55)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
            .environment(\.staticRender, true)
            .environment(\.colorScheme, .dark)
    }
}

struct Row: View {
    let items: [(String, Bool)]
    var body: some View { HStack(spacing: gap) { ForEach(items, id: \.0) { Tile(id: $0.0, wide: $0.1) } } }
}

@main struct Screenshots {
    @MainActor static func save(_ view: some View, _ name: String) {
        let renderer = ImageRenderer(content: view); renderer.scale = 1.5
        let data = NSBitmapImageRep(cgImage: renderer.cgImage!).representation(using: .png, properties: [:])!
        try! data.write(to: URL(fileURLWithPath: "\(CommandLine.arguments[1])/\(name).png"))
    }
    @MainActor static func main() {
        let art = cover()
        // Przykładowy stan liczników i losowań.
        let d = UserDefaults.standard, today = Memory.day()
        d.set(5, forKey: "water.\(today)"); d.set(12, forKey: "pierogi.\(today)"); d.set(3, forKey: "mood.\(today)")
        d.set(1, forKey: "fun.food"); d.set(1, forKey: "food"); d.set(4, forKey: "dice")
        save(Wallpaper {
            HStack(spacing: gap) { Player(image: art); Tile(id: "clock.analog"); Tile(id: "date.month"); Tile(id: "weather.now") }
            Row(items: [("clock.digital", false), ("weather.days", true), ("counter.water", false), ("money.crypto", true)])
            Row(items: [("mac.overview", true), ("timer.focus", false), ("count.sylwester", false), ("launch.web", true)])
        }, "hero")
        func gallery(_ name: String, _ a: [(String, Bool)], _ b: [(String, Bool)]) { save(Wallpaper { Row(items: a); Row(items: b) }, name) }
        gallery("zegary", [("clock.analog", false), ("clock.binary", false), ("clock.words", false), ("clock.world", true)],
                          [("clock.roman", false), ("clock.tokyo", false), ("date.moon", false), ("progress.year", false), ("count.longweekend", false)])
        gallery("pogoda", [("weather.now", false), ("weather.hours", true), ("weather.outfit", false), ("weather.air", false)],
                          [("weather.wind", false), ("weather.sun", false), ("town.zakopane", false), ("town.big", true)])
        gallery("pieniadze", [("money.eur", false), ("money.usd", false), ("money.xau", false), ("money.fiat", true)],
                             [("money.btc", false), ("money.amount.EUR", false), ("money.eth", false), ("money.crypto", true)])
        gallery("zabawa", [("counter.pierogi", false), ("counter.mood", false), ("fun.proverb", true), ("fun.food", false)],
                          [("timer.tea", false), ("fun.dice", false), ("fun.color", false), ("launch.social", true)])
    }
}
