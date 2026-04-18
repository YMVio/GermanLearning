import SwiftUI

struct QuizView: View {
    let question: QuizQuestion?
    var activeCardCount: Int = 0
    var progressCurrent: Int = 0
    var progressTotal: Int = 1
    var onAnswer: (QuizQuestion, String) -> Void
    var onNext: () -> Void

    @State private var selectedChoice: String? = nil
    @State private var didAnswer: Bool = false
    @State private var hoveredChoice: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if let question {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Session progress")
                        .font(TerraType.caption)
                        .foregroundStyle(.secondary)
                    ProgressView(value: Double(min(progressCurrent, progressTotal)), total: Double(max(progressTotal, 1)))
                        .tint(Color.terraPrimary)

                    Text("Question \(min(progressCurrent + 1, max(progressTotal, 1))) of \(max(progressTotal, 1))")
                        .font(.system(size: 12))
                        .foregroundStyle(TerraReadable.secondary.opacity(0.8))
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(question.prompt)
                    .font(TerraType.lemma(26))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 32)
                    .padding(.bottom, 4)
                    .textSelection(.enabled)
                    .contextMenu {
                        Button("Copy question") {
                            PasteboardHelpers.copyString(question.prompt)
                        }
                    }

                VStack(alignment: .leading, spacing: 10) {
                    ForEach(question.choices, id: \.self) { choice in
                        quizRadioRow(choice: choice, question: question)
                    }
                }

                if didAnswer, let selected = selectedChoice {
                    Text(selected == question.correctAnswer ? "Correct" : "Not correct")
                        .font(TerraType.headline)
                        .foregroundStyle(selected == question.correctAnswer ? Color.terraSuccess : Color.terraError)
                        .padding(.top, 4)

                    Button {
                        selectedChoice = nil
                        didAnswer = false
                        onNext()
                    } label: {
                        Text("Next question")
                            .frame(maxWidth: .infinity)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(TerraPrimaryPillButtonStyle())
                    .padding(.top, 8)
                }
            } else if activeCardCount == 0 {
                ContentUnavailableView(
                    "No cards",
                    systemImage: "tray",
                    description: Text("No cards in this category. Try Mixed or add wortart to your deck.")
                )
            } else if activeCardCount < 4 {
                ContentUnavailableView(
                    "Need at least 4 cards",
                    systemImage: "rectangle.stack",
                    description: Text("This category only has \(activeCardCount) card(s). Switch to Mixed or add more words.")
                )
            } else {
                ProgressView()
                    .tint(Color.terraPrimary)
            }
        }
        .padding(.vertical, 4)
        .onChange(of: question?.id) { _, _ in
            selectedChoice = nil
            didAnswer = false
        }
    }

    private func quizRadioRow(choice: String, question: QuizQuestion) -> some View {
        let isSelected = selectedChoice == choice
        let isCorrect = didAnswer && choice == question.correctAnswer
        let isWrong = didAnswer && isSelected && choice != question.correctAnswer
        let isHovered = hoveredChoice == choice && !didAnswer

        return Button {
            guard !didAnswer else { return }
            selectedChoice = choice
            didAnswer = true
            onAnswer(question, choice)
        } label: {
            ZStack(alignment: .leading) {
                if didAnswer, (isSelected || isCorrect) {
                    Rectangle()
                        .fill(isCorrect ? Color.terraSuccess : (isWrong ? Color.terraError : Color.terraPrimary))
                        .frame(width: 3)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                } else if isSelected {
                    Rectangle()
                        .fill(Color.terraPrimary)
                        .frame(width: 3)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: radioIcon(isSelected: isSelected, isCorrect: isCorrect, isWrong: isWrong))
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(radioColor(isCorrect: isCorrect, isWrong: isWrong, isSelected: isSelected))
                    Text(choice)
                        .font(TerraType.body)
                        .multilineTextAlignment(.leading)
                        .foregroundStyle(TerraReadable.primary)
                        .textSelection(.enabled)
                    Spacer(minLength: 0)
                }
                .padding(14)
                .padding(.leading, 6) // space for the left bar
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contextMenu {
                Button("Copy") {
                    PasteboardHelpers.copyString(choice)
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(rowBackground(isCorrect: isCorrect, isWrong: isWrong, isSelected: isSelected, isHovered: isHovered))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(rowStroke(isCorrect: isCorrect, isWrong: isWrong, isSelected: isSelected), lineWidth: 1)
            )
            .contentShape(Rectangle())
            .onHover { hovering in
                hoveredChoice = hovering ? choice : (hoveredChoice == choice ? nil : hoveredChoice)
            }
        }
        .buttonStyle(.borderless)
        .disabled(didAnswer)
        .opacity(didAnswer && !isSelected ? 0.88 : 1.0)
    }

    private func radioIcon(isSelected: Bool, isCorrect: Bool, isWrong: Bool) -> String {
        if isCorrect { return "checkmark.circle.fill" }
        if isWrong { return "xmark.circle.fill" }
        if isSelected { return "largecircle.fill.circle" }
        return "circle"
    }

    private func radioColor(isCorrect: Bool, isWrong: Bool, isSelected: Bool) -> Color {
        if isCorrect { return .terraSuccess }
        if isWrong { return .terraError }
        if isSelected { return .terraPrimary }
        return .secondary
    }

    private func rowBackground(isCorrect: Bool, isWrong: Bool, isSelected: Bool, isHovered: Bool) -> Color {
        if isCorrect { return Color.terraSuccess.opacity(0.14) }
        if isWrong { return Color.terraError.opacity(0.14) }
        if isSelected {
            // Light teal fill like the reference.
            return Color(red: 0.882, green: 0.961, blue: 0.933)
        }
        if isHovered {
            return Color.terraSurface.opacity(0.9)
        }
        return Color.terraSurface.opacity(0.65)
    }

    private func rowStroke(isCorrect: Bool, isWrong: Bool, isSelected: Bool) -> Color {
        if isCorrect { return Color.terraSuccess.opacity(0.45) }
        if isWrong { return Color.terraError.opacity(0.45) }
        if isSelected { return Color.terraPrimary.opacity(0.45) }
        return Color.terraStone.opacity(0.4)
    }
}
