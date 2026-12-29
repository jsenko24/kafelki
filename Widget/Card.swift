import SwiftUI
import WidgetKit
import AppIntents

struct Card {
    var title: String
    var symbol: String
    var value = ""
    var note = ""
    var progress: Double?
    var rows: [(String, String)] = []
    var timer: ClosedRange<Date>?
    var countsDown = true
    var art: Art = .none
    var buttons: [(label: String, symbol: String, action: String)] = []
    var links: [(label: String, symbol: String, target: String)] = []

    enum Art { case none, analog(Date, TimeZone), binary(Date), month(Date), swatch(Color) }
}

enum Theme {
    case clock, date, progress, countdown, system, weather, money, counter, timer, fun, launcher
    var colors: [Color] {
        func c(_ h: UInt) -> Color { Color(red: Double(h >> 16 & 255) / 255, green: Double(h >> 8 & 255) / 255, blue: Double(h & 255) / 255) }
        let pair: (UInt, UInt) = switch self {
        case .clock: (0x1f2a44, 0x0b0f1a)
        case .date: (0x7f1d3a, 0x2a0a16)
        case .progress: (0x0f5e63, 0x06232a)
        case .countdown: (0x5b21b6, 0x1e0b45)
        case .system: (0x334155, 0x0f172a)
        case .weather: (0x1d6fb8, 0x0b2f5c)
        case .money: (0x14603a, 0x062416)
        case .counter: (0x9a4a0b, 0x3a1a04)
        case .timer: (0x9f1239, 0x3b0613)
        case .fun: (0xa21caf, 0x3b0764)
        case .launcher: (0x3730a3, 0x13104a)
        }
        return [c(pair.0), c(pair.1)]
    }
}

private struct StaticRenderKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// ImageRenderer nie umie narysować `Link`; przy robieniu obrazków rysujemy sam kafelek.
    var staticRender: Bool { get { self[StaticRenderKey.self] } set { self[StaticRenderKey.self] = newValue } }
}

struct CardContent: View {
    @Environment(\.staticRender) private var staticRender
    let card: Card
    let family: WidgetFamily

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(card.title, systemImage: card.symbol).font(.caption.weight(.semibold)).opacity(0.75).lineLimit(1)
            if listOnly {
                Spacer(minLength: 0); list; Spacer(minLength: 0)
            } else if family == .systemSmall { main } else {
                HStack(alignment: .top, spacing: 14) {
                    main
                    if !card.rows.isEmpty { list }
                }
            }
            if let p = card.progress { Bar(value: p) }
            if !card.buttons.isEmpty { buttons }
            if !card.links.isEmpty { links }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var listOnly: Bool {
        guard card.value.isEmpty, card.note.isEmpty, card.timer == nil, !card.rows.isEmpty else { return false }
        if case .none = card.art { return true }
        return false
    }

