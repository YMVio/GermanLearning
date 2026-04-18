import Foundation

final class CardDeck {
    private(set) var cards: [Card] = []

    /// Loads `seed-cards.json` from the app bundle.
    ///
    /// The deck is **not** read from `B1_wortliste_complete.csv` at runtime.
    /// Regenerate `seed-cards.json` from the CSV via **Product → Build** (see the
    /// “Sync seed-cards from CSV” run script) or:
    /// `python3 ../scripts/csv_to_seed_cards.py ../B1_wortliste_complete.csv GermanLearning/seed-cards.json`
    func loadFromBundle() throws {
        let bundle = Bundle.main
        guard let url = bundle.url(forResource: "seed-cards", withExtension: "json") else {
            throw CardDeckError.missingResource("seed-cards.json")
        }

        let data = try Data(contentsOf: url)
        let decoded = try JSONDecoder().decode([Card].self, from: data)
        self.cards = decoded
    }
}

enum CardDeckError: Error {
    case missingResource(String)
}

