import SwiftUI

/// Dedicated screen for choosing word-set focus and flashcards vs quiz — keeps the dashboard uncluttered.
struct FocusSelectionView: View {
    @ObservedObject var viewModel: LearningViewModel
    @AppStorage("lastFocus") private var lastFocus: String = WordCategoryFilter.mixed.rawValue
    @AppStorage("lastStudyMode") private var lastStudyMode: String = StudyMode.flashcards.rawValue

    var body: some View {
        List {
            Section {
                ForEach(WordCategoryFilter.allCases) { filter in
                    focusRow(filter)
                }
            } header: {
                sectionHeader("Today's focus", subtitle: "Which words to include in your next session")
            }

            Section {
                ForEach(StudyMode.allCases, id: \.self) { mode in
                    studyModeRow(mode)
                }
            } header: {
                sectionHeader("Study format", subtitle: "Flashcards or multiple-choice quiz")
            }
        }
        #if os(macOS)
        .scrollContentBackground(.hidden)
        #endif
        .background(Color.terraBackground)
        .navigationTitle("Focus & format")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private func sectionHeader(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(TerraType.headline)
                .foregroundStyle(TerraReadable.primary)
                .textSelection(.enabled)
            Text(subtitle)
                .font(TerraType.caption)
                .foregroundStyle(TerraReadable.secondary)
                .textSelection(.enabled)
        }
        .textCase(nil)
        .padding(.top, 4)
    }

    private func focusRow(_ filter: WordCategoryFilter) -> some View {
        let selected = viewModel.wordCategoryFilter == filter
        return Button {
            viewModel.wordCategoryFilter = filter
            viewModel.applyWordCategoryFilter()
            lastFocus = filter.rawValue
        } label: {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: filter.categoryDashboardIcon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(selected ? Color.terraPrimary : Color.terraSecondary)
                    .frame(width: 28, alignment: .center)

                VStack(alignment: .leading, spacing: 6) {
                    Text(filter.title)
                        .font(.system(size: 17, weight: .semibold, design: .default))
                        .foregroundStyle(TerraReadable.primary)
                        .textSelection(.enabled)
                    Text(categorySubtitle(filter))
                        .font(TerraType.caption)
                        .foregroundStyle(TerraReadable.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                    Text("\(count(for: filter)) words")
                        .font(.system(size: 12, weight: .semibold, design: .default))
                        .foregroundStyle(Color.terraSecondary)
                        .textSelection(.enabled)
                }

                Spacer(minLength: 8)

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Color.terraPrimary)
                        .symbolRenderingMode(.hierarchical)
                }
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(rowBackground(isSelected: selected))
        .contextMenu {
            Button("Copy label") {
                PasteboardHelpers.copyString(filter.title)
            }
        }
    }

    private func studyModeRow(_ mode: StudyMode) -> some View {
        let selected = currentStudyMode == mode
        return Button {
            lastStudyMode = mode.rawValue
        } label: {
            HStack(alignment: .center, spacing: 14) {
                Image(systemName: mode.dashboardSystemImage)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(selected ? Color.terraPrimary : Color.terraSecondary)
                    .frame(width: 28, alignment: .center)

                VStack(alignment: .leading, spacing: 4) {
                    Text(mode.dashboardTitle)
                        .font(.system(size: 17, weight: .semibold, design: .default))
                        .foregroundStyle(TerraReadable.primary)
                        .textSelection(.enabled)
                    Text(mode.dashboardSubtitle)
                        .font(TerraType.caption)
                        .foregroundStyle(TerraReadable.secondary)
                        .textSelection(.enabled)
                }

                Spacer(minLength: 8)

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Color.terraPrimary)
                        .symbolRenderingMode(.hierarchical)
                }
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(rowBackground(isSelected: selected))
        .contextMenu {
            Button("Copy") {
                PasteboardHelpers.copyString(mode.dashboardTitle)
            }
        }
    }

    private func rowBackground(isSelected: Bool) -> some View {
        Group {
            if isSelected {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.terraPrimary.opacity(0.12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color.terraPrimary.opacity(0.35), lineWidth: 1)
                    )
            } else {
                Color.clear
            }
        }
    }

    private var currentStudyMode: StudyMode {
        StudyMode(rawValue: lastStudyMode) ?? .flashcards
    }

    private func count(for filter: WordCategoryFilter) -> Int {
        viewModel.allCards.filter { $0.matches(categoryFilter: filter) }.count
    }

    private func categorySubtitle(_ filter: WordCategoryFilter) -> String {
        switch filter {
        case .mixed: return "A balanced mix across your full deck"
        case .verb: return "Action words for speaking and sentence building"
        case .adjektiv: return "Describing words for nuance and detail"
        case .substantiv: return "Nouns with articles and everyday objects"
        }
    }
}
