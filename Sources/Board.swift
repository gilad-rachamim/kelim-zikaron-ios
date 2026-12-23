import Foundation

/// חוקי המשחק בלבד, בלי ציור – כדי שאפשר יהיה לבדוק אותם.
struct Board {
    struct Card: Identifiable { let id: Int; let item: Item; var up = false; var found = false }
    enum Outcome: Equatable { case ignored, first, match(Item), miss }

    var cards: [Card]
    let players: Int
    var turn = 0
    var scores: [Int]
    var moves = 0
    private var open: [Int] = []

    init(items: [Item], pairs: Int, players: Int = 1, shuffle: Bool = true) {
        var chosen = shuffle ? items.shuffled() : items
        chosen = Array(chosen.prefix(pairs))
        var deck = chosen + chosen
        if shuffle { deck.shuffle() }
        cards = deck.enumerated().map { Card(id: $0.offset, item: $0.element) }
        self.players = players
        scores = Array(repeating: 0, count: players)
    }

    var waitingToHide: Bool { open.count == 2 }
    var finished: Bool { !cards.isEmpty && cards.allSatisfy(\.found) }

    mutating func flip(_ i: Int) -> Outcome {
        guard cards.indices.contains(i), open.count < 2, !cards[i].up, !cards[i].found else { return .ignored }
        cards[i].up = true
        open.append(i)
        if open.count == 1 { return .first }
        moves += 1
        let a = open[0]
        if cards[a].item.id == cards[i].item.id {
            cards[a].found = true
            cards[i].found = true
            scores[turn] += 1
            open = []
            return .match(cards[i].item)
        }
        return .miss
    }

    mutating func hideMissed() {
        guard waitingToHide else { return }
        open.forEach { cards[$0].up = false }
        open = []
        turn = (turn + 1) % players
    }
}
