import Foundation

// MARK: - Second language vocabulary & memory science (design rationale)
//
// This scheduler implements **spaced retrieval** consistent with:
//
// • **Spacing effect** — distributed practice yields more durable learning than massed
//   practice (Cepeda et al., *Psychological Bulletin*, 2006; meta-analyses on optimal spacing).
//
// • **Testing / retrieval practice effect** — actively recalling a form (quiz multiple choice,
//   flashcard self-rating) strengthens memory more than re-reading (Roediger & Karpicke,
//   *Perspectives on Psychological Science*, 2006).
//
// • **Desirable difficulties** (Bjork) — short, manageable retrieval attempts with expanding
//   intervals balance effort and long-term retention for vocabulary.
//
// The ladder uses **expanding intervals** (1d → 3d → 7d → 14d → 30d) as a transparent
// SM-2–style approximation, not a full clone of Anki’s algorithm.

/// Expanding-interval SRS for each lexical item (`CardProgress.srsStep` 0…5).
enum LearningSRS {
    /// Days until next review after a **successful** recall at the new step.
    private static let daysAfterSuccess: [Int: Double] = [
        0: 1,
        1: 1,
        2: 3,
        3: 7,
        4: 14,
        5: 30,
    ]

    /// Contribution of each card to the overall “deck mastery” bar (0…1).
    static func masteryContribution(for progress: CardProgress) -> Double {
        let step = max(0, min(5, progress.srsStep))
        return Double(step) / 5.0
    }

    /// Overall fraction mastered (0…1) across the given cards.
    static func overallMasteryFraction(cards: [Card], progress: (String) -> CardProgress?) -> Double {
        guard !cards.isEmpty else { return 0 }
        let sum = cards.reduce(0.0) { partial, card in
            partial + masteryContribution(for: progress(card.id) ?? CardProgress.fresh())
        }
        return sum / Double(cards.count)
    }

    /// Apply a retrieval outcome (quiz or flashcard). Updates counts, SRS step, and `nextDueAt`.
    static func applyRetrievalOutcome(
        progress: inout CardProgress,
        isCorrect: Bool,
        now: Date = Date()
    ) {
        progress.seenCount += 1
        progress.lastSeenAt = now

        if isCorrect {
            progress.correctCount += 1
            progress.srsStreak += 1
            let newStep = min(5, progress.srsStep + 1)
            progress.srsStep = newStep
            progress.status = newStep >= 5 ? .mastered : .learning
            let days = daysAfterSuccess[newStep] ?? 30
            progress.nextDueAt = now.addingTimeInterval(days * 24 * 3600)
        } else {
            progress.srsStreak = 0
            progress.srsStep = max(0, progress.srsStep - 2)
            progress.status = (progress.srsStep == 0 && progress.correctCount == 0) ? .new : .learning
            // Retry after a short lag; errors trigger re-encoding (desirable difficulties / retrieval repair).
            progress.nextDueAt = now.addingTimeInterval(24 * 3600)
        }
    }
}

extension CardProgress {
    /// New card with no reviews yet.
    static func fresh(now: Date = Date()) -> CardProgress {
        CardProgress(
            seenCount: 0,
            correctCount: 0,
            lastSeenAt: nil,
            nextDueAt: now,
            status: .new,
            srsStep: 0,
            srsStreak: 0
        )
    }
}
