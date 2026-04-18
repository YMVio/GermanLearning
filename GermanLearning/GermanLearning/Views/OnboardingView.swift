import SwiftUI

/// One-time onboarding: captures learner name + daily goal.
struct OnboardingView: View {
    @State private var draftName: String
    @State private var draftGoal: Int
    var onComplete: (String, Int) -> Void

    init(userName: String, dailyGoal: Int, onComplete: @escaping (String, Int) -> Void) {
        _draftName = State(initialValue: userName.isEmpty ? "Yinyin" : userName)
        _draftGoal = State(initialValue: max(5, dailyGoal))
        self.onComplete = onComplete
    }

    var body: some View {
        VStack(spacing: 22) {
            VStack(spacing: 8) {
                Text("Welcome")
                    .font(TerraType.overline)
                    .tracking(1.6)
                    .foregroundStyle(Color.terraSecondary)
                Text("Let’s set you up")
                    .font(TerraType.title1)
                    .foregroundStyle(TerraReadable.primary)
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Your name")
                    .font(TerraType.overline)
                    .tracking(1.2)
                    .foregroundStyle(Color.terraSecondary)

                TextField("Name", text: $draftName)
                    .textFieldStyle(.plain)
                    .font(TerraType.body)
                    .foregroundStyle(TerraReadable.primary)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.terraSurface)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.terraStone.opacity(0.6), lineWidth: 1)
                    )
            }
            .frame(maxWidth: 420)

            VStack(alignment: .leading, spacing: 10) {
                Text("Daily goal")
                    .font(TerraType.overline)
                    .tracking(1.2)
                    .foregroundStyle(Color.terraSecondary)

                Stepper(value: $draftGoal, in: 5...50, step: 5) {
                    Text("\(draftGoal) words/day")
                        .font(TerraType.body)
                        .foregroundStyle(TerraReadable.primary)
                        .textSelection(.enabled)
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.terraSurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.terraStone.opacity(0.6), lineWidth: 1)
                )

                Text("We’ll show a weekly goal and schedule reviews using spaced repetition.")
                    .font(TerraType.caption)
                    .foregroundStyle(TerraReadable.secondary)
                    .textSelection(.enabled)
            }
            .frame(maxWidth: 420)

            Button {
                let trimmed = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
                onComplete(trimmed.isEmpty ? "Learner" : trimmed, max(5, draftGoal))
            } label: {
                Text("Continue")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(TerraPrimaryPillButtonStyle())
            .frame(maxWidth: 420)

            Spacer(minLength: 0)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.terraBackground)
    }
}

