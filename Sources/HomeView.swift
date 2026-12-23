import SwiftUI

struct Match: Identifiable { let id = UUID(); let album: Album; let pairs: Int; let players: Int }

/// מדף אלבומים: בוחרים אלבום, גודל ומספר שחקנים, ומשחקים.
struct HomeView: View {
    @EnvironmentObject var library: Library
    @AppStorage("seenGuide") private var seenGuide = false
    @State private var picked: UUID? = nil
    @State private var pairs = 6
    @State private var players = 1
    @State private var match: Match? = nil
    @State private var editing: Album? = nil

    private var album: Album { library.all.first { $0.id == picked } ?? library.all[0] }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Button { editing = Album(title: "", items: []) } label: {
                        Label("אלבום חדש מהתמונות שלי", systemImage: "photo.badge.plus")
                            .font(.title3.bold()).frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("newAlbum")

                    Text("המדף שלנו").font(.title2.bold())
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 18) {
                            ForEach(library.all) { a in
                                Button { picked = a.id } label: { Cover(album: a, chosen: a.id == album.id) }
                                    .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 10).padding(.horizontal, 6)
                    }

                    if !album.builtIn {
                        Button("עריכת \(album.title)") { editing = album }.buttonStyle(.bordered)
                    }

                    Text("כמה זוגות?").font(.headline)
                    Picker("כמה זוגות", selection: $pairs) {
                        ForEach(sizes, id: \.self) { Text("\($0)").tag($0) }
                    }
                    .pickerStyle(.segmented)

                    Text("כמה משחקים?").font(.headline)
                    Picker("כמה משחקים", selection: $players) {
                        Text("לבד").tag(1)
                        Text("שניים").tag(2)
                        Text("שלושה").tag(3)
                    }
                    .pickerStyle(.segmented)

                    Button {
                        match = Match(album: album, pairs: min(pairs, album.items.count), players: players)
                    } label: {
                        Text("משחקים!").font(.title.bold()).frame(maxWidth: .infinity, minHeight: 64)
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("play")

                    Text("מיזם הכלים של גילעד רחמים · בחינם, בלי הרשמה ובלי פרסומות. התמונות וההקלטות נשארות בטלפון.")
                        .font(.footnote).foregroundStyle(Look.ink)
                    HStack {
                        Link("כתבו לנו", destination: URL(string: "mailto:info@hakelim.com")!)
                        Spacer()
                        Link("פרטיות", destination: URL(string: "https://hakelim.com/kelim/pratiut/")!)
                    }
                    .font(.footnote)
                }
                .padding(20)
                .foregroundStyle(Look.ink)
            }
            .background(Look.cream.ignoresSafeArea())
            .navigationTitle("זיכרון משפחתי")
            .toolbar {
                Button { seenGuide = false } label: { Image(systemName: "questionmark.circle") }
                    .accessibilityLabel("איך משחקים")
            }
        }
        .onChange(of: album.id) { _, _ in if !sizes.contains(pairs) { pairs = sizes.last ?? 3 } }
        .fullScreenCover(item: $match) { m in GameView(match: m).rtlAlbum() }
        .sheet(item: $editing) { a in EditorView(album: a) { saved in picked = saved.id }.rtlAlbum() }
    }

    private var sizes: [Int] {
        let n = album.items.count
        let steps = [3, 6, 8, 10, 12].filter { $0 <= n }
        return steps.contains(n) ? steps : steps + [n]
    }
}

/// כריכה: שלוש תמונות מודבקות בזווית, כמו באלבום אמיתי
struct Cover: View {
    let album: Album
    let chosen: Bool

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                ForEach(Array(album.items.prefix(3).enumerated().reversed()), id: \.offset) { i, item in
                    Polaroid { Face(item: item) }
                        .frame(width: 96)
                        .rotationEffect(.degrees(Double(i) * 8 - 4))
                        .offset(x: CGFloat(i) * 6)
                }
            }
            .frame(width: 128, height: 128)
            Text(album.title).font(.headline).lineLimit(1)
        }
        .padding(8)
        .frame(width: 148)
        .background(chosen ? Look.pink.opacity(0.14) : .clear, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(chosen ? Look.pink : .clear, lineWidth: 3))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("אלבום \(album.title)")
        .accessibilityAddTraits(chosen ? [.isButton, .isSelected] : .isButton)
    }
}

struct Polaroid<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(.init(top: 5, leading: 5, bottom: 14, trailing: 5))
            .background(.white)
            .shadow(color: .black.opacity(0.22), radius: 4, y: 2)
    }
}
