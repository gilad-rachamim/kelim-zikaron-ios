import SwiftUI

/// תמונה אחת באלבום: צילום מהטלפון או ציור מובנה, ואפשר שם וקול.
struct Item: Codable, Identifiable, Equatable {
    var id = UUID()
    var emoji: String? = nil
    var name: String = ""
}

struct Album: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var items: [Item]
    var builtIn = false

    static let samples: [Album] = [
        Album(title: "חיות", items: make(["🦁", "🐘", "🦒", "🐢", "🦋", "🐬", "🦉", "🐝", "🐰", "🦊", "🐸", "🐧"],
                                          ["אריה", "פיל", "ג׳ירפה", "צב", "פרפר", "דולפין", "ינשוף", "דבורה", "ארנב", "שועל", "צפרדע", "פינגווין"]), builtIn: true),
        Album(title: "שולחן שבת", items: make(["🕯️", "🍷", "🍞", "🐟", "🍲", "🌿", "🍇", "🍰", "📖", "🎶", "🌙", "✨"],
                                              ["נרות", "יין", "חלה", "דג", "מרק", "בשמים", "ענבים", "עוגה", "חומש", "זמירות", "לבנה", "כוכבים"]), builtIn: true),
    ]

    private static func make(_ emoji: [String], _ names: [String]) -> [Item] {
        zip(emoji, names).map { Item(emoji: $0.0, name: $0.1) }
    }
}

@MainActor
final class Library: ObservableObject {
    @Published var albums: [Album] = []
    static let minPhotos = 3
    static let maxPhotos = 12

    nonisolated static var root: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    static func photoURL(_ item: Item) -> URL { root.appendingPathComponent("\(item.id.uuidString).jpg") }
    static func voiceURL(_ item: Item) -> URL { root.appendingPathComponent("\(item.id.uuidString).m4a") }
    static func hasVoice(_ item: Item) -> Bool { FileManager.default.fileExists(atPath: voiceURL(item).path) }
    private var index: URL { Self.root.appendingPathComponent("albums.json") }

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.environment["UITEST_RESET"] != nil {
            try? FileManager.default.removeItem(at: index)
        }
        #endif
        if let data = try? Data(contentsOf: index), let saved = try? JSONDecoder().decode([Album].self, from: data) {
            albums = saved
        }
    }

    var all: [Album] { albums + Album.samples }

    func save(_ album: Album) {
        if let i = albums.firstIndex(where: { $0.id == album.id }) { albums[i] = album } else { albums.insert(album, at: 0) }
        persist()
    }

    func delete(_ album: Album) {
        album.items.forEach(Self.deleteFiles)
        albums.removeAll { $0.id == album.id }
        persist()
    }

    static func deleteFiles(_ item: Item) {
        try? FileManager.default.removeItem(at: photoURL(item))
        try? FileManager.default.removeItem(at: voiceURL(item))
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(albums) { try? data.write(to: index, options: .atomic) }
    }

    /// מקטינים את התמונה לפני השמירה, כדי שהאלבום יישאר קל
    static func store(photo data: Data, for item: Item) -> Bool {
        guard let image = UIImage(data: data) else { return false }
        let side = min(image.size.width, image.size.height)
        guard side > 0 else { return false }
        let out = min(side, 700)
        let scale = out / side
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let square = UIGraphicsImageRenderer(size: CGSize(width: out, height: out), format: format).image { _ in
            image.draw(in: CGRect(x: (out - image.size.width * scale) / 2, y: (out - image.size.height * scale) / 2,
                                  width: image.size.width * scale, height: image.size.height * scale))
        }
        guard let jpg = square.jpegData(compressionQuality: 0.85) else { return false }
        return (try? jpg.write(to: photoURL(item), options: .atomic)) != nil
    }
}

/// פניו של קלף: צילום או ציור
struct Face: View {
    let item: Item
    var body: some View {
        GeometryReader { geo in
            if let emoji = item.emoji {
                Text(emoji).font(.system(size: geo.size.width * 0.66)).frame(width: geo.size.width, height: geo.size.height)
            } else if let image = UIImage(contentsOfFile: Library.photoURL(item).path) {
                Image(uiImage: image).resizable().scaledToFill().frame(width: geo.size.width, height: geo.size.height).clipped()
            } else {
                Image(systemName: "photo").resizable().scaledToFit().padding().foregroundStyle(.gray)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
