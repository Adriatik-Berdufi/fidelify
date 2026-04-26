import Foundation

struct CardTransferPayload: Codable {
    let ownerName: String
    let storeName: String
    let barcodeValue: String
    let tag: String
    let colorID: String
    let isFavorite: Bool

    private enum CodingKeys: String, CodingKey {
        case ownerName
        case storeName
        case barcodeValue
        case tag
        case colorID
        case isFavorite
    }

    init(ownerName: String, storeName: String, barcodeValue: String, tag: String = "", colorID: String, isFavorite: Bool) {
        self.ownerName = ownerName
        self.storeName = storeName
        self.barcodeValue = barcodeValue
        self.tag = tag
        self.colorID = colorID
        self.isFavorite = isFavorite
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        ownerName = try container.decode(String.self, forKey: .ownerName)
        storeName = try container.decode(String.self, forKey: .storeName)
        barcodeValue = try container.decode(String.self, forKey: .barcodeValue)
        tag = try container.decodeIfPresent(String.self, forKey: .tag) ?? ""
        colorID = try container.decode(String.self, forKey: .colorID)
        isFavorite = try container.decode(Bool.self, forKey: .isFavorite)
    }
}

struct CardTransferBundle: Codable {
    let version: Int
    let cards: [CardTransferPayload]
}

struct LegacySingleCardPayload: Codable {
    let version: Int
    let ownerName: String
    let storeName: String
    let barcodeValue: String
    let colorID: String
    let isFavorite: Bool
}
