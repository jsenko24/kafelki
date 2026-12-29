// Renderuje wszystkie widżety z katalogu do obrazków kontrolnych: tools/preview.sh
import SwiftUI
import WidgetKit

@main struct Preview {
    @MainActor static func main() {
        let out = CommandLine.arguments[1]
        let per = 30
        // Widżety muzyczne są poza katalogiem; ich identyfikatory podaje preview.sh.
        let kinds = catalog.map { "pl.pulpit.\($0.id)" } + CommandLine.arguments.dropFirst(2)
        print("count=\(kinds.count) unique=\(Set(kinds).count)")
        for page in 0..<((catalog.count + per - 1) / per) {
            let part = Array(catalog.dropFirst(page * per).prefix(per))
            let grid = LazyVGrid(columns: Array(repeating: GridItem(.fixed(170)), count: 6), spacing: 8) {
                ForEach(part, id: \.id) { spec in
                    let small = spec.families.contains(.systemSmall)
                    CardContent(card: spec.card(.now), family: small ? .systemSmall : .systemMedium)
                        .padding(14).frame(width: 170, height: 170)
                        .background(LinearGradient(colors: spec.theme.colors, startPoint: .top, endPoint: .bottom))
                        .clipShape(RoundedRectangle(cornerRadius: 22))
                }
            }
            .padding(10).frame(width: 1080).background(Color(white: 0.9))
            let renderer = ImageRenderer(content: grid)
            let data = NSBitmapImageRep(cgImage: renderer.cgImage!).representation(using: .png, properties: [:])!
            try! data.write(to: URL(fileURLWithPath: "\(out)/strona\(page + 1).png"))
        }
    }
}
