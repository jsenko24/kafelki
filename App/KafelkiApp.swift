import SwiftUI
import ServiceManagement
import WidgetKit

@main
struct KafelkiApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var spotify = Spotify()
    @StateObject private var feeds = Feeds()
    @State private var atLogin = SMAppService.mainApp.status == .enabled

    var body: some Scene {
        MenuBarExtra("Kafelki", systemImage: "square.grid.2x2.fill") {
            Text(spotify.summary)
            Button("Odśwież widżety") { spotify.refresh(force: true); feeds.refresh() }
            Picker("Miasto dla pogody", selection: $feeds.city) {
                ForEach(cities, id: \.name) { Text($0.name).tag($0.name) }
            }
            Divider()
            Text("Dodawanie: prawy klik na pulpicie → Edytuj widżety → Kafelki")
            Toggle("Uruchamiaj przy logowaniu", isOn: Binding(get: { atLogin }, set: { on in
                try? on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                atLogin = SMAppService.mainApp.status == .enabled
            }))
            Button("Zakończ Kafelki") { NSApp.terminate(nil) }
        }
    }
}
