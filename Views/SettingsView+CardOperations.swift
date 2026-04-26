import SwiftUI
import SwiftData

extension SettingsView {
    func saveChangesAndClose() {
        savedDefaultOwnerName = draftDefaultOwnerName.limitedCardInput(to: CardInputLimits.ownerName)

        applyPendingTagRenamesToCards()
        applyPendingTagDeletions()

        CardTagCatalog.saveHiddenBuiltInTags(draftHiddenBuiltInTags)
        CardTagCatalog.saveCustomTags(draftCustomTags)

        let persistedCustomTags = CardTagCatalog.customTags()
        for tag in persistedCustomTags {
            let icon = draftTagIcons[tag] ?? "tag.fill"
            let safeIcon = CardTagCatalog.customIconOptions.contains(icon) ? icon : "tag.fill"
            CardTagCatalog.saveCustomIcon(safeIcon, for: tag)
        }

        applyPendingCardEdits()
        applyPendingCardDeletions()
        applyPendingCardAdditions()

        pendingAddedTags = []
        pendingDeletedCardIDs.removeAll()
        pendingAddedCards.removeAll()
        pendingEditedCards.removeAll()
        pendingDeletedTags.removeAll()
        pendingTagRenames.removeAll()
        dismiss()
    }

    func applyPendingTagRenamesToCards() {
        guard !pendingTagRenames.isEmpty else {
            return
        }

        for card in cards {
            guard let tagValue = card.tag else {
                continue
            }

            let normalizedCardTag = CardTagCatalog.normalizedTag(tagValue).lowercased()
            guard let rename = pendingTagRenames.first(where: {
                CardTagCatalog.normalizedTag($0.oldTag).lowercased() == normalizedCardTag
            }) else {
                continue
            }

            card.tag = rename.newTag
        }
    }

    func applyPendingTagDeletions() {
        guard !pendingDeletedTags.isEmpty else {
            return
        }

        for tag in availableTagsForDeletion where pendingDeletedTags.contains(tag) {
            removeTag(tag)
        }
    }

    func applyPendingCardEdits() {
        guard !pendingEditedCards.isEmpty else {
            return
        }

        for card in cards {
            guard let draft = pendingEditedCards[card.persistentModelID] else {
                continue
            }
            card.ownerName = draft.ownerName
            card.storeName = draft.storeName
            card.barcodeValue = draft.barcodeValue
            card.points = draft.points
            card.tag = draft.tag
            card.colorID = draft.colorID
        }
    }

    func applyPendingCardDeletions() {
        guard !pendingDeletedCardIDs.isEmpty else {
            return
        }

        withAnimation {
            for card in cards where pendingDeletedCardIDs.contains(card.persistentModelID) {
                modelContext.delete(card)
            }
        }
    }

    func applyPendingCardAdditions() {
        guard !pendingAddedCards.isEmpty else {
            return
        }

        var usedBarcodes = Set(cards.map {
            $0.barcodeValue.trimmedCardInput()
        })
        var nextSortOrder = (cards.map(\.sortOrder).max() ?? -1) + 1

        for draft in pendingAddedCards {
            let normalizedBarcode = draft.barcodeValue.trimmedCardInput()
            guard !usedBarcodes.contains(normalizedBarcode) else {
                continue
            }

            let item = Item(
                ownerName: draft.ownerName,
                storeName: draft.storeName,
                barcodeValue: normalizedBarcode,
                tag: draft.tag,
                points: draft.points,
                sortOrder: nextSortOrder,
                colorID: draft.colorID
            )
            modelContext.insert(item)
            usedBarcodes.insert(normalizedBarcode)
            nextSortOrder += 1
        }
    }
}
