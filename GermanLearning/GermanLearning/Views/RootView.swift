import SwiftUI

/// Terra-themed shell: sidebar navigation + detail `NavigationStack`.
struct RootView: View {
    @StateObject private var viewModel = LearningViewModel()
    @State private var sidebarSelection: NavigationSidebarItem? = .dashboard
    @AppStorage("hasOnboarded") private var hasOnboarded: Bool = false
    @AppStorage("userName") private var userName: String = ""
    @AppStorage("dailyGoal") private var dailyGoal: Int = 10
    @AppStorage("lastStudyMode") private var lastStudyMode: String = StudyMode.flashcards.rawValue
    @State private var isShowingSummary: Bool = false

    var body: some View {
        if !hasOnboarded || userName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            OnboardingView(
                userName: userName,
                dailyGoal: dailyGoal
            ) { name, goal in
                userName = name
                dailyGoal = goal
                hasOnboarded = true
                viewModel.configureGoals(dailyGoal: goal)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.terraBackground)
        } else {
        NavigationSplitView {
            List {
                ForEach(NavigationSidebarItem.allCases) { item in
                    Button {
                        sidebarSelection = item
                    } label: {
                        Label(item.title, systemImage: item.systemImage)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(sidebarSelection == item ? Color.terraPrimary : TerraReadable.primary)
                    .listRowBackground(
                        sidebarSelection == item ? Color.terraPrimary.opacity(0.14) : Color.clear
                    )
                }
            }
            .listStyle(.sidebar)
            #if os(macOS)
            .scrollContentBackground(.hidden)
            #endif
            // Solid cream: vibrancy + `.primary` on `List` often yields unreadable labels on macOS.
            .background(Color.terraBackground)
            .navigationTitle("German Learning")
            .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 260)
        } detail: {
            NavigationStack {
                detailContent
                    .id(sidebarSelection)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.terraBackground)
            }
            #if os(macOS)
            // Avoid a zero- or ultra-narrow detail column (blank-looking content area).
            .navigationSplitViewColumnWidth(min: 520, ideal: 800, max: .infinity)
            .frame(minWidth: 520, minHeight: 480)
            #endif
        }
        // Global tint can wash out `List` / `Label` contrast on macOS; tint controls explicitly instead.
        .onAppear {
            if !viewModel.isLoaded {
                viewModel.load()
            }
            if viewModel.currentQuestion == nil {
                viewModel.nextQuizQuestion()
            }
            viewModel.configureGoals(dailyGoal: dailyGoal)
        }
        .onChange(of: sidebarSelection) { _, newValue in
            // Persist last-used study mode for the Dashboard CTA.
            switch newValue {
            case .flashcards:
                lastStudyMode = StudyMode.flashcards.rawValue
            case .quiz:
                lastStudyMode = StudyMode.quiz.rawValue
            default:
                break
            }
        }
        .onChange(of: viewModel.sessionSummary) { _, newValue in
            isShowingSummary = newValue != nil
        }
        .sheet(isPresented: $isShowingSummary) {
            if let summary = viewModel.sessionSummary {
                SessionSummaryView(summary: summary) {
                    viewModel.sessionSummary = nil
                    viewModel.endSession()
                }
                .frame(minWidth: 520, minHeight: 420)
                .background(Color.terraBackground)
            }
        }
        }
    }

    @ViewBuilder
    private var detailContent: some View {
        switch sidebarSelection {
        case .dashboard:
            DashboardView(
                viewModel: viewModel,
                userName: userName,
                dailyGoal: dailyGoal,
                onStartStudying: { mode in
                    switch mode {
                    case .flashcards:
                        sidebarSelection = .flashcards
                    case .quiz:
                        sidebarSelection = .quiz
                    }
                }
            )
        case .flashcards:
            FlashcardsStudyView(viewModel: viewModel, dailyGoal: dailyGoal)
        case .quiz:
            QuizStudyView(viewModel: viewModel, dailyGoal: dailyGoal)
        case .vocabulary:
            VocabularyListView(viewModel: viewModel)
        case .none:
            ContentUnavailableView(
                "Select a section",
                systemImage: "sidebar.left",
                description: Text("Choose Dashboard, Flashcards, Quiz, or Vocabulary in the sidebar.")
            )
            .foregroundStyle(TerraReadable.primary)
        }
    }
}
