import SwiftUI

/// Sidebar destinations for `NavigationSplitView`.
enum NavigationSidebarItem: String, CaseIterable, Identifiable, Hashable {
    case dashboard
    case flashcards
    case quiz
    case vocabulary

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard: return "Dashboard"
        case .flashcards: return "Flashcards"
        case .quiz: return "Quiz"
        case .vocabulary: return "Vocabulary"
        }
    }

    var systemImage: String {
        switch self {
        case .dashboard: return "house"
        case .flashcards: return "text.book.closed"
        case .quiz: return "questionmark.circle"
        case .vocabulary: return "book"
        }
    }
}
