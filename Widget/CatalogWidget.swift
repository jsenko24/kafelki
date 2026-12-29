import SwiftUI
import WidgetKit

struct CardEntry: TimelineEntry { let date: Date; let card: Card }

struct CardProvider: TimelineProvider {
    let spec: Spec
    private func entry(_ date: Date) -> CardEntry { CardEntry(date: date, card: spec.card(date)) }
    func placeholder(in context: Context) -> CardEntry { entry(.now) }
    func getSnapshot(in context: Context, completion: @escaping (CardEntry) -> Void) { completion(entry(.now)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<CardEntry>) -> Void) {
        let now = Date.now
        let cal = Calendar.current
        var moments = [now]
        switch spec.refresh {
        case .minute:
            let start = cal.dateInterval(of: .minute, for: now)!.end
            moments += (0..<60).map { start.addingTimeInterval(Double($0) * 60) }
        case .hour:
            let start = cal.dateInterval(of: .hour, for: now)!.end
            moments += (0..<12).map { start.addingTimeInterval(Double($0) * 3600) }
            // Minutnik ma sam przełączyć się na „Koniec!”.
            if let end = spec.card(now).timer?.upperBound { moments.append(end) }
        case .data:
            moments += [now.addingTimeInterval(900)]
        }
        let entries = Set(moments).sorted().map(entry)
        completion(Timeline(entries: entries, policy: spec.refresh == .data ? .after(now.addingTimeInterval(1800)) : .atEnd))
    }
}

struct CardWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let spec: Spec
    let card: Card
    var body: some View {
        CardContent(card: card, family: family)
            .containerBackground(for: .widget) {
                LinearGradient(colors: spec.theme.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            }
    }
}

protocol Slot { static var index: Int { get } }

struct CatalogWidget<S: Slot>: Widget {
    var body: some WidgetConfiguration {
        let spec = catalog[S.index]
        return StaticConfiguration(kind: "pl.pulpit.\(spec.id)", provider: CardProvider(spec: spec)) { entry in
            CardWidgetView(spec: spec, card: entry.card)
        }
        .configurationDisplayName(spec.name)
        .description(spec.about)
        .supportedFamilies(spec.families)
    }
}
