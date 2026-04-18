import SwiftUI
#if canImport(AppKit)
import AppKit
#endif
#if canImport(UIKit)
import UIKit
#endif

struct FlashcardView: View {
    let card: Card
    var onRate: (Bool) -> Void

    @State private var isFlipped: Bool = false
    @State private var flipRotation: Double = 0

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                frontSide
                    .opacity(isShowingBack ? 0 : 1)
                    .rotation3DEffect(.degrees(flipRotation), axis: (x: 0, y: 1, z: 0))

                backSide
                    .opacity(isShowingBack ? 1 : 0)
                    .rotation3DEffect(.degrees(flipRotation + 180), axis: (x: 0, y: 1, z: 0))
            }
            .aspectRatio(0.72, contentMode: .fit)
            .frame(maxWidth: 520, minHeight: 400)
            .contentShape(Rectangle())
            .onTapGesture {
                flip()
            }
            #if os(macOS)
            .background {
                VStack(spacing: 0) {
                    Button("") {
                        flip()
                    }
                    .keyboardShortcut(.space, modifiers: [])
                    Button("") {
                        if isFlipped { submitRating(correct: false) }
                    }
                    .keyboardShortcut(.leftArrow, modifiers: [])
                    Button("") {
                        if isFlipped { submitRating(correct: true) }
                    }
                    .keyboardShortcut(.rightArrow, modifiers: [])
                }
                .frame(width: 0, height: 0)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            #endif

            if isFlipped {
                VStack(spacing: 14) {
                    Text("How did it feel?")
                        .font(TerraType.headline)
                        .foregroundStyle(Color.terraPrimary)

                    HStack(spacing: 12) {
                        Button {
                            submitRating(correct: true)
                        } label: {
                            Text("I knew it")
                                .frame(maxWidth: .infinity)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(TerraPrimaryRoundedButtonStyle(cornerRadius: 12))

                        Button {
                            submitRating(correct: true)
                        } label: {
                            Text("Sort of")
                                .frame(maxWidth: .infinity)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(TerraSecondaryRoundedButtonStyle(cornerRadius: 12))

                        Button {
                            submitRating(correct: false)
                        } label: {
                            Text("I didn’t know")
                                .frame(maxWidth: .infinity)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(TerraTertiaryRoundedOutlineButtonStyle(cornerRadius: 12))
                    }

                    #if os(macOS)
                    Text("Space: flip · ← didn’t know · → knew")
                        .font(.system(size: 11))
                        .foregroundStyle(TerraReadable.secondary.opacity(0.75))
                        .padding(.top, 16)
                    #endif
                }
                .frame(maxWidth: 520)
            } else {
                Text("Tap card to flip")
                    .font(TerraType.caption)
                    .foregroundStyle(Color.terraSecondary)
            }
        }
        .padding()
        .onChange(of: card.id) { _, _ in
            isFlipped = false
            flipRotation = 0
        }
    }

    private var isShowingBack: Bool {
        // Reveal back only after passing 90°; prevents “glimpse” of the back during the flip.
        let r = flipRotation.truncatingRemainder(dividingBy: 360)
        let normalized = r < 0 ? (r + 360) : r
        return normalized >= 90 && normalized < 270
    }

    private func flip() {
        // Keep `isFlipped` as the source of truth for the rating UI outside the card.
        withAnimation(.easeInOut(duration: 0.45)) {
            flipRotation += 180
        }
        // `isShowingBack` switches at 90°; this flag is just for non-card UI.
        isFlipped.toggle()
    }

    private func submitRating(correct: Bool) {
        onRate(correct)
        withAnimation(.easeInOut(duration: 0.15)) {
            isFlipped = false
        }
        // Also reset rotation so the next card starts front-side without flicker.
        flipRotation = 0
    }

    private var frontSide: some View {
        ZStack(alignment: .topTrailing) {
            if let thumb = wordImageThumbnail {
                thumb
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(18)
            }

            VStack(spacing: 18) {
                Spacer(minLength: 0)

            Text("German")
                .font(TerraType.overline)
                .tracking(1.8)
                .foregroundStyle(Color.terraSecondary)

            germanFrontLemma

            if let raw = card.wortart?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty {
                Text(shortWortart(raw))
                    .font(TerraType.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(28)
        .terraCard(cornerRadius: 28)
        .contextMenu {
            Button("Copy German") {
                PasteboardHelpers.copyString(card.german)
            }
            if card.isSubstantiv, let article = card.displayArtikel {
                Button("Copy with article") {
                    PasteboardHelpers.copyString("\(article) \(card.german)")
                }
            }
        }
        }
    }

    private func shortWortart(_ raw: String) -> String {
        let lower = raw.lowercased()
        if lower.contains("substantiv") { return "(n.)" }
        if lower.contains("verb") { return "(v.)" }
        if lower.contains("adjektiv") || lower.contains("partizip") { return "(adj.)" }
        if lower.contains("adverb") { return "(adv.)" }
        return "(\(raw))" // Konjunktion, etc.
    }

    @ViewBuilder
    private var germanFrontLemma: some View {
        if card.isSubstantiv {
            VStack(spacing: 8) {
                Text(card.german)
                    .font(TerraType.lemma(34, weight: .bold))
                    .foregroundStyle(nounLemmaColor)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                if let article = card.displayArtikel {
                    Text(article)
                        .font(TerraType.lemma(20, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.85))
                        .textSelection(.enabled)
                }
            }
        } else {
            Text(card.german)
                .font(TerraType.lemma(36, weight: .bold))
                .foregroundStyle(Color.primary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
    }

    private var nounLemmaColor: Color {
        guard let g = card.grammaticalGender else { return .primary }
        switch g {
        case .feminine: return Color(red: 0.62, green: 0.38, blue: 0.50)
        case .masculine: return Color(red: 0.32, green: 0.45, blue: 0.58)
        case .neuter: return Color(red: 0.38, green: 0.52, blue: 0.44)
        }
    }

    @ViewBuilder
    private var wordImage: some View {
        if let name = card.imageAssetName, !name.isEmpty, hasBundledImage(named: name) {
            Image(name)
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityLabel("Illustration for \(card.german)")
        } else if let url = WordMediaImage.fileURL(for: card) {
            #if canImport(AppKit)
            if let nsImage = NSImage(contentsOf: url) {
                Image(nsImage: nsImage)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .accessibilityLabel("Illustration for \(card.german)")
            } else {
                EmptyView()
            }
            #elseif canImport(UIKit)
            if let uiImage = UIImage(contentsOfFile: url.path) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .accessibilityLabel("Illustration for \(card.german)")
            } else {
                EmptyView()
            }
            #else
            EmptyView()
            #endif
        } else {
            EmptyView()
        }
    }

    private var wordImageThumbnail: AnyView? {
        // Only show an image if we actually have one. No empty placeholders.
        if let name = card.imageAssetName, !name.isEmpty, hasBundledImage(named: name) {
            return AnyView(
                Image(name)
                    .resizable()
                    .scaledToFill()
            )
        }
        if let url = WordMediaImage.fileURL(for: card) {
            #if canImport(AppKit)
            if let nsImage = NSImage(contentsOf: url) {
                return AnyView(
                    Image(nsImage: nsImage)
                        .resizable()
                        .scaledToFill()
                )
            }
            #elseif canImport(UIKit)
            if let uiImage = UIImage(contentsOfFile: url.path) {
                return AnyView(
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                )
            }
            #endif
        }
        return nil
    }

    private func hasBundledImage(named name: String) -> Bool {
        #if canImport(AppKit)
        return NSImage(named: name) != nil
        #elseif canImport(UIKit)
        return UIImage(named: name) != nil
        #else
        return false
        #endif
    }

    private var backSide: some View {
        VStack(spacing: 18) {
            Text("Chinese")
                .font(TerraType.overline)
                .tracking(1.8)
                .foregroundStyle(Color.terraSecondary)

            Text(card.chinese)
                .font(TerraType.lemma(28, weight: .semibold))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
                .textSelection(.enabled)

            Rectangle()
                .fill(Color.terraStone.opacity(0.45))
                .frame(height: 1)
                .padding(.horizontal, 32)

            Text("“\(card.example)”")
                .font(TerraType.exampleSerif)
                .italic()
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)
                .padding(.top, 8)
                .padding(.horizontal, 16)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(28)
        .terraCard(cornerRadius: 28)
        .contextMenu {
            Button("Copy Chinese") {
                PasteboardHelpers.copyString(card.chinese)
            }
            Button("Copy example (German)") {
                PasteboardHelpers.copyString(card.example)
            }
        }
    }
}
