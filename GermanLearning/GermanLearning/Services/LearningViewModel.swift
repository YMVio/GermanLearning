import Foundation
import Combine

@MainActor
final class LearningViewModel: ObservableObject {
    @Published private(set) var isLoaded: Bool = false
    @Published var currentFlashCard: Card?
    @Published var currentQuestion: QuizQuestion?
    @Published private(set) var syncedAt: Date?
    /// Limits flashcards and quiz to a part of speech (requires `wortart` on cards).
    @Published var wordCategoryFilter: WordCategoryFilter = .mixed
    /// Quiz answers counted this session (resets when category changes); drives the quiz progress bar.
    @Published private(set) var quizAnsweredInSession: Int = 0
    /// Deck-wide mastery 0…1 from SRS ladder (see `LearningSRS`); shown on Dashboard.
    @Published private(set) var overallLearningProgress: Double = 0
    /// Weekly unique reviewed words (context for progress on Dashboard).
    @Published private(set) var reviewedThisWeek: Int = 0
    /// Weekly goal in words (set from onboarding; default \(10/day × 5\)).
    @Published private(set) var weeklyGoal: Int = 50

    @Published var sessionSummary: SessionSummary?

    private let deck = CardDeck()
    private let progressStore = ProgressStore()
    private lazy var quizEngine = QuizEngine(progressStore: progressStore, direction: .germanToChinese)

    private var session: ActiveSession?

    /// Cards visible for the current category (or all when **Mixed**).
    var activeCards: [Card] {
        deck.cards.filter { $0.matches(categoryFilter: wordCategoryFilter) }
    }

    /// Full deck for the vocabulary list.
    var allCards: [Card] { deck.cards }

    /// Upper bound for quiz `ProgressView` (at least 4, caps at deck size).
    var quizProgressTotal: Int {
        let n = activeCards.count
        return max(4, min(n, 24))
    }

    /// Saved flashcard / quiz progress for a card.
    func progress(for cardId: String) -> CardProgress? {
        progressStore.progress(for: cardId)
    }

    func load() {
        do {
            try deck.loadFromBundle()
            currentFlashCard = pickFlashCard(now: Date())
            isLoaded = true
            syncedAt = Date()
            refreshOverallProgress()
        } catch {
            // MVP: keep simple, show empty UI.
            isLoaded = true
            refreshOverallProgress()
        }
    }

    func configureGoals(dailyGoal: Int) {
        // Weekly goal defaults to 5 days/week like many learners (50 = 10/day × 5).
        weeklyGoal = max(10, dailyGoal) * 5
        refreshOverallProgress()
    }

    private func refreshOverallProgress(now: Date = Date()) {
        overallLearningProgress = progressStore.overallMasteryFraction(for: deck.cards)
        reviewedThisWeek = progressStore.uniqueReviewedCount(now: now, days: 7)
    }

    /// Call when filter changes from UI without using the property setter loop.
    func applyWordCategoryFilter() {
        quizAnsweredInSession = 0
        currentFlashCard = pickFlashCard(now: Date())
        nextQuizQuestion()
        syncedAt = Date()
        refreshOverallProgress()
    }

    func flipAndRateFlashcard(correct: Bool) {
        guard let card = currentFlashCard else { return }
        let now = Date()
        progressStore.upsert(cardId: card.id) { prog in
            LearningSRS.applyRetrievalOutcome(progress: &prog, isCorrect: correct, now: now)
        }
        progressStore.recordReviewed(cardId: card.id, now: now)
        recordSessionReview(cardId: card.id, isCorrect: correct, now: now)
        syncedAt = Date()
        refreshOverallProgress()

        currentFlashCard = pickFlashCard(now: Date())
    }

    func nextQuizQuestion() {
        currentQuestion = quizEngine.nextQuestion(from: activeCards, now: Date())
    }

    func recordQuizAnswer(_ question: QuizQuestion, choose choice: String) {
        let isCorrect = choice == question.correctAnswer
        let now = Date()
        quizEngine.recordAnswer(question: question, isCorrect: isCorrect, now: now)
        progressStore.recordReviewed(cardId: question.cardId, now: now)
        recordSessionReview(cardId: question.cardId, isCorrect: isCorrect, now: now)
        quizAnsweredInSession = min(quizAnsweredInSession + 1, quizProgressTotal)
        syncedAt = Date()
        refreshOverallProgress()
    }

    // MARK: - Sessions (Flashcards / Quiz)

    func startSessionIfNeeded(mode: StudyMode, targetCount: Int) {
        if session?.mode == mode { return }
        session = ActiveSession(mode: mode, targetCount: max(4, targetCount))
    }

    func endSession() {
        session = nil
    }

    private func recordSessionReview(cardId: String, isCorrect: Bool, now: Date) {
        guard var s = session else { return }
        s.reviewedIds.insert(cardId)
        s.reviewedCount += 1
        if isCorrect { s.correctCount += 1 }
        s.lastReviewAt = now
        session = s

        guard s.reviewedCount >= s.targetCount else { return }
        sessionSummary = makeSummary(from: s, now: now)
        session = nil
    }

    private func makeSummary(from s: ActiveSession, now: Date) -> SessionSummary {
        let score = s.reviewedCount == 0 ? 0 : Double(s.correctCount) / Double(s.reviewedCount)
        let xp = s.correctCount * 10 + max(0, s.reviewedCount - s.correctCount) * 3
        let next = nextScheduledReviewDate(for: s.reviewedIds, now: now)
        return SessionSummary(
            mode: s.mode,
            reviewed: s.reviewedCount,
            scoreFraction: score,
            xpGained: xp,
            nextReviewAt: next
        )
    }

    private func nextScheduledReviewDate(for ids: Set<String>, now: Date) -> Date? {
        guard !ids.isEmpty else { return nil }
        var minDate: Date?
        for id in ids {
            let p = progressStore.progress(for: id)
            let d = p?.nextDueAt ?? now
            if let md = minDate {
                if d < md { minDate = d }
            } else {
                minDate = d
            }
        }
        return minDate
    }

    private func pickFlashCard(now: Date) -> Card? {
        let pool = activeCards
        guard !pool.isEmpty else { return nil }
        let ids = progressStore.dueCardIds(from: pool, now: now, limit: 10)
        let dueCards = pool.filter { ids.contains($0.id) }
        return (dueCards.isEmpty ? pool : dueCards).randomElement()
    }
}

enum StudyMode: String, Codable, CaseIterable {
    case flashcards
    case quiz
}

struct SessionSummary: Hashable, Identifiable {
    let id = UUID()
    let mode: StudyMode
    let reviewed: Int
    let scoreFraction: Double
    let xpGained: Int
    let nextReviewAt: Date?
}

private struct ActiveSession {
    let mode: StudyMode
    let targetCount: Int
    var reviewedIds: Set<String> = []
    var reviewedCount: Int = 0
    var correctCount: Int = 0
    var lastReviewAt: Date? = nil
}

