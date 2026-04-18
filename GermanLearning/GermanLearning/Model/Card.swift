import Foundation

struct Card: Identifiable, Hashable {
    let id: String
    let german: String
    let chinese: String
    let example: String
    /// Optional imageset name in `Assets.xcassets`, or a **filename stem** in `German_learning_app/media` (e.g. `Apfel` for `Apfel.png`).
    let imageAssetName: String?
    /// e.g. `Verb`, `Adjektiv`, `Substantiv` (from spreadsheet column **Wortart**).
    let wortart: String?
    /// e.g. `fem.`, `mask.`, `neutr.` (column **Genus**).
    let genus: String?
    /// e.g. `die`, `der`, `das` (column **Artikel**).
    let artikel: String?
}

extension Card: Codable {
    enum CodingKeys: String, CodingKey {
        case id, german, chinese, example, imageAssetName, wortart, genus, artikel
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        german = try c.decode(String.self, forKey: .german)
        chinese = try c.decode(String.self, forKey: .chinese)
        example = try c.decode(String.self, forKey: .example)
        imageAssetName = try Self.decodeOptionalString(c, key: .imageAssetName)
        wortart = try Self.decodeOptionalString(c, key: .wortart)
        genus = try Self.decodeOptionalString(c, key: .genus)
        artikel = try Self.decodeOptionalString(c, key: .artikel)
    }

    private static func decodeOptionalString(_ c: KeyedDecodingContainer<CodingKeys>, key: CodingKeys) throws -> String? {
        guard let s = try c.decodeIfPresent(String.self, forKey: key) else { return nil }
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(german, forKey: .german)
        try c.encode(chinese, forKey: .chinese)
        try c.encode(example, forKey: .example)
        try c.encodeIfPresent(imageAssetName, forKey: .imageAssetName)
        try c.encodeIfPresent(wortart, forKey: .wortart)
        try c.encodeIfPresent(genus, forKey: .genus)
        try c.encodeIfPresent(artikel, forKey: .artikel)
    }
}

