import SwiftUI

struct FlashcardsStudyView: View {
    @ObservedObject var viewModel: LearningViewModel
    var dailyGoal: Int = 10

    var body: some View {
        // Keep flashcards (including rating buttons) OUT of ScrollView — nested Buttons inside
        // ScrollView often fail hit testing in AppKit-backed SwiftUI.
        VStack(spacing: 20) {
            categoryPicker

            Group {
                if let card = viewModel.currentFlashCard {
                    FlashcardView(card: card) { correct in
                        viewModel.startSessionIfNeeded(mode: .flashcards, targetCount: dailyGoal)
                        viewModel.flipAndRateFlashcard(correct: correct)
                    }
                } else if viewModel.isLoaded {
                    ContentUnavailableView(
                        "No cards",
                        systemImage: "tray",
                        description: Text("No cards match “\(viewModel.wordCategoryFilter.title)”. Try Mixed or add wortart to your deck.")
                    )
                    .frame(maxWidth: 420)
                } else {
                    ProgressView()
                }
            }
            .frame(maxWidth: .infinity)

            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(maxWidth: 900)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.terraBackground)
        .navigationTitle("Flashcards")
        .onAppear {
            viewModel.startSessionIfNeeded(mode: .flashcards, targetCount: dailyGoal)
        }
        .onChange(of: viewModel.wordCategoryFilter) { _, _ in
            viewModel.applyWordCategoryFilter()
        }
    }

    private var categoryPicker: some View {
        Picker("Category", selection: $viewModel.wordCategoryFilter) {
            ForEach(WordCategoryFilter.allCases) { filter in
                Text(filter.title).tag(filter)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .frame(maxWidth: 560)
        .padding(5)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.terraSurface)
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.terraStone.opacity(0.45), lineWidth: 1)
        )
    }
}

struct QuizStudyView: View {
    @ObservedObject var viewModel: LearningViewModel
    var dailyGoal: Int = 10

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            categoryPicker

            QuizView(
                question: viewModel.currentQuestion,
                activeCardCount: viewModel.activeCards.count,
                progressCurrent: viewModel.quizAnsweredInSession,
                progressTotal: viewModel.quizProgressTotal,
                onAnswer: { question, choice in
                    viewModel.startSessionIfNeeded(mode: .quiz, targetCount: dailyGoal)
                    viewModel.recordQuizAnswer(question, choose: choice)
                },
                onNext: {
                    viewModel.nextQuizQuestion()
                }
            )

            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(maxWidth: 720)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.terraBackground)
        .navigationTitle("Quiz")
        .onAppear {
            viewModel.startSessionIfNeeded(mode: .quiz, targetCount: dailyGoal)
            viewModel.nextQuizQuestion()
        }
        .onChange(of: viewModel.wordCategoryFilter) { _, _ in
            viewModel.applyWordCategoryFilter()
        }
    }

    private var categoryPicker: some View {
        Picker("Category", selection: $viewModel.wordCategoryFilter) {
            ForEach(WordCategoryFilter.allCases) { filter in
                Text(filter.title).tag(filter)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .frame(maxWidth: 560)
        .padding(5)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.terraSurface)
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.terraStone.opacity(0.45), lineWidth: 1)
        )
    }
}
