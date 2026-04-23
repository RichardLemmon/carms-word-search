import Foundation

struct Subject: Codable, Equatable, Identifiable, Hashable {
    let id: String
    let name: String
    let words: [String]
    var isCustom: Bool

    enum CodingKeys: String, CodingKey {
        case id, name, words, isCustom
    }

    init(id: String, name: String, words: [String], isCustom: Bool) {
        self.id = id
        self.name = name
        self.words = words
        self.isCustom = isCustom
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.name = try container.decode(String.self, forKey: .name)
        self.words = try container.decode([String].self, forKey: .words)
        self.isCustom = try container.decodeIfPresent(Bool.self, forKey: .isCustom) ?? false
    }
}
