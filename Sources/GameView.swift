import SwiftUI

struct GameView: View {
    let match: Match
    @Environment(\.dismiss) private var dismiss
    @StateObject private var voice = Voice()
    @State private var board: Board
    @State private var developed: Item? = nil
    @State private var buzz = 0

    init(match: Match) {
        self.match = match
        _board = State(initialValue: Board(items: match.album.items, pairs: match.pairs, players: match.players))
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Button("סגור") { dismiss() }.buttonStyle(.bordered)
                Spacer()
                Text("ניסיונות: \(board.moves)").font(.headline)
            }
            if match.players > 1 {
                HStack {
                    ForEach(0..<match.players, id: \.self) { p in
                        Text("שחקן \(p + 1): \(board.scores[p])")
                            .font(.headline)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(board.turn == p ? Look.pink : .white, in: Capsule())
                            .foregroundStyle(board.turn == p ? .white : Look.ink)
                    }
                }
            }
            GeometryReader { geo in
                let columns = Self.columns(board.cards.count, in: geo.size)
                let rows = (board.cards.count + columns - 1) / columns
                let side = min((geo.size.width - CGFloat(columns - 1) * 8) / CGFloat(columns),
                               (geo.size.height - CGFloat(rows - 1) * 8) / CGFloat(rows))
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(max(side, 30)), spacing: 8), count: columns), spacing: 8) {
                    ForEach(board.cards) { card in tile(card, side: max(side, 30)) }
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .padding(16)
        .foregroundStyle(Look.ink)
        .background(Look.cream.ignoresSafeArea())
        .overlay { if let developed { reveal(developed) } }
        .overlay { if board.finished && developed == nil { end } }
        .sensoryFeedback(.success, trigger: buzz)
    }

    private func tile(_ card: Board.Card, side: CGFloat) -> some View {
        Button { tap(card.id) } label: {
            ZStack {
                if card.up {
                    Polaroid { Face(item: card.item) }.opacity(card.found ? 0.55 : 1)
                } else {
                    RoundedRectangle(cornerRadius: 10).fill(Look.pink.gradient)
                    Image(systemName: "camera.fill").font(.system(size: side * 0.3)).foregroundStyle(.white.opacity(0.9))
                }
            }
            .frame(width: side, height: side)
            .rotation3DEffect(.degrees(card.up ? 0 : 180), axis: (0, 1, 0))
            .scaleEffect(x: card.up ? 1 : -1)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.25), value: card.up)
        .accessibilityIdentifier("card\(card.id)")
        .accessibilityLabel(card.up ? (card.item.name.isEmpty ? "תמונה" : card.item.name) : "קלף \(card.id + 1) הפוך")
    }

    private func tap(_ i: Int) {
        switch board.flip(i) {
        case .match(let item):
            buzz += 1
            voice.play(item)
            // רגע ה"פיתוח": הזוג שנמצא עולה בגדול
            if !item.name.isEmpty || Library.hasVoice(item) {
                developed = item
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 1_600_000_000)
                    if developed?.id == item.id { developed = nil }
                }
            }
        case .miss:
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                board.hideMissed()
            }
        default: break
        }
    }

    private func reveal(_ item: Item) -> some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack {
                Face(item: item).frame(width: 230)
                Text(item.name).font(.largeTitle.bold()).foregroundStyle(Look.ink).padding(.top, 6)
            }
            .padding(16)
            .background(.white)
            .rotationEffect(.degrees(-3))
        }
        .onTapGesture { developed = nil }
        .transition(.opacity)
    }

    private var end: some View {
        let best = board.scores.max() ?? 0
        let winners = board.scores.indices.filter { board.scores[$0] == best }.map { "\($0 + 1)" }
        return VStack(spacing: 16) {
            Text("🎉").font(.system(size: 70))
            Text(match.players == 1 ? "מצאתם את כולם!" : winners.count > 1 ? "תיקו!" : "שחקן \(winners[0]) ניצח!")
                .font(.largeTitle.bold()).multilineTextAlignment(.center)
            Text("\(board.moves) ניסיונות").font(.title3)
            Button("עוד סיבוב") { board = Board(items: match.album.items, pairs: match.pairs, players: match.players) }
                .buttonStyle(.borderedProminent).controlSize(.large)
            Button("חזרה למדף") { dismiss() }.controlSize(.large)
        }
        .padding(30)
        .background(.white, in: RoundedRectangle(cornerRadius: 22))
        .shadow(radius: 20)
        .padding(20)
    }

    static func columns(_ count: Int, in size: CGSize) -> Int {
        var best = 2
        var bestSide: CGFloat = 0
        for c in 2...8 {
            let r = (count + c - 1) / c
            let side = min(size.width / CGFloat(c), size.height / CGFloat(r))
            if side > bestSide { bestSide = side; best = c }
        }
        return best
    }
}
