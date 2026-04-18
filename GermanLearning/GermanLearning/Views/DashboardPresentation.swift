import Foundation

// Shared copy for dashboard + focus picker (single source of titles, subtitles, icons).

extension WordCategoryFilter {
    var categoryDashboardIcon: String {
        switch self {
        case .mixed: return "square.grid.2x2"
        case .verb: return "figure.walk"
        case .adjektiv: return "textformat.abc"
        case .substantiv: return "books.vertical"
        }
    }
}

extension StudyMode {
    var dashboardTitle: String {
        switch self {
        case .flashcards: return "Flashcards"
        case .quiz: return "Quiz"
        }
    }

    var dashboardSubtitle: String {
        switch self {
        case .flashcards: return "Flip, recall, and rate each card"
        case .quiz: return "Multiple choice for quick retrieval practice"
        }
    }

    var dashboardSystemImage: String {
        switch self {
        case .flashcards: return "text.book.closed"
        case .quiz: return "questionmark.circle"
        }
    }
}
