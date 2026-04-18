import SwiftUI

/// Shared “what happened” summary after a study session.
struct SessionSummaryView: View {
    let summary: SessionSummary
    var onDone: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            VStack(spacing: 8) {
                Text("Session complete")
                    .font(TerraType.overline)
                    .tracking(1.6)
                    .foregroundStyle(Color.terraSecondary)
                Text(title)
                    .font(TerraType.title1)
                    .foregroundStyle(TerraReadable.primary)
                    .textSelection(.enabled)
            }

            VStack(spacing: 12) {
                metricRow(label: "Words reviewed", value: "\(summary.reviewed)")
                metricRow(label: "Score", value: "\(Int(round(summary.scoreFraction * 100)))%")
                metricRow(label: "XP gained", value: "\(summary.xpGained)")
                metricRow(label: "Next review", value: nextReviewText)
            }
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.terraSurface)
                    .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.terraStone.opacity(0.5), lineWidth: 1)
            )
            .frame(maxWidth: 520)

            Text("Spaced repetition schedules the next review further away after successful retrieval, supporting long-term retention.")
                .font(TerraType.caption)
                .foregroundStyle(TerraReadable.secondary)
                .frame(maxWidth: 520)
                .textSelection(.enabled)

            Button {
                onDone()
            } label: {
                Text("Done")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(TerraPrimaryPillButtonStyle())
            .frame(maxWidth: 360)

            Spacer(minLength: 0)
        }
        .padding(28)
        .background(Color.terraBackground)
    }

    private var title: String {
        switch summary.mode {
        case .flashcards: return "Flashcards"
        case .quiz: return "Quiz"
        }
    }

    private var nextReviewText: String {
        guard let d = summary.nextReviewAt else { return "—" }
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: d)
    }

    private func metricRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(TerraType.body)
                .foregroundStyle(TerraReadable.secondary)
                .textSelection(.enabled)
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .semibold, design: .default))
                .foregroundStyle(TerraReadable.primary)
                .textSelection(.enabled)
        }
    }
}

