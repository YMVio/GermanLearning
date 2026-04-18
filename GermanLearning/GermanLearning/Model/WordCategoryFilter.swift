import Foundation

/// Flashcard / quiz scope: which part of speech to study.
enum WordCategoryFilter: String, CaseIterable, Identifiable {
    case mixed
    case verb
    case adjektiv
    case substantiv

    var id: String { rawValue }

    var title: String {
        switch self {
        case .mixed: return "Mixed"
        case .verb: return "Verb"
        case .adjektiv: return "Adjektiv"
        case .substantiv: return "Substantiv"
        }
    }
}

/// Normalized part of speech from `Card.wortart` (DWDS-style CSV).
enum ParsedWordCategory: Equatable {
    case verb
    case adjektiv
    case substantiv
}

extension Card {
    /// Whether this row is treated as a noun for UI (gender + article).
    var isSubstantiv: Bool {
        parsedWordCategory == .substantiv
    }

    var parsedWordCategory: ParsedWordCategory? {
        guard let raw = wortart?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }
        let w = raw.lowercased()
        if w.contains("adjektiv") || w == "adj" {
            return .adjektiv
        }
        if w.contains("substantiv") || w.contains("nomen") {
            return .substantiv
        }
        if w.contains("verb") {
            return .verb
        }
        return nil
    }

    func matches(categoryFilter: WordCategoryFilter) -> Bool {
        switch categoryFilter {
        case .mixed:
            return true
        case .verb:
            return parsedWordCategory == .verb
        case .adjektiv:
            return parsedWordCategory == .adjektiv
        case .substantiv:
            return parsedWordCategory == .substantiv
        }
    }

    /// Feminine / masculine / neuter for nouns; uses `genus` then `artikel`.
    var grammaticalGender: GrammaticalGender? {
        guard isSubstantiv else { return nil }
        let g = genus?.lowercased() ?? ""
        if g.contains("fem") { return .feminine }
        if g.contains("mask") { return .masculine }
        if g.contains("neutr") { return .neuter }

        let a = artikel?.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if a == "die" { return .feminine }
        if a == "der" { return .masculine }
        if a == "das" { return .neuter }
        return nil
    }

    /// Article line under the lemma (for noun cards).
    var displayArtikel: String? {
        guard isSubstantiv else { return nil }
        if let a = artikel?.trimmingCharacters(in: .whitespacesAndNewlines), !a.isEmpty {
            return a
        }
        switch grammaticalGender {
        case .feminine: return "die"
        case .masculine: return "der"
        case .neuter: return "das"
        case nil: return nil
        }
    }
}

enum GrammaticalGender {
    case feminine
    case masculine
    case neuter
}
