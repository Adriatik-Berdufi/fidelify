import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) var modelContext
    @Query var cards: [Item]
    @AppStorage("defaultOwnerName") var savedDefaultOwnerName = ""

    @State var draftDefaultOwnerName = ""
    @State var ownerNameLimitMessage: String?

    @State var draftCustomTags: [String] = []
    @State var draftHiddenBuiltInTags: [String] = []
    @State var draftTagIcons: [String: String] = [:]
    @State var pendingAddedTags: [String] = []

    @State var newTagName = ""
    @State var newTagIconName = "tag.fill"
    @State var tagLimitMessage: String?
    @State var hasLoadedInitialState = false
    @State var isShowingDeleteTags = false
    @State var isShowingDeleteCards = false
    @State var pendingDeletedCardIDs: Set<PersistentIdentifier> = []
    @State var pendingAddedCards: [PendingCardDraft] = []
    @State var pendingEditedCards: [PersistentIdentifier: PendingCardDraft] = [:]
    @State var pendingDeletedTags: Set<String> = []
    @State var pendingTagRenames: [TagRename] = []

    var body: some View {
        NavigationStack {
            Form {
                Section("Dati predefiniti") {
                    VStack(alignment: .leading, spacing: 6) {
                        TextField("Nome intestatario", text: $draftDefaultOwnerName)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()

                        if let ownerNameLimitMessage {
                            Text(ownerNameLimitMessage)
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                    }

                    Text("Questo nome verrà proposto automaticamente quando aggiungi una nuova card.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button {
                        isShowingDeleteTags = true
                    } label: {
                        Label("Modifica tag", systemImage: "pencil")
                    }
                    .disabled(availableTagsForDeletion.isEmpty)
                }

                if !pendingTagSummaryEntries.isEmpty {
                    Section("Riepilogo Modifica Tag") {
                        ForEach(pendingTagSummaryEntries) { entry in
                            Text(entry.text)
                                .font(.footnote)
                                .foregroundStyle(summaryTextColor(for: entry.kind))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 10)
                                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                        }
                    }
                }

                Section {
                    Button {
                        isShowingDeleteCards = true
                    } label: {
                        Label("Modifica card", systemImage: "pencil")
                    }
                    .disabled(cards.isEmpty)
                }

                if !pendingCardSummaryEntries.isEmpty {
                    Section("Riepilogo Modifica Card") {
                        ForEach(pendingCardSummaryEntries) { entry in
                            Text(entry.text)
                                .font(.footnote)
                                .foregroundStyle(summaryTextColor(for: entry.kind))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 10)
                                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                        }
                    }
                }
            }
            .navigationTitle("Impostazioni")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salva") {
                        saveChangesAndClose()
                    }
                    .disabled(!hasUnsavedChanges)
                }
            }
            .sheet(isPresented: $isShowingDeleteTags) {
                DeleteTagsTableView(
                    tags: availableTagsForDeletion,
                    pendingDeletedTags: $pendingDeletedTags,
                    iconForTag: { tag in
                        icon(for: tag)
                    },
                    onRenameTag: { oldTag, newTag, iconName in
                        renameTag(oldTag: oldTag, to: newTag, iconName: iconName)
                    },
                    onAddTag: { tag, iconName in
                        addTagFromTable(tag, iconName: iconName)
                    }
                )
            }
            .sheet(isPresented: $isShowingDeleteCards) {
                DeleteCardsTableView(
                    cards: cards,
                    pendingDeletedCardIDs: $pendingDeletedCardIDs,
                    pendingAddedCards: $pendingAddedCards,
                    pendingEditedCards: $pendingEditedCards
                )
            }
            .onAppear {
                guard !hasLoadedInitialState else { return }
                loadInitialState()
                hasLoadedInitialState = true
            }
            .onChange(of: draftDefaultOwnerName) { _, newValue in
                let limited = newValue.limitedCardInput(to: CardInputLimits.ownerName)
                if limited != newValue {
                    draftDefaultOwnerName = limited
                    ownerNameLimitMessage = "Hai superato il massimo di \(CardInputLimits.ownerName) caratteri."
                    return
                }
                if limited.count < CardInputLimits.ownerName {
                    ownerNameLimitMessage = nil
                }
            }
            .onChange(of: newTagName) { _, newValue in
                CardInputValidator.enforceTextLimit(
                    text: &newTagName,
                    newValue: newValue,
                    limit: CardInputLimits.tag,
                    message: &tagLimitMessage
                )
            }
        }
    }



    var savedOwnerNameNormalized: String {
        savedDefaultOwnerName.limitedCardInput(to: CardInputLimits.ownerName)
    }

    var savedCustomTags: [String] {
        CardTagCatalog.customTags()
    }

    var savedHiddenBuiltInTags: [String] {
        CardTagCatalog.hiddenBuiltInTags()
    }

    var savedTagIcons: [String: String] {
        Dictionary(
            uniqueKeysWithValues: savedCustomTags.map { tag in
                (tag, CardTagCatalog.customIconName(for: tag) ?? "tag.fill")
            }
        )
    }

    var currentTagIcons: [String: String] {
        Dictionary(
            uniqueKeysWithValues: draftCustomTags.map { tag in
                let selected = draftTagIcons[tag] ?? "tag.fill"
                let safeIcon = CardTagCatalog.customIconOptions.contains(selected) ? selected : "tag.fill"
                return (tag, safeIcon)
            }
        )
    }

    var hasUnsavedChanges: Bool {
        savedOwnerNameNormalized != draftDefaultOwnerName ||
        savedCustomTags != draftCustomTags ||
        savedHiddenBuiltInTags != draftHiddenBuiltInTags ||
        savedTagIcons != currentTagIcons ||
        !pendingDeletedCardIDs.isEmpty ||
        !pendingAddedCards.isEmpty ||
        !pendingEditedCards.isEmpty ||
        !pendingDeletedTags.isEmpty ||
        !pendingTagRenames.isEmpty
    }

    var currentAvailableTags: [String] {
        CardTagCatalog.availableTags(
            customTags: draftCustomTags,
            hiddenBuiltInTags: draftHiddenBuiltInTags
        )
    }

    var availableTagsForDeletion: [String] {
        currentAvailableTags.filter { !$0.isEmpty }
    }

    var tagValidationMessage: String? {
        CardInputValidator.customTagValidationMessage(
            tagText: newTagName,
            limitMessage: tagLimitMessage,
            existingTags: currentAvailableTags + pendingAddedTags
        )
    }

    var pendingTagSummaryEntries: [SummaryEntry] {
        var entries: [SummaryEntry] = []

        let added = pendingAddedTags
            .map { SummaryEntry(text: "Aggiungi tag: \($0)", kind: .added) }
        let renamed = pendingTagRenames
            .map { SummaryEntry(text: "Rinomina tag: \($0.oldTag) -> \($0.newTag)", kind: .modified) }
        let deleted = pendingDeletedTags
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
            .map { SummaryEntry(text: "Elimina tag: \($0)", kind: .deleted) }

        let addedKeys = Set(pendingAddedTags.map { CardTagCatalog.normalizedTag($0).lowercased() })
        let deletedKeys = Set(pendingDeletedTags.map { CardTagCatalog.normalizedTag($0).lowercased() })
        let renamedKeys = Set(
            pendingTagRenames.flatMap {
                [
                    CardTagCatalog.normalizedTag($0.oldTag).lowercased(),
                    CardTagCatalog.normalizedTag($0.newTag).lowercased()
                ]
            }
        )

        let savedAvailableTags = CardTagCatalog.availableTags(
            customTags: savedCustomTags,
            hiddenBuiltInTags: savedHiddenBuiltInTags
        )

        let iconChanged = savedAvailableTags
            .filter { !$0.isEmpty }
            .compactMap { tag -> SummaryEntry? in
                let key = CardTagCatalog.normalizedTag(tag).lowercased()
                guard !addedKeys.contains(key), !deletedKeys.contains(key), !renamedKeys.contains(key) else {
                    return nil
                }

                let currentIcon = icon(for: tag)
                let savedIcon: String = {
                    if let icon = savedTagIcons[tag], CardTagCatalog.customIconOptions.contains(icon) {
                        return icon
                    }
                    if let icon = CardTagCatalog.customIconName(for: tag), CardTagCatalog.customIconOptions.contains(icon) {
                        return icon
                    }
                    return CardTagCatalog.iconName(for: tag)
                }()

                guard currentIcon != savedIcon else {
                    return nil
                }

                return SummaryEntry(
                    text: "Cambia icona tag: \(tag) (\(iconLabel(for: savedIcon)) -> \(iconLabel(for: currentIcon)))",
                    kind: .modified
                )
            }

        entries.append(contentsOf: added)
        entries.append(contentsOf: renamed)
        entries.append(contentsOf: iconChanged)
        entries.append(contentsOf: deleted)

        return entries
    }

    var pendingCardSummaryEntries: [SummaryEntry] {
        var entries: [SummaryEntry] = []

        let colorName: (String) -> String = { colorID in
            AppTheme.colorOptions.first(where: { $0.id == colorID })?.name ?? colorID
        }
        let tagName: (String) -> String = { tag in
            CardTagCatalog.displayName(for: tag)
        }

        let added = pendingAddedCards.map {
            SummaryEntry(text: "Aggiungi card: \($0.storeName) (\($0.barcodeValue))", kind: .added)
        }

        let edited = pendingEditedCards.compactMap { id, draft -> SummaryEntry? in
            guard let original = cards.first(where: { $0.persistentModelID == id }) else {
                return nil
            }

            var changes: [String] = []

            if original.ownerName != draft.ownerName {
                changes.append("Intestatario: \(original.ownerName) -> \(draft.ownerName)")
            }
            if original.storeName != draft.storeName {
                changes.append("Negozio: \(original.storeName) -> \(draft.storeName)")
            }
            if original.barcodeValue != draft.barcodeValue {
                changes.append("Codice: \(original.barcodeValue) -> \(draft.barcodeValue)")
            }

            let originalPoints = original.points ?? 0
            if originalPoints != draft.points {
                changes.append("Punti: \(originalPoints) -> \(draft.points)")
            }

            let originalTag = original.tag ?? ""
            if originalTag != draft.tag {
                changes.append("Tag: \(tagName(originalTag)) -> \(tagName(draft.tag))")
            }

            if original.colorID != draft.colorID {
                changes.append("Colore: \(colorName(original.colorID)) -> \(colorName(draft.colorID))")
            }

            guard !changes.isEmpty else {
                return nil
            }

            let title = draft.storeName.isEmpty ? original.storeName : draft.storeName
            return SummaryEntry(
                text: "Modifica card: \(title) - \(changes.joined(separator: " | "))",
                kind: .modified
            )
        }

        let deleted = cards
            .filter { pendingDeletedCardIDs.contains($0.persistentModelID) }
            .map { SummaryEntry(text: "Elimina card: \($0.storeName) (\($0.barcodeValue))", kind: .deleted) }

        entries.append(contentsOf: added)
        entries.append(contentsOf: edited)
        entries.append(contentsOf: deleted)

        return entries
    }

    func loadInitialState() {
        draftDefaultOwnerName = savedOwnerNameNormalized
        draftCustomTags = savedCustomTags
        draftHiddenBuiltInTags = savedHiddenBuiltInTags
        draftTagIcons = savedTagIcons
        pendingAddedTags = []
        pendingDeletedCardIDs = []
        pendingAddedCards = []
        pendingEditedCards = [:]
        pendingDeletedTags = []
        pendingTagRenames = []
    }

    func addTag() {
        let normalized = CardInputValidator.normalizedTag(newTagName)
        guard !normalized.isEmpty, tagValidationMessage == nil else {
            return
        }

        _ = addTagFromTable(normalized, iconName: newTagIconName)
        newTagName = ""
        newTagIconName = "tag.fill"
        tagLimitMessage = nil
    }

    @discardableResult
    func addTagFromTable(_ rawTag: String, iconName: String = "tag.fill") -> Bool {
        let normalized = CardTagCatalog.normalizedTag(rawTag)
        guard !normalized.isEmpty, normalized.count <= CardInputLimits.tag else {
            return false
        }

        let normalizedKey = normalized.lowercased()
        let alreadyExists = currentAvailableTags.contains {
            CardTagCatalog.normalizedTag($0).lowercased() == normalizedKey
        }
        guard !alreadyExists else {
            return false
        }

        let selectedIcon = CardTagCatalog.customIconOptions.contains(iconName) ? iconName : "tag.fill"

        if CardTagCatalog.isBuiltInTag(normalized) {
            draftHiddenBuiltInTags.removeAll { $0.caseInsensitiveCompare(normalized) == .orderedSame }
        } else {
            draftCustomTags.append(normalized)
            draftTagIcons[normalized] = selectedIcon
            if !pendingAddedTags.contains(where: { $0.caseInsensitiveCompare(normalized) == .orderedSame }) {
                pendingAddedTags.append(normalized)
            }
        }

        pendingDeletedTags = Set(
            pendingDeletedTags.filter { $0.caseInsensitiveCompare(normalized) != .orderedSame }
        )
        return true
    }

    func removeTag(_ tag: String) {
        pendingAddedTags.removeAll { $0.caseInsensitiveCompare(tag) == .orderedSame }
        pendingDeletedTags.remove(tag)

        if CardTagCatalog.isBuiltInTag(tag) {
            let exists = draftHiddenBuiltInTags.contains { $0.caseInsensitiveCompare(tag) == .orderedSame }
            if !exists {
                draftHiddenBuiltInTags.append(tag)
            }
            return
        }

        draftCustomTags.removeAll { $0.caseInsensitiveCompare(tag) == .orderedSame }
        draftTagIcons.removeValue(forKey: tag)
    }

    func renameTag(oldTag: String, to newTag: String, iconName: String) {
        let normalizedOld = CardTagCatalog.normalizedTag(oldTag)
        let normalizedNew = CardTagCatalog.normalizedTag(newTag)

        guard !normalizedOld.isEmpty, !normalizedNew.isEmpty else {
            return
        }

        guard normalizedNew.count <= CardInputLimits.tag else {
            return
        }

        let safeIcon = CardTagCatalog.customIconOptions.contains(iconName) ? iconName : "tag.fill"

        let oldKey = normalizedOld.lowercased()
        let newKey = normalizedNew.lowercased()

        if oldKey == newKey {
            draftTagIcons[normalizedOld] = safeIcon
            return
        }

        let alreadyExists = currentAvailableTags.contains {
            CardTagCatalog.normalizedTag($0).lowercased() == newKey
        }
        guard !alreadyExists else {
            return
        }

        pendingAddedTags = pendingAddedTags.map {
            $0.caseInsensitiveCompare(normalizedOld) == .orderedSame ? normalizedNew : $0
        }

        if CardTagCatalog.isBuiltInTag(normalizedOld) {
            let isHidden = draftHiddenBuiltInTags.contains { $0.caseInsensitiveCompare(normalizedOld) == .orderedSame }
            if !isHidden {
                draftHiddenBuiltInTags.append(normalizedOld)
            }
            if !draftCustomTags.contains(where: { $0.caseInsensitiveCompare(normalizedNew) == .orderedSame }) {
                draftCustomTags.append(normalizedNew)
            }
        } else {
            if let index = draftCustomTags.firstIndex(where: { $0.caseInsensitiveCompare(normalizedOld) == .orderedSame }) {
                draftCustomTags[index] = normalizedNew
            }
        }

        draftTagIcons.removeValue(forKey: normalizedOld)
        draftTagIcons[normalizedNew] = safeIcon

        pendingDeletedTags.remove(normalizedOld)

        recordTagRename(from: normalizedOld, to: normalizedNew)
    }

    func recordTagRename(from oldTag: String, to newTag: String) {
        let oldKey = CardTagCatalog.normalizedTag(oldTag).lowercased()
        let newNormalized = CardTagCatalog.normalizedTag(newTag)
        let newKey = newNormalized.lowercased()

        guard !oldKey.isEmpty, !newKey.isEmpty, oldKey != newKey else {
            return
        }

        if let index = pendingTagRenames.firstIndex(where: { CardTagCatalog.normalizedTag($0.newTag).lowercased() == oldKey }) {
            pendingTagRenames[index].newTag = newNormalized
            return
        }

        if let index = pendingTagRenames.firstIndex(where: { CardTagCatalog.normalizedTag($0.oldTag).lowercased() == oldKey }) {
            pendingTagRenames[index].newTag = newNormalized
            return
        }

        pendingTagRenames.append(TagRename(oldTag: oldTag, newTag: newNormalized))
    }

}

