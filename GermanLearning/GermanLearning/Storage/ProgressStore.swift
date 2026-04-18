import Foundation

enum CardStatus: String, Codable {
    case new
    case learning
    case mastered
}

struct CardProgress: Codable, Hashable {
    var seenCount: Int
    var correctCount: Int
    var lastSeenAt: Date?
    var nextDueAt: Date
    var status: CardStatus
    /// SRS ladder 0…5 — expanding review intervals (see `LearningSRS`).
    var srsStep: Int
    /// Consecutive successful retrievals at the current ladder position.
    var srsStreak: Int

    enum CodingKeys: String, CodingKey {
        case seenCount, correctCount, lastSeenAt, nextDueAt, status, srsStep, srsStreak
    }

    init(
        seenCount: Int,
        correctCount: Int,
        lastSeenAt: Date?,
        nextDueAt: Date,
        status: CardStatus,
        srsStep: Int,
        srsStreak: Int
    ) {
        self.seenCount = seenCount
        self.correctCount = correctCount
        self.lastSeenAt = lastSeenAt
        self.nextDueAt = nextDueAt
        self.status = status
        self.srsStep = srsStep
        self.srsStreak = srsStreak
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        seenCount = try c.decode(Int.self, forKey: .seenCount)
        correctCount = try c.decode(Int.self, forKey: .correctCount)
        lastSeenAt = try c.decodeIfPresent(Date.self, forKey: .lastSeenAt)
        nextDueAt = try c.decode(Date.self, forKey: .nextDueAt)
        status = try c.decode(CardStatus.self, forKey: .status)

        if let s = try c.decodeIfPresent(Int.self, forKey: .srsStep) {
            srsStep = max(0, min(5, s))
        } else {
            // Legacy: infer from old `correctCount` / `status` (pre-SRS JSON).
            if status == .mastered {
                srsStep = 5
            } else {
                srsStep = min(4, max(0, correctCount))
            }
        }
        srsStreak = try c.decodeIfPresent(Int.self, forKey: .srsStreak) ?? 0
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(seenCount, forKey: .seenCount)
        try c.encode(correctCount, forKey: .correctCount)
        try c.encodeIfPresent(lastSeenAt, forKey: .lastSeenAt)
        try c.encode(nextDueAt, forKey: .nextDueAt)
        try c.encode(status, forKey: .status)
        try c.encode(srsStep, forKey: .srsStep)
        try c.encode(srsStreak, forKey: .srsStreak)
    }
}

/// Progress storage with local persistence via `UserDefaults`.
///
/// iCloud `NSUbiquitousKeyValueStore` is **not** enabled here: it requires the
/// `com.apple.developer.ubiquity-kvstore-identifier` entitlement; using the default store
/// without it triggers “BUG IN CLIENT OF KVS” and can disrupt startup. Re-enable only after
/// adding that capability in Xcode.
final class ProgressStore {
    private let storageKey = "german_learning_progress_v1"
    private let reviewLogKey = "german_learning_review_log_v1"
    private let userDefaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    /// In-memory cache so `progress(for:)` / mastery scans do not decode JSON thousands of times per frame.
    private var cachedMap: [String: CardProgress]?
    private var cacheLoadedFromDisk = false

    /// Day-level log of reviewed **unique** cardIds. Keyed by `yyyy-MM-dd`.
    private var cachedReviewLog: [String: Set<String>]?
    private var reviewLogLoadedFromDisk = false

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    func progress(for cardId: String) -> CardProgress? {
        materializedMap()[cardId]
    }

    func upsert(cardId: String, update: (inout CardProgress) -> Void) {
        var dict = materializedMap()
        var existing = dict[cardId] ?? makeInitialProgress()
        update(&existing)
        dict[cardId] = existing
        saveDict(dict)
    }

    /// Record that a word was reviewed today (unique per day).
    func recordReviewed(cardId: String, now: Date = Date()) {
        var log = materializedReviewLog()
        let day = Self.dayKey(now)
        var set = log[day] ?? []
        set.insert(cardId)
        log[day] = set
        saveReviewLog(log)
    }

