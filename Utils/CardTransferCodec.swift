import Foundation
import UniformTypeIdentifiers

enum CardTransferCodec {
    static let fileType = UTType(filenameExtension: "private-fidelitycard") ?? .json
    private static let supportedVersion = 1
    private static let maxFileSizeBytes = 250 * 1024
    private static let maxCardsPerFile = 100
    private static let maxOwnerNameLength = CardInputLimits.ownerName
    private static let maxStoreNameLength = CardInputLimits.storeName
    private static let maxBarcodeLength = CardInputLimits.barcode
    private static let maxColorIDLength = CardInputLimits.colorID
    private static let maxTagLength = CardInputLimits.tag

    static func encodeToTemporaryFile(_ payload: CardTransferPayload) throws -> URL {
        try encodeCardsToTemporaryFile([payload])
    }

    static func encodeCardsToTemporaryFile(_ payloads: [CardTransferPayload]) throws -> URL {
        guard !payloads.isEmpty else {
            throw CardTransferError.emptyBundle
        }

        let bundle = CardTransferBundle(version: 1, cards: payloads)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(bundle)

        let fileName: String
        if payloads.count == 1, let first = payloads.first {
            let cleanStoreName = first.storeName
                .trimmedCardInput()
                .replacingOccurrences(of: " ", with: "-")
            let fallbackStoreName = cleanStoreName.isEmpty ? "card" : cleanStoreName
            fileName = "\(fallbackStoreName)-\(first.barcodeValue)"
        } else {
            fileName = "private-fidelity-cards-\(payloads.count)"
        }

        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(fileName)
            .appendingPathExtension("private-fidelitycard")

        try data.write(to: fileURL, options: .atomic)
        return fileURL
    }

    static func decodeCards(_ data: Data) throws -> [CardTransferPayload] {
        guard !data.isEmpty else {
            throw CardTransferError.emptyFile
        }
        guard data.count <= maxFileSizeBytes else {
            throw CardTransferError.fileTooLarge
        }

        let decoder = JSONDecoder()
        if let bundle = try? decoder.decode(CardTransferBundle.self, from: data) {
            guard bundle.version == supportedVersion else {
                throw CardTransferError.unsupportedVersion
            }
            guard !bundle.cards.isEmpty else {
                throw CardTransferError.emptyBundle
            }
            guard bundle.cards.count <= maxCardsPerFile else {
                throw CardTransferError.tooManyCards
            }
            try validate(bundle.cards)
            return bundle.cards
        }

        let legacySinglePayload = try decoder.decode(LegacySingleCardPayload.self, from: data)
        guard legacySinglePayload.version == supportedVersion else {
            throw CardTransferError.unsupportedVersion
        }
        let singlePayload = CardTransferPayload(
            ownerName: legacySinglePayload.ownerName,
            storeName: legacySinglePayload.storeName,
            barcodeValue: legacySinglePayload.barcodeValue,
            colorID: legacySinglePayload.colorID,
            isFavorite: legacySinglePayload.isFavorite
        )
        try validate([singlePayload])
        return [singlePayload]
    }

    private static func validate(_ payloads: [CardTransferPayload]) throws {
        var seenKeys = Set<String>()

        for payload in payloads {
            let ownerName = payload.ownerName.trimmedCardInput()
            let storeName = payload.storeName.trimmedCardInput()
            let barcodeValue = payload.barcodeValue.trimmedCardInput()
            let colorID = payload.colorID.trimmedCardInput()
            let tag = payload.tag.trimmedCardInput()

            guard !storeName.isEmpty else {
                throw CardTransferError.invalidStoreName
            }
            guard !barcodeValue.isEmpty else {
                throw CardTransferError.invalidBarcode
            }
            guard ownerName.count <= maxOwnerNameLength else {
                throw CardTransferError.ownerNameTooLong
            }
            guard storeName.count <= maxStoreNameLength else {
                throw CardTransferError.storeNameTooLong
            }
            guard barcodeValue.count <= maxBarcodeLength else {
                throw CardTransferError.barcodeTooLong
            }
            guard colorID.count <= maxColorIDLength else {
                throw CardTransferError.colorIDTooLong
            }
            guard tag.count <= maxTagLength else {
                throw CardTransferError.tagTooLong
            }
            guard !containsControlCharacters(ownerName),
                  !containsControlCharacters(storeName),
                  !containsControlCharacters(barcodeValue),
                  !containsControlCharacters(colorID),
                  !containsControlCharacters(tag) else {
                throw CardTransferError.invalidCharacters
            }

            let dedupKey = "\(storeName.lowercased())|\(barcodeValue)"
            guard !seenKeys.contains(dedupKey) else {
                throw CardTransferError.duplicateCardsInFile
            }
            seenKeys.insert(dedupKey)
        }
    }

    private static func containsControlCharacters(_ text: String) -> Bool {
        text.unicodeScalars.contains { scalar in
            CharacterSet.controlCharacters.contains(scalar)
        }
    }
}

enum CardTransferError: LocalizedError {
    case emptyFile
    case fileTooLarge
    case unsupportedVersion
    case invalidStoreName
    case invalidBarcode
    case ownerNameTooLong
    case storeNameTooLong
    case barcodeTooLong
    case colorIDTooLong
    case tagTooLong
    case invalidCharacters
    case tooManyCards
    case duplicateCardsInFile
    case emptyBundle

    var errorDescription: String? {
        switch self {
        case .emptyFile:
            return "Il file selezionato è vuoto."
        case .fileTooLarge:
            return "Il file è troppo grande. Usa un file sotto 250 KB."
        case .unsupportedVersion:
            return "Formato file non supportato. Aggiorna l'app o rigenera il file."
        case .invalidStoreName:
            return "Nome negozio mancante nel file."
        case .invalidBarcode:
            return "Codice a barre mancante nel file."
        case .ownerNameTooLong:
            return "Nome intestatario troppo lungo."
        case .storeNameTooLong:
            return "Nome negozio troppo lungo."
        case .barcodeTooLong:
            return "Codice a barre troppo lungo."
        case .colorIDTooLong:
            return "Identificativo colore non valido."
        case .tagTooLong:
            return "Tag troppo lungo."
        case .invalidCharacters:
            return "Il file contiene caratteri non validi."
        case .tooManyCards:
            return "Il file contiene troppe card (max 100)."
        case .duplicateCardsInFile:
            return "Il file contiene card duplicate."
        case .emptyBundle:
            return "Il file non contiene card da importare."
        }
    }
}