    @ViewBuilder private var main: some View {
        VStack(alignment: .leading, spacing: 2) {
            Spacer(minLength: 0)
            art
            if let range = card.timer {
                Text(timerInterval: range, countsDown: card.countsDown)
                    .font(.system(size: 34, weight: .light, design: .rounded)).monospacedDigit().minimumScaleFactor(0.5).lineLimit(1)
            } else if !card.value.isEmpty {
                Text(card.value)
                    .font(.system(size: card.value.count > 14 ? 20 : 34, weight: .semibold, design: .rounded))
                    .minimumScaleFactor(0.4).lineLimit(card.value.count > 14 ? 4 : 1)
            }
            if !card.note.isEmpty { Text(card.note).font(.caption).opacity(0.75).lineLimit(2) }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var list: some View {
        VStack(spacing: 3) {
            ForEach(Array(card.rows.prefix(family == .systemLarge ? 10 : 5).enumerated()), id: \.offset) { _, row in
                HStack {
                    Text(row.0).opacity(0.7)
                    Spacer(minLength: 4)
                    Text(row.1).fontWeight(.semibold).monospacedDigit()
                }
                .font(.caption).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private var art: some View {
        switch card.art {
        case .none: EmptyView()
        case let .analog(date, zone): Analog(date: date, zone: zone).aspectRatio(1, contentMode: .fit).frame(maxWidth: .infinity)
        case let .binary(date): Binary(date: date)
        case let .month(date): Month(date: date)
        case let .swatch(color): RoundedRectangle(cornerRadius: 10).fill(color).frame(height: 44)
        }
    }

    private var buttons: some View {
        HStack(spacing: 6) {
            ForEach(card.buttons, id: \.action) { b in
                Button(intent: ActionIntent(action: b.action)) {
                    Image(systemName: b.symbol).font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 24)
                        .background(.white.opacity(0.18), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(b.label)
            }
        }
    }

    private var links: some View {
        HStack(spacing: 8) {
            ForEach(card.links, id: \.target) { item in
                if staticRender { tile(item.label, item.symbol) } else {
                    Link(destination: URL(string: "pulpit://open/\(item.target)")!) { tile(item.label, item.symbol) }
                }
            }
        }
    }

    private func tile(_ label: String, _ symbol: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).font(.title2)
            Text(label).font(.caption2).lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct Bar: View {
    let value: Double
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.2))
                Capsule().fill(.white).frame(width: g.size.width * min(1, max(0, value)))
            }
        }
        .frame(height: 6)
    }
}

struct Analog: View {
    let date: Date
    let zone: TimeZone
    var body: some View {
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = zone
        let c = calendar.dateComponents([.hour, .minute], from: date)
        let minute = Double(c.minute ?? 0), hour = Double((c.hour ?? 0) % 12) + minute / 60
        return GeometryReader { g in
            let size = min(g.size.width, g.size.height)
            ZStack {
                Circle().stroke(.white.opacity(0.35), lineWidth: 2)
                ForEach(0..<12, id: \.self) { i in
                    Capsule().fill(.white.opacity(0.7)).frame(width: 2, height: size * 0.07)
                        .offset(y: -size * 0.41).rotationEffect(.degrees(Double(i) * 30))
                }
                hand(size * 0.27, 4).rotationEffect(.degrees(hour * 30))
                hand(size * 0.39, 2.5).rotationEffect(.degrees(minute * 6))
                Circle().fill(.white).frame(width: 6, height: 6)
            }
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    private func hand(_ length: Double, _ width: Double) -> some View {
        Capsule().fill(.white).frame(width: width, height: length).offset(y: -length / 2)
    }
}

struct Binary: View {
    let date: Date
    var body: some View {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        let digits = [(c.hour ?? 0) / 10, (c.hour ?? 0) % 10, (c.minute ?? 0) / 10, (c.minute ?? 0) % 10]
        HStack(spacing: 10) {
            ForEach(0..<4, id: \.self) { column in
                VStack(spacing: 6) {
                    ForEach([8, 4, 2, 1], id: \.self) { bit in
                        Circle().fill(.white.opacity(digits[column] & bit != 0 ? 1 : 0.18)).frame(width: 14, height: 14)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

struct Month: View {
    let date: Date
    var body: some View {
        let cal = Calendar.current
        let first = cal.dateInterval(of: .month, for: date)!.start
        let blank = (cal.component(.weekday, from: first) + 5) % 7
        let days = cal.range(of: .day, in: .month, for: date)!.count
        let today = cal.component(.day, from: date)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 1) {
            ForEach(0..<(blank + days), id: \.self) { i in
                let day = i - blank + 1
                Text(day > 0 ? "\(day)" : " ").font(.system(size: 10, weight: day == today ? .bold : .regular))
                    .frame(width: 16, height: 14)
                    .background(day == today ? Color.white.opacity(0.35) : .clear, in: Circle())
            }
        }
    }
}
