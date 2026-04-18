import SwiftUI

/// All vocabulary with flashcard / quiz progress (Terra styling).
struct VocabularyListView: View {
    @ObservedObject var viewModel: LearningViewModel

    private var sortedCards: [Card] {
        viewModel.allCards.sorted {
            $0.german.localizedCaseInsensitiveCompare($1.german) == .orderedAscending
        }
    }

    var body: some View {
        Group {
            #if os(macOS)
            // SwiftUI `Table` offers limited control over strict zebra striping and column separators.
            // Use a 2-column List so we can guarantee even/odd backgrounds independent of state.
            VStack(spacing: 0) {
                headerRow
                Divider()
                    .opacity(0.7)

                List(Array(sortedCards.enumerated()), id: \.element.id) { idx, card in
                    HStack(spacing: 0) {
                        wordColumn(card)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.trailing, 12)

                        Rectangle()
                            .fill(Color.terraStone.opacity(0.55))
                            .frame(width: 1)
                            .padding(.vertical, 8)

                        Text(progressLabel(for: card))
                            .font(TerraType.body)
                            .foregroundStyle(progressColor(for: card))
                            .frame(width: 220, alignment: .leading)
                            .padding(.leading, 12)
                            .textSelection(.enabled)
                    }
                    .padding(.vertical, 8)
                    .listRowInsets(EdgeInsets(top: 0, leading: 14, bottom: 0, trailing: 14))
                    .listRowBackground(zebraColor(for: idx))
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
            #else
            List(sortedCards) { card in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    wordColumn(card)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(progressLabel(for: card))
                        .font(TerraType.body)
                        .fontWeight(.medium)
                        .foregroundStyle(progressColor(for: card))
                        .multilineTextAlignment(.trailing)
                        .textSelection(.enabled)
                }
                .padding(.vertical, 6)
            }
            .listStyle(.insetGrouped)
            #endif
        }
        .background(Color.terraBackground)
        .navigationTitle("Vocabulary")
    }

    #if os(macOS)
    private var headerRow: some View {
        HStack(spacing: 0) {
            Text("Word")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(TerraReadable.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 10)
                .padding(.horizontal, 14)

            Rectangle()
                .fill(Color.terraStone.opacity(0.55))
                .frame(width: 1)
                .padding(.vertical, 6)

            Text("Progress")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(TerraReadable.secondary)
                .frame(width: 220, alignment: .leading)
                .padding(.vertical, 10)
                .padding(.horizontal, 14)
        }
        .background(Color.terraSurface.opacity(0.85))
    }

    private func zebraColor(for index: Int) -> Color {
        // Strict even/odd striping independent of learning state (Issue 17).
        index.isMultiple(of: 2) ? Color.clear : Color.terraSurface.opacity(0.55)
    }
    #endif

    @ViewBuilder
    private func wordColumn(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(card.german)
                .font(TerraType.lemma(16, weight: .semibold))
                .textSelection(.enabled)
            Text(card.chinese)
                .font(TerraType.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .textSelection(.enabled)
        }
        .contextMenu {
            Button("Copy German") {
                PasteboardHelpers.copyString(card.german)
            }
            Button("Copy Chinese") {
                PasteboardHelpers.copyString(card.chinese)
            }
            Button("Copy both") {
                PasteboardHelpers.copyString("\(card.german) — \(card.chinese)")
            }
        }
    }

    private func progressLabel(for card: Card) -> String {
        guard let p = viewModel.progress(for: card.id) else {
            return "Not studied yet"
        }
        if p.srsStep >= 5 || p.status == .mastered {
            return "Mature (SRS 5/5)"
        }
        if p.seenCount == 0 {
            return "New"
        }
        let wrongHints = max(0, p.seenCount - p.correctCount)
        if wrongHints > 0 {
            return "Learning · step \(p.srsStep)/5 · needs practice"
        }
        return "Learning · step \(p.srsStep)/5"
    }

    private func progressColor(for card: Card) -> Color {
        guard let p = viewModel.progress(for: card.id) else {
            return TerraReadable.secondary.opacity(0.55)
        }
        if p.srsStep >= 5 || p.status == .mastered {
            return .terraPrimary
        }
        if p.seenCount == 0 {
            return TerraReadable.secondary.opacity(0.7)
        }
        let wrongHints = max(0, p.seenCount - p.correctCount)
        if wrongHints > 0 {
            // Needs attention (amber/coral).
            return Color.terraError
        }
        return p.srsStep >= 3 ? Color.terraAccent : TerraReadable.primary
    }
}
