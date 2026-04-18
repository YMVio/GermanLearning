import Foundation

struct QuizQuestion: Identifiable, Hashable {
    let id = UUID()
    let cardId: String
    let prompt: String
    let correctAnswer: String
    let choices: [String] // 4 options
}

enum QuizDirection: String, Codable, Hashable {
    case germanToChinese
    case chineseToGerman
}

final class QuizEngine {
    private let progressStore: ProgressStore
    private let direction: QuizDirection

    init(progressStore: ProgressStore, direction: QuizDirection = .germanToChinese) {
        self.progressStore = progressStore
        self.direction = direction
    }

    func nextQuestion(from cards: [Card], now: Date = Date()) -> QuizQuestion? {
        guard cards.count >= 4 else { return nil }

        // Use due cards first.
        let dueIds = progressStore.dueCardIds(from: cards, now: now, limit: min(10, cards.count))
        let dueCards = cards.filter { dueIds.contains($0.id) }
        let pool = dueCards.isEmpty ? cards : dueCards
        guard let correctCard = pool.randomElement() else { return nil }

        let correctPair = directionPair(correctCard)
        let prompt = correctPair.prompt
        let correctAnswer = correctPair.answer

        // Distractors from other cards.
        var answers = Set<String>()
        answers.insert(correctAnswer)

        var attempts = 0
        while answers.count < 4 && attempts < 500 {
            attempts += 1
            guard let otherCard = cards.randomElement(), otherCard.id != correctCard.id else { continue }
            let otherPair = directionPair(otherCard)
            answers.insert(otherPair.answer)
        }

        let choices = Array(answers).shuffled()
        guard choices.count == 4 else { return nil }

        return QuizQuestion(cardId: correctCard.id, prompt: prompt, correctAnswer: correctAnswer, choices: choices)
    }

    func recordAnswer(question: QuizQuestion, isCorrect: Bool, now: Date = Date()) {
        progressStore.upsert(cardId: question.cardId) { prog in
            LearningSRS.applyRetrievalOutcome(progress: &prog, isCorrect: isCorrect, now: now)
        }
    }

    private func directionPair(_ card: Card) -> (prompt: String, answer: String) {
        switch direction {
        case .germanToChinese:
            return (prompt: card.german, answer: card.chinese)
        case .chineseToGerman:
            return (prompt: card.chinese, answer: card.german)
        }
    }
}

