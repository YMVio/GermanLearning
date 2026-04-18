import SwiftUI

/// Home: one clear session entry, readable progress cards, and focus/mode on a separate screen.
struct DashboardView: View {
    @ObservedObject var viewModel: LearningViewModel
    let userName: String
    let dailyGoal: Int
    @AppStorage("lastFocus") private var lastFocus: String = WordCategoryFilter.mixed.rawValue
    @AppStorage("lastStudyMode") private var lastStudyMode: String = StudyMode.flashcards.rawValue
    var onStartStudying: (StudyMode) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                headerBlock

                startSessionCard

                ViewThatFits(in: .horizontal) {
                    LazyVGrid(
                        columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)],
                        spacing: 14
                    ) {
                        weeklyStatCard
                        focusStatCard
                    }
                    VStack(spacing: 14) {
                        weeklyStatCard
                        focusStatCard
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .scrollIndicators(.visible)
        .background(Color.terraBackground)
        .navigationTitle("Dashboard")
        .onAppear {
            if let f = WordCategoryFilter(rawValue: lastFocus) {
                if viewModel.wordCategoryFilter != f {
                    viewModel.wordCategoryFilter = f
                    viewModel.applyWordCategoryFilter()
                }
            } else {
                lastFocus = WordCategoryFilter.mixed.rawValue
                viewModel.wordCategoryFilter = .mixed
                viewModel.applyWordCategoryFilter()
            }
        }
    }

    private var headerBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Hello, \(userName)")
                .font(TerraType.lemma(28, weight: .semibold))
                .foregroundStyle(TerraReadable.primary)
                .textSelection(.enabled)

            Text("Aim for about \(max(10, dailyGoal)) words reviewed on active study days.")
                .font(TerraType.body)
                .foregroundStyle(TerraReadable.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var startSessionCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Next session")
                .font(TerraType.overline)
                .tracking(1.6)
                .foregroundStyle(Color.terraSecondary)

            VStack(alignment: .leading, spacing: 6) {
                Text("Start Session")
                    .font(.system(size: 26, weight: .bold, design: .default))
                    .foregroundStyle(TerraReadable.primary)

                sessionSummaryLine
                    .font(TerraType.body)
                    .foregroundStyle(TerraReadable.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }

            Button {
                onStartStudying(selectedStudyMode)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "play.fill")
                    Text("Start Session")
                }
                .font(.system(size: 16, weight: .semibold, design: .default))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .contentShape(Rectangle())
            }
            .buttonStyle(TerraPrimaryRoundedButtonStyle(cornerRadius: 16))

            NavigationLink {
                FocusSelectionView(viewModel: viewModel)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Choose focus & format")
                        .font(.system(size: 14, weight: .semibold, design: .default))
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(TerraReadable.secondary)
                }
                .foregroundStyle(Color.terraPrimary)
                .padding(.vertical, 10)
                .padding(.horizontal, 4)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(24)
        .terraCard(cornerRadius: 28)
    }

    private var sessionSummaryLine: Text {
        let mode = selectedStudyMode.dashboardTitle
        let focus = selectedFocus.title
        let count = filteredCountText
        return Text("\(mode) · \(focus) · \(count)")
    }

    private var weeklyStatCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.terraSecondary)
                    .frame(width: 24, alignment: .center)
                Text("This week")
                    .font(TerraType.caption)
                    .foregroundStyle(TerraReadable.secondary)
            }

            Text("\(viewModel.reviewedThisWeek) / \(viewModel.weeklyGoal)")
                .font(.system(size: 24, weight: .semibold, design: .serif))
                .foregroundStyle(TerraReadable.primary)
                .textSelection(.enabled)

            Text("words reviewed")
                .font(TerraType.caption)
                .foregroundStyle(TerraReadable.secondary)
                .textSelection(.enabled)

            ProgressView(value: Double(viewModel.reviewedThisWeek), total: Double(max(viewModel.weeklyGoal, 1)))
                .progressViewStyle(.linear)
                .tint(Color.terraPrimary)
                .frame(height: 4)

            Text(weeklyProgressDetail)
                .font(TerraType.caption)
                .foregroundStyle(TerraReadable.secondary)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, minHeight: 168, alignment: .leading)
        .padding(20)
        .terraCard(cornerRadius: 22)
    }

    private var focusStatCard: some View {
        NavigationLink {
            FocusSelectionView(viewModel: viewModel)
        } label: {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: selectedFocus.categoryDashboardIcon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.terraSecondary)
                        .frame(width: 24, alignment: .center)
                    Text("Today's focus")
                        .font(TerraType.caption)
                        .foregroundStyle(TerraReadable.secondary)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(TerraReadable.secondary)
                }

                Text(selectedFocus.title)
                    .font(.system(size: 24, weight: .semibold, design: .serif))
                    .foregroundStyle(TerraReadable.primary)
                    .textSelection(.enabled)

                Text("\(filteredCardCount) words in this set")
                    .font(TerraType.caption)
                    .foregroundStyle(TerraReadable.secondary)
                    .textSelection(.enabled)

                Divider()
                    .opacity(0.35)

                HStack(spacing: 8) {
                    Image(systemName: selectedStudyMode.dashboardSystemImage)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.terraSecondary)
                    Text(selectedStudyMode.dashboardTitle)
                        .font(TerraType.body)
                        .foregroundStyle(TerraReadable.primary)
                        .textSelection(.enabled)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 168, alignment: .leading)
            .padding(20)
            .terraCard(cornerRadius: 22)
        }
        .buttonStyle(.plain)
    }

    private var selectedStudyMode: StudyMode {
        StudyMode(rawValue: lastStudyMode) ?? .flashcards
    }

    private var selectedFocus: WordCategoryFilter {
        viewModel.wordCategoryFilter
    }

    private var filteredCardCount: Int {
        viewModel.allCards.filter { $0.matches(categoryFilter: selectedFocus) }.count
    }

    private var filteredCountText: String {
        filteredCardCount == 1 ? "1 word" : "\(filteredCardCount) words"
    }

    private var weeklyProgressDetail: String {
        let pct = Int((Double(viewModel.reviewedThisWeek) / Double(max(viewModel.weeklyGoal, 1))) * 100)
        return "\(min(pct, 100))% of weekly target"
    }
}