    /// Unique words reviewed over the last `days` days (including today).
    func uniqueReviewedCount(now: Date = Date(), days: Int) -> Int {
        let log = materializedReviewLog()
        guard days > 0 else { return 0 }
        var ids = Set<String>()
        for i in 0..<days {
            if let d = Calendar.current.date(byAdding: .day, value: -i, to: now) {
                let key = Self.dayKey(d)
                ids.formUnion(log[key] ?? [])
            }
        }
        return ids.count
    }

    /// Average per-card SRS mastery (0…1) across the whole deck — used for the Dashboard bar.
    func overallMasteryFraction(for cards: [Card]) -> Double {
        let dict = materializedMap()
        guard !cards.isEmpty else { return 0 }
        var sum = 0.0
        for card in cards {
            let p = dict[card.id] ?? CardProgress.fresh()
            sum += LearningSRS.masteryContribution(for: p)
        }
        return sum / Double(cards.count)
    }

    func dueCardIds(from cards: [Card], now: Date = Date(), limit: Int) -> [String] {
        let dict = materializedMap()
        var scored: [(String, Date)] = []
        scored.reserveCapacity(cards.count)

        for card in cards {
            let prog = dict[card.id]
            let dueAt = prog?.nextDueAt ?? Date.distantPast
            if dueAt <= now {
                scored.append((card.id, dueAt))
            }
        }

        // If everything is far in the future, fall back to earliest due cards.
        if scored.isEmpty {
            let earliest = cards.compactMap { card -> (String, Date)? in
                let prog = dict[card.id]
                return (card.id, prog?.nextDueAt ?? now)
            }.sorted { $0.1 < $1.1 }

            return earliest.prefix(limit).map { $0.0 }
        }

        // Prefer the most overdue cards.
        scored.sort { $0.1 < $1.1 }
        return Array(scored.prefix(limit).map { $0.0 })
    }

    private func makeInitialProgress(now: Date = Date()) -> CardProgress {
        CardProgress.fresh(now: now)
    }

    private func materializedMap() -> [String: CardProgress] {
        if cacheLoadedFromDisk, let cachedMap {
            return cachedMap
        }
        let loaded = loadDictFromDisk()
        cachedMap = loaded
        cacheLoadedFromDisk = true
        return loaded
    }

    private func invalidateCache() {
        cachedMap = nil
        cacheLoadedFromDisk = false
    }

    private func loadDictFromDisk() -> [String: CardProgress] {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return [:]
        }
        do {
            return try decoder.decode([String: CardProgress].self, from: data)
        } catch {
            return [:]
        }
    }

    private func saveDict(_ dict: [String: CardProgress]) {
        do {
            let data = try encoder.encode(dict)
            userDefaults.set(data, forKey: storageKey)
            cachedMap = dict
            cacheLoadedFromDisk = true
        } catch {
            invalidateCache()
        }
    }

    private func materializedReviewLog() -> [String: Set<String>] {
        if reviewLogLoadedFromDisk, let cachedReviewLog {
            return cachedReviewLog
        }
        let loaded = loadReviewLogFromDisk()
        cachedReviewLog = loaded
        reviewLogLoadedFromDisk = true
        return loaded
    }

    private func loadReviewLogFromDisk() -> [String: Set<String>] {
        guard let data = userDefaults.data(forKey: reviewLogKey) else { return [:] }
        do {
            let decoded = try decoder.decode([String: [String]].self, from: data)
            var result: [String: Set<String>] = [:]
            for (k, v) in decoded {
                result[k] = Set(v)
            }
            return result
        } catch {
            return [:]
        }
    }

    private func saveReviewLog(_ log: [String: Set<String>]) {
        do {
            let encoded = log.mapValues { Array($0) }
            let data = try encoder.encode(encoded)
            userDefaults.set(data, forKey: reviewLogKey)
            cachedReviewLog = log
            reviewLogLoadedFromDisk = true
        } catch {
            cachedReviewLog = nil
            reviewLogLoadedFromDisk = false
        }
    }

    private static func dayKey(_ date: Date) -> String {
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: date)
        let y = comps.year ?? 1970
        let m = comps.month ?? 1
        let d = comps.day ?? 1
        return String(format: "%04d-%02d-%02d", y, m, d)
    }
}

