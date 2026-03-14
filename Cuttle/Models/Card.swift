// Card.swift
// CuttleClash

import Foundation

// MARK: - Suit
enum Suit: Int, Codable, Comparable, CaseIterable, Sendable {
    case clubs = 0
    case diamonds = 1
    case hearts = 2
    case spades = 3

    static func < (lhs: Suit, rhs: Suit) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var symbol: String {
        switch self {
        case .clubs: return "♣"
        case .diamonds: return "♦"
        case .hearts: return "♥"
        case .spades: return "♠"
        }
    }

    var name: String {
        switch self {
        case .clubs: return "Clubs"
        case .diamonds: return "Diamonds"
        case .hearts: return "Hearts"
        case .spades: return "Spades"
        }
    }

    var color: CardColor {
        switch self {
        case .clubs, .spades: return .black
        case .diamonds, .hearts: return .red
        }
    }

    enum CardColor: Sendable {
        case red, black
    }
}

// MARK: - Rank
enum Rank: Int, Codable, Comparable, CaseIterable, Sendable {
    case ace = 1
    case two = 2
    case three = 3
    case four = 4
    case five = 5
    case six = 6
    case seven = 7
    case eight = 8
    case nine = 9
    case ten = 10
    case jack = 11
    case queen = 12
    case king = 13

    static func < (lhs: Rank, rhs: Rank) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var pointValue: Int {
        switch self {
        case .ace: return 1
        case .jack, .queen, .king: return 0
        default: return rawValue
        }
    }

    var displayName: String {
        switch self {
        case .ace: return "A"
        case .jack: return "J"
        case .queen: return "Q"
        case .king: return "K"
        default: return "\(rawValue)"
        }
    }

    var fullName: String {
        switch self {
        case .ace: return "Ace"
        case .jack: return "Jack"
        case .queen: return "Queen"
        case .king: return "King"
        default: return "\(rawValue)"
        }
    }

    var canBePointCard: Bool {
        rawValue >= 1 && rawValue <= 10
    }

    var canBeOneOff: Bool {
        switch self {
        case .ace, .two, .three, .four, .five, .six, .seven, .nine: return true
        default: return false
        }
    }

    var canBePermanent: Bool {
        switch self {
        case .eight, .jack, .queen, .king: return true
        default: return false
        }
    }
}

// MARK: - Card
struct Card: Identifiable, Codable, Equatable, Hashable, Sendable {
    let id: UUID
    let rank: Rank
    let suit: Suit

    init(rank: Rank, suit: Suit, id: UUID = UUID()) {
        self.id = id
        self.rank = rank
        self.suit = suit
    }

    var displayName: String {
        "\(rank.displayName)\(suit.symbol)"
    }

    var fullName: String {
        "\(rank.fullName) of \(suit.name)"
    }

    var pointValue: Int {
        rank.pointValue
    }

    /// Returns true if this card can scuttle the target card
    func canScuttle(_ target: Card) -> Bool {
        guard rank.canBePointCard && target.rank.canBePointCard else { return false }
        if rank.rawValue > target.rank.rawValue { return true }
        if rank.rawValue == target.rank.rawValue && suit > target.suit { return true }
        return false
    }

    /// Compare by rank then suit for sorting display
    static func displayOrder(_ a: Card, _ b: Card) -> Bool {
        if a.rank == b.rank { return a.suit < b.suit }
        return a.rank < b.rank
    }
}

// MARK: - Deck
struct Deck: Sendable, Codable, Equatable {
    private(set) var cards: [Card]

    static func standard() -> Deck {
        var cards: [Card] = []
        for suit in Suit.allCases {
            for rank in Rank.allCases {
                cards.append(Card(rank: rank, suit: suit))
            }
        }
        return Deck(cards: cards)
    }

    mutating func shuffle() {
        cards.shuffle()
    }

    mutating func draw() -> Card? {
        guard !cards.isEmpty else { return nil }
        return cards.removeFirst()
    }

    mutating func drawMultiple(_ count: Int) -> [Card] {
        var drawn: [Card] = []
        for _ in 0..<count {
            if let card = draw() {
                drawn.append(card)
            }
        }
        return drawn
    }

    var isEmpty: Bool { cards.isEmpty }
    var count: Int { cards.count }

    mutating func placeOnTop(_ card: Card) {
        cards.insert(card, at: 0)
    }
}
