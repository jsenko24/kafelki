import SwiftUI
import WidgetKit
import AppIntents

struct Entry: TimelineEntry {
    let date: Date
    let now: NowPlaying?
    let artwork: NSImage?
}

struct Provider: TimelineProvider {
    private var sample: Entry {
        Entry(date: .now, now: NowPlaying(status: .paused, title: "Przykładowy utwór", artist: "Wykonawca", duration: 200, position: 70), artwork: nil)
    }
    private var current: Entry {
        Entry(date: .now, now: Store.load(), artwork: NSImage(contentsOf: Store.artwork))
    }
    func placeholder(in context: Context) -> Entry { sample }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(context.isPreview ? sample : current)
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [current], policy: .after(.now.addingTimeInterval(900))))
    }
}

struct SpotifyView: View {
    @Environment(\.widgetFamily) private var systemFamily
    let entry: Entry
    var preview: WidgetFamily?
    private var family: WidgetFamily { preview ?? systemFamily }

    private var now: NowPlaying { entry.now ?? NowPlaying(status: .notRunning) }
    private var hasTrack: Bool { now.status == .playing || now.status == .paused }
    private var headline: String {
        if entry.now == nil { return "Otwórz Kafelki" }
        return switch now.status {
        case .playing, .paused: now.title
        case .stopped: "Nic nie gra"
        case .notRunning: "Spotify zamknięte"
        case .noPermission: "Brak zgody na Spotify"
        }
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                VStack(alignment: .leading, spacing: 6) {
                    cover.frame(width: 54, height: 54)
                    titles
                    Spacer(minLength: 0)
                    controls
                }
            case .systemLarge:
                VStack(spacing: 10) {
                    cover.aspectRatio(1, contentMode: .fit)
                    titles
                    progress
                    controls
                }
            default:
                HStack(spacing: 14) {
                    cover.aspectRatio(1, contentMode: .fit)
                    VStack(alignment: .leading, spacing: 8) {
                        titles
                        Spacer(minLength: 0)
                        progress
                        controls
                    }
                }
            }
        }
        .foregroundStyle(.white)
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Color(red: 0.07, green: 0.32, blue: 0.18), Color(red: 0.04, green: 0.05, blue: 0.06)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    @ViewBuilder private var cover: some View {
        if hasTrack, let image = entry.artwork {
            fullColor(Image(nsImage: image).resizable())
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        } else {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.white.opacity(0.12))
                .overlay(Image(systemName: "music.note").font(.title2))
        }
    }

    // Okładka zostaje kolorowa także, gdy macOS przygasza widżety na pulpicie.
    @ViewBuilder private func fullColor(_ image: Image) -> some View {
        if #available(macOS 15.0, *) { image.widgetAccentedRenderingMode(.fullColor) } else { image }
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(headline).font(.headline).lineLimit(family == .systemSmall ? 1 : 2)
            if hasTrack { Text(now.artist).font(.caption).opacity(0.7).lineLimit(1) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var progress: some View {
        if hasTrack, now.duration > 0 {
            let start = now.updated.addingTimeInterval(-now.position)
            Group {
                if now.status == .playing {
                    ProgressView(timerInterval: start...start.addingTimeInterval(now.duration), countsDown: false,
                                 label: { EmptyView() }, currentValueLabel: { EmptyView() })
                } else {
                    Bar(value: now.position / now.duration)
                }
            }
            .progressViewStyle(.linear)
            .tint(.green)
        }
    }

    private var controls: some View {
        HStack {
            button(PreviousIntent(), "backward.fill", "Poprzedni")
            Spacer()
            button(PlayPauseIntent(), now.status == .playing ? "pause.fill" : "play.fill", "Odtwórz lub wstrzymaj")
            Spacer()
            button(NextIntent(), "forward.fill", "Następny")
        }
    }

    private func button(_ intent: some AppIntent, _ symbol: String, _ label: String) -> some View {
        Button(intent: intent) {
            Image(systemName: symbol).font(.title3).frame(width: 30, height: 24).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct SpotifyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "pl.pulpit.spotify", provider: Provider()) { SpotifyView(entry: $0) }
            .configurationDisplayName("Muzyka: Spotify")
            .description("Okładka, tytuł i sterowanie muzyką.")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct SpotifyCoverWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "pl.pulpit.spotify.cover", provider: Provider()) { entry in
            Color.clear.containerBackground(for: .widget) {
                if let image = entry.artwork, entry.now?.status == .playing || entry.now?.status == .paused {
                    Image(nsImage: image).resizable().scaledToFill()
                } else {
                    ZStack { Color.black; Image(systemName: "music.note").font(.largeTitle).foregroundStyle(.white) }
                }
            }
        }
        .configurationDisplayName("Muzyka: Sama okładka")
        .description("Okładka utworu ze Spotify na cały widżet.")
        .supportedFamilies([.systemSmall, .systemLarge])
    }
}
