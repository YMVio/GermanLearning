import Foundation

/// Loads word pictures from **`Resources/media`** in the app bundle.
///
/// At build time, images are copied from **`German_learning_app/media`** (next to the Xcode project folder)
/// into that `media` folder. Name each file like the German headword, e.g. `abhängig.png` or `Abbildung.jpg`.
/// Matching is **case-insensitive** and **ignores diacritics** on the filename (so `abhangig.png` can match card `abhängig`).
enum WordMediaImage {
    static let bundleSubdirectory = "media"

    private static let validExtensions: Set<String> = ["png", "jpg", "jpeg", "heic", "webp"]

    private static var lookupTable: [String: URL]?
    private static var indexedBundlePath: String?

    static func resetCacheForTesting() {
        lookupTable = nil
        indexedBundlePath = nil
    }

    /// File URL of an image in the bundled `media` folder for this card, if any.
    static func fileURL(for card: Card, bundle: Bundle = .main) -> URL? {
        guard let table = ensureIndex(bundle: bundle) else { return nil }
        for stem in lookupStems(for: card) {
            if let url = resolve(stem: stem, in: table) {
                return url
            }
        }
        return nil
    }

    private static func lookupStems(for card: Card) -> [String] {
        var stems: [String] = []
        func push(_ raw: String) {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            stems.append(trimmed)
        }
        if let name = card.imageAssetName, !name.isEmpty {
            push(name)
        }
        let german = card.german.trimmingCharacters(in: .whitespacesAndNewlines)
        push(german)
        let stripped = stripLeadingArticle(from: german)
        if stripped != german {
            push(stripped)
        }
        return stems
    }

    private static func resolve(stem: String, in table: [String: URL]) -> URL? {
        for key in keyVariants(forStem: stem) {
            if let url = table[key] {
                return url
            }
        }
        return nil
    }

    private static func keyVariants(forStem stem: String) -> [String] {
        var keys: [String] = []
        func add(_ s: String) {
            let k = s.lowercased()
            if !keys.contains(k) {
                keys.append(k)
            }
        }
        add(stem)
        let folded = stem.folding(options: .diacriticInsensitive, locale: Locale(identifier: "de_DE"))
        if folded != stem {
            add(folded)
        }
        return keys
    }

    private static func stripLeadingArticle(from phrase: String) -> String {
        let pattern = "^(der|die|das|den|dem|des|ein|eine|einer|einem|einen)\\s+"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
            return phrase
        }
        let range = NSRange(phrase.startIndex..., in: phrase)
        guard let match = regex.firstMatch(in: phrase, options: [], range: range),
              let swiftRange = Range(match.range, in: phrase) else {
            return phrase
        }
        return String(phrase[swiftRange.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func ensureIndex(bundle: Bundle) -> [String: URL]? {
        guard let root = bundle.resourceURL?.appendingPathComponent(bundleSubdirectory, isDirectory: true) else {
            return nil
        }
        let path = root.path
        if let existing = lookupTable, indexedBundlePath == path {
            return existing
        }
        var map: [String: URL] = [:]
        let fm = FileManager.default
        guard let urls = try? fm.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else {
            lookupTable = [:]
            indexedBundlePath = path
            return lookupTable
        }
        for url in urls {
            let ext = url.pathExtension.lowercased()
            guard validExtensions.contains(ext) else { continue }
            let stem = url.deletingPathExtension().lastPathComponent
            for key in keyVariants(forStem: stem) {
                map[key] = url
            }
        }
        lookupTable = map
        indexedBundlePath = path
        return map
    }
}
