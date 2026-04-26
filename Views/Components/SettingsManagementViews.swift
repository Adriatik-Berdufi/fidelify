import SwiftUI
import SwiftData

struct DeleteCardsTableView: View {
    @Environment(\.dismiss) private var dismiss

    let cards: [Item]
    @Binding var pendingDeletedCardIDs: Set<PersistentIdentifier>
    @Binding var pendingAddedCards: [PendingCardDraft]
    @Binding var pendingEditedCards: [PersistentIdentifier: PendingCardDraft]

    @State private var editingCardID: PersistentIdentifier?
    @State private var isPresentingEditCard = false
    @State private var isPresentingAddCard = false
    @State private var isAscendingOrder = true

    private var sortedCards: [Item] {
        cards.sorted { lhs, rhs in
            let lhsStore = displayStoreName(for: lhs)
            let rhsStore = displayStoreName(for: rhs)
            let storeCompare = lhsStore.localizedCaseInsensitiveCompare(rhsStore)

            let lhsOwner = displayOwnerName(for: lhs)
            let rhsOwner = displayOwnerName(for: rhs)
            let ownerCompare = lhsOwner.localizedCaseInsensitiveCompare(rhsOwner)

            let result: ComparisonResult
            if storeCompare == .orderedSame {
                result = ownerCompare
            } else {
                result = storeCompare
            }

            if isAscendingOrder {
                return result == .orderedAscending
            }
            return result == .orderedDescending
        }
    }

    private var allCardIDs: Set<PersistentIdentifier> {
        Set(sortedCards.map(\.persistentModelID))
    }

    private var allMarkedForDeletion: Bool {
        !allCardIDs.isEmpty && allCardIDs.isSubset(of: pendingDeletedCardIDs)
    }

    private var editingCard: Item? {
        guard let editingCardID else {
            return nil
        }
        return cards.first { $0.persistentModelID == editingCardID }
    }

    private var isEditingCardSheetPresented: Binding<Bool> {
        Binding(
            get: { isPresentingEditCard && editingCard != nil },
            set: { newValue in
                if !newValue {
                    isPresentingEditCard = false
                    editingCardID = nil
                }
            }
        )
    }

    private func displayStoreName(for card: Item) -> String {
        pendingEditedCards[card.persistentModelID]?.storeName ?? card.storeName
    }

    private func displayOwnerName(for card: Item) -> String {
        pendingEditedCards[card.persistentModelID]?.ownerName ?? card.ownerName
    }

    private func displayBarcode(for card: Item) -> String {
        pendingEditedCards[card.persistentModelID]?.barcodeValue ?? card.barcodeValue
    }

    private var blockedBarcodesForDraftAdd: Set<String> {
        let existing = cards.map {
            (pendingEditedCards[$0.persistentModelID]?.barcodeValue ?? $0.barcodeValue)
                .trimmedCardInput()
        }
        let pending = pendingAddedCards.map { $0.barcodeValue.trimmedCardInput() }
        return Set(existing + pending)
    }

    private func iconLabel(for iconName: String) -> String {
        switch iconName {
        case "tag.fill": return "Generico"
        case "cart.fill": return "Spesa"
        case "tshirt.fill": return "Vestiti"
        case "figure.run": return "Sport"
        case "desktopcomputer": return "Elettronica"
        case "house.fill": return "Casa"
        case "sparkles": return "Beauty"
        case "book.fill": return "Libri"
        case "fork.knife": return "Ristorante"
        case "cup.and.saucer.fill": return "Caffè"
        case "gift.fill": return "Regali"
        case "heart.fill": return "Benessere"
        default: return iconName
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        if allMarkedForDeletion {
                            pendingDeletedCardIDs.subtract(allCardIDs)
                        } else {
                            pendingDeletedCardIDs.formUnion(allCardIDs)
                        }
                    } label: {
                        Label(
                            allMarkedForDeletion ? "Ripristina tutte le card" : "Elimina tutte le card",
                            systemImage: allMarkedForDeletion ? "arrow.uturn.backward.circle.fill" : "trash.fill"
                        )
                        .foregroundStyle(allMarkedForDeletion ? .orange : .red)
                    }
                    .disabled(sortedCards.isEmpty)
                }

                Section {
                    if sortedCards.isEmpty {
                        Text("Nessuna card disponibile.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(sortedCards, id: \.persistentModelID) { card in
                            let isPending = pendingDeletedCardIDs.contains(card.persistentModelID)

                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(displayStoreName(for: card))
                                        .strikethrough(isPending)
                                    Text(displayBarcode(for: card))
                                        .font(.caption.monospaced())
                                        .foregroundStyle(.secondary)
                                        .strikethrough(isPending)
                                }

                                Spacer()

                                Button {
                                    editingCardID = card.persistentModelID
                                    isPresentingEditCard = true
                                } label: {
                                    Image(systemName: "pencil")
                                }
                                .buttonStyle(.plain)

                                Button(role: .destructive) {
                                    if isPending {
                                        pendingDeletedCardIDs.remove(card.persistentModelID)
                                    } else {
                                        pendingDeletedCardIDs.insert(card.persistentModelID)
                                    }
                                } label: {
                                    Image(systemName: isPending ? "arrow.uturn.backward.circle" : "trash")
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                } header: {
                    HStack {
                        Text("Card")
                        Spacer()
                        Button {
                            isAscendingOrder.toggle()
                        } label: {
                            Label(
                                isAscendingOrder ? "A-Z" : "Z-A",
                                systemImage: "arrow.up.arrow.down.circle"
                            )
                            .labelStyle(.titleAndIcon)
                        }
                        .buttonStyle(.plain)
                    }
                    .textCase(nil)
                }
            }
            .navigationTitle("Modifica card")
            .sheet(isPresented: isEditingCardSheetPresented) {
                if let editingCard {
                    PendingEditCardView(
                        initialDraft: PendingCardDraft(
                            ownerName: pendingEditedCards[editingCard.persistentModelID]?.ownerName ?? editingCard.ownerName,
                            storeName: pendingEditedCards[editingCard.persistentModelID]?.storeName ?? editingCard.storeName,
                            barcodeValue: pendingEditedCards[editingCard.persistentModelID]?.barcodeValue ?? editingCard.barcodeValue,
                            points: pendingEditedCards[editingCard.persistentModelID]?.points ?? (editingCard.points ?? 0),
                            tag: pendingEditedCards[editingCard.persistentModelID]?.tag ?? (editingCard.tag ?? ""),
                            colorID: pendingEditedCards[editingCard.persistentModelID]?.colorID ?? editingCard.colorID
                        ),
                        blockedBarcodes: Set(
                            cards
                                .filter { $0.persistentModelID != editingCard.persistentModelID }
                                .map { pendingEditedCards[$0.persistentModelID]?.barcodeValue ?? $0.barcodeValue }
                                .map { $0.trimmedCardInput() }
                        ).union(
                            Set(pendingAddedCards.map { $0.barcodeValue.trimmedCardInput() })
                        ),
                        onSave: { updatedDraft in
                            pendingEditedCards[editingCard.persistentModelID] = updatedDraft
                        }
                    )
                }
            }
            .sheet(isPresented: $isPresentingAddCard) {
                AddCardView(
                    blockedBarcodes: blockedBarcodesForDraftAdd,
                    onSaveDraft: { draft in
                        pendingAddedCards.append(draft)
                    }
                )
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isPresentingAddCard = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
    }
}

struct PendingEditCardView: View {
    @Environment(\.dismiss) private var dismiss

    let initialDraft: PendingCardDraft
    let blockedBarcodes: Set<String>
    let onSave: (PendingCardDraft) -> Void

    @State private var draftOwnerName: String
    @State private var draftStoreName: String
    @State private var draftBarcodeValue: String
    @State private var draftPointsText: String
    @State private var draftTag: String
    @State private var draftColorID: String
    @State private var ownerLimitMessage: String?
    @State private var storeLimitMessage: String?
    @State private var barcodeLimitMessage: String?
    @State private var pointsLimitMessage: String?
    @State private var previousDraftBarcodeValue: String

    init(initialDraft: PendingCardDraft, blockedBarcodes: Set<String>, onSave: @escaping (PendingCardDraft) -> Void) {
        self.initialDraft = initialDraft
        self.blockedBarcodes = blockedBarcodes
        self.onSave = onSave

        _draftOwnerName = State(initialValue: initialDraft.ownerName)
        _draftStoreName = State(initialValue: initialDraft.storeName)
        _draftBarcodeValue = State(initialValue: initialDraft.barcodeValue)
        _draftPointsText = State(initialValue: "\(initialDraft.points)")
        _draftTag = State(initialValue: initialDraft.tag)
        _draftColorID = State(initialValue: initialDraft.colorID)
        _previousDraftBarcodeValue = State(initialValue: initialDraft.barcodeValue)
    }

    private var normalizedBarcodeValue: String {
        draftBarcodeValue.trimmedCardInput()
    }

    private var pointsValidationMessage: String? {
        CardInputValidator.pointsValidationMessage(
            pointsText: draftPointsText,
            limitMessage: pointsLimitMessage
        )
    }

    private var barcodeValidationMessage: String? {
        CardInputValidator.barcodeValidationMessage(
            barcodeText: normalizedBarcodeValue,
            limitMessage: barcodeLimitMessage
        )
    }

    private var hasDuplicateBarcode: Bool {
        blockedBarcodes.contains(normalizedBarcodeValue)
    }

    private var isFormValid: Bool {
        ownerLimitMessage == nil &&
        storeLimitMessage == nil &&
        barcodeValidationMessage == nil &&
        !draftStoreName.trimmedCardInput().isEmpty &&
        !normalizedBarcodeValue.isEmpty &&
        CardInputValidator.isValidCode128Input(normalizedBarcodeValue) &&
        pointsValidationMessage == nil &&
        !hasDuplicateBarcode
    }

    private var parsedPoints: Int {
        CardNumberParser.nonNegativeInteger(from: draftPointsText)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Modifica Card") {
                    LabeledContent("Intestatario") {
                        VStack(alignment: .trailing, spacing: 2) {
                            TextField("Nome intestatario", text: $draftOwnerName)
                                .multilineTextAlignment(.trailing)
                            if let ownerLimitMessage {
                                Text(ownerLimitMessage)
                                    .font(.caption2)
                                    .foregroundStyle(.orange)
                            }
                        }
                    }

                    LabeledContent("Negozio") {
                        VStack(alignment: .trailing, spacing: 2) {
                            TextField("Nome negozio", text: $draftStoreName)
                                .multilineTextAlignment(.trailing)
                            if let storeLimitMessage {
                                Text(storeLimitMessage)
                                    .font(.caption2)
                                    .foregroundStyle(.orange)
                            }
                        }
                    }

                    LabeledContent("Codice") {
                        VStack(alignment: .trailing, spacing: 2) {
                            TextField("Codice a barre", text: $draftBarcodeValue)
                                .multilineTextAlignment(.trailing)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                            if let barcodeValidationMessage {
                                Text(barcodeValidationMessage)
                                    .font(.caption2)
                                    .foregroundStyle(.orange)
                            }
                            if hasDuplicateBarcode {
                                Text("Questo codice QR è già presente.")
                                    .font(.caption2)
                                    .foregroundStyle(.orange)
                            }
                        }
                    }

                    LabeledContent("Punti") {
                        VStack(alignment: .trailing, spacing: 2) {
                            TextField("0", text: $draftPointsText)
                                .multilineTextAlignment(.trailing)
                                .keyboardType(.numberPad)
                            if let pointsValidationMessage {
                                Text(pointsValidationMessage)
                                    .font(.caption2)
                                    .foregroundStyle(.orange)
                            }
                        }
                    }
                }

                Section("Tag Negozio") {
                    Picker("Tag", selection: $draftTag) {
                        ForEach(CardTagCatalog.all, id: \.self) { tag in
                            Text(CardTagCatalog.displayName(for: tag)).tag(tag)
                        }
                    }
                }

                Section("Colore Card") {
                    Picker("Colore", selection: $draftColorID) {
                        ForEach(AppTheme.colorOptions) { option in
                            Text(option.name).tag(option.id)
                        }
                    }
                    .pickerStyle(.menu)
                }
            }
            .navigationTitle("Modifica")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annulla") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salva") {
                        guard isFormValid else { return }
                        onSave(
                            PendingCardDraft(
                                ownerName: draftOwnerName.trimmedCardInput(),
                                storeName: draftStoreName.trimmedCardInput(),
                                barcodeValue: normalizedBarcodeValue,
                                points: parsedPoints,
                                tag: draftTag,
                                colorID: draftColorID
                            )
                        )
                        dismiss()
                    }
                    .disabled(!isFormValid)
                }
            }
            .onChange(of: draftOwnerName) { _, newValue in
                CardInputValidator.enforceTextLimit(
                    text: &draftOwnerName,
                    newValue: newValue,
                    limit: CardInputLimits.ownerName,
                    message: &ownerLimitMessage
                )
            }
            .onChange(of: draftStoreName) { _, newValue in
                CardInputValidator.enforceTextLimit(
                    text: &draftStoreName,
                    newValue: newValue,
                    limit: CardInputLimits.storeName,
                    message: &storeLimitMessage
                )
            }
            .onChange(of: draftBarcodeValue) { _, newValue in
                CardInputValidator.enforceBarcodeInput(
                    text: &draftBarcodeValue,
                    newValue: newValue,
                    limit: CardInputLimits.barcode,
                    previousValue: &previousDraftBarcodeValue,
                    message: &barcodeLimitMessage
                )
            }
            .onChange(of: draftPointsText) { _, newValue in
                CardInputValidator.enforcePointsInput(
                    text: &draftPointsText,
                    newValue: newValue,
                    limit: CardInputLimits.pointsDigits,
                    message: &pointsLimitMessage
                )
            }
        }
    }
}

struct DeleteTagsTableView: View {
    @Environment(\.dismiss) private var dismiss

    let tags: [String]
    @Binding var pendingDeletedTags: Set<String>
    let iconForTag: (String) -> String
    let onRenameTag: (String, String, String) -> Void
    let onAddTag: (String, String) -> Bool

    @State private var editingTag: String?
    @State private var editedTagText = ""
    @State private var editedTagIconName = "tag.fill"
    @State private var isShowingEditTagSheet = false
    @State private var isShowingAddTagSheet = false
    @State private var newTagText = ""
    @State private var newTagIconName = "tag.fill"
    @State private var isAscendingOrder = true

    private var sortedTags: [String] {
        tags.sorted { lhs, rhs in
            let comparison = lhs.localizedCaseInsensitiveCompare(rhs)
            if isAscendingOrder {
                return comparison == .orderedAscending
            }
            return comparison == .orderedDescending
        }
    }

    private var allTags: Set<String> {
        Set(sortedTags)
    }

    private var allMarkedForDeletion: Bool {
        !allTags.isEmpty && allTags.isSubset(of: pendingDeletedTags)
    }

    private var canSaveEditedTag: Bool {
        guard let editingTag else {
            return false
        }

        let normalized = CardTagCatalog.normalizedTag(editedTagText)
        let currentNormalized = CardTagCatalog.normalizedTag(editingTag)
        guard !normalized.isEmpty, normalized.count <= CardInputLimits.tag else {
            return false
        }

        let nameChanged = normalized.lowercased() != currentNormalized.lowercased()
        let iconChanged = editedTagIconName != iconForTag(editingTag)

        if !nameChanged && !iconChanged {
            return false
        }

        if !nameChanged {
            return true
        }

        return !tags.contains(where: {
            $0.caseInsensitiveCompare(normalized) == .orderedSame &&
            $0.caseInsensitiveCompare(editingTag) != .orderedSame
        })
    }

    private var canAddNewTag: Bool {
        let normalized = CardTagCatalog.normalizedTag(newTagText)
        guard !normalized.isEmpty, normalized.count <= CardInputLimits.tag else {
            return false
        }

        return !tags.contains { $0.caseInsensitiveCompare(normalized) == .orderedSame }
    }

    private func iconLabel(for iconName: String) -> String {
        switch iconName {
        case "tag.fill": return "Generico"
        case "cart.fill": return "Spesa"
        case "tshirt.fill": return "Vestiti"
        case "figure.run": return "Sport"
        case "desktopcomputer": return "Elettronica"
        case "house.fill": return "Casa"
        case "sparkles": return "Beauty"
        case "book.fill": return "Libri"
        case "fork.knife": return "Ristorante"
        case "cup.and.saucer.fill": return "Caffè"
        case "gift.fill": return "Regali"
        case "heart.fill": return "Benessere"
        default: return iconName
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        if allMarkedForDeletion {
                            pendingDeletedTags.subtract(allTags)
                        } else {
                            pendingDeletedTags.formUnion(allTags)
                        }
                    } label: {
                        Label(
                            allMarkedForDeletion ? "Ripristina tutti i tag" : "Elimina tutti i tag",
                            systemImage: allMarkedForDeletion ? "arrow.uturn.backward.circle.fill" : "trash.fill"
                        )
                        .foregroundStyle(allMarkedForDeletion ? .orange : .red)
                    }
                    .disabled(tags.isEmpty)
                }

                Section {
                    if tags.isEmpty {
                        Text("Nessun tag disponibile.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(sortedTags, id: \.self) { tag in
                            let isPending = pendingDeletedTags.contains(tag)

                            HStack(spacing: 12) {
                                Label(tag, systemImage: iconForTag(tag))
                                    .strikethrough(isPending)

                                Spacer()

                                Button {
                                    editingTag = tag
                                    editedTagText = tag
                                    editedTagIconName = iconForTag(tag)
                                    isShowingEditTagSheet = true
                                } label: {
                                    Image(systemName: "pencil")
                                }
                                .buttonStyle(.plain)

                                Button(role: .destructive) {
                                    if isPending {
                                        pendingDeletedTags.remove(tag)
                                    } else {
                                        pendingDeletedTags.insert(tag)
                                    }
                                } label: {
                                    Image(systemName: isPending ? "arrow.uturn.backward.circle" : "trash")
                                        .foregroundStyle(isPending ? .orange : .red)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                } header: {
                    HStack {
                        Text("Tag")
                        Spacer()
                        Button {
                            isAscendingOrder.toggle()
                        } label: {
                            Label(
                                isAscendingOrder ? "A-Z" : "Z-A",
                                systemImage: "arrow.up.arrow.down.circle"
                            )
                            .labelStyle(.titleAndIcon)
                        }
                        .buttonStyle(.plain)
                    }
                    .textCase(nil)
                }
            }
            .navigationTitle("Modifica tag")
            .sheet(isPresented: $isShowingEditTagSheet) {
                NavigationStack {
                    Form {
                        Section("Modifica tag") {
                            TextField("Nome tag", text: $editedTagText)
                                .textInputAutocapitalization(.words)
                                .autocorrectionDisabled()

                            Picker("Icona", selection: $editedTagIconName) {
                                ForEach(CardTagCatalog.customIconOptions, id: \.self) { iconName in
                                    Label(iconLabel(for: iconName), systemImage: iconName)
                                        .tag(iconName)
                                }
                            }
                            .pickerStyle(.menu)
                        }
                    }
                    .navigationTitle("Modifica tag")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Annulla") {
                                editingTag = nil
                                editedTagText = ""
                                editedTagIconName = "tag.fill"
                                isShowingEditTagSheet = false
                            }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Salva") {
                                guard let editingTag else {
                                    return
                                }
                                onRenameTag(editingTag, editedTagText, editedTagIconName)
                                self.editingTag = nil
                                editedTagText = ""
                                editedTagIconName = "tag.fill"
                                isShowingEditTagSheet = false
                            }
                            .disabled(!canSaveEditedTag)
                        }
                    }
                }
            }
            .sheet(isPresented: $isShowingAddTagSheet) {
                NavigationStack {
                    Form {
                        Section("Nuovo tag") {
                            TextField("Nome tag", text: $newTagText)
                                .textInputAutocapitalization(.words)
                                .autocorrectionDisabled()

                            Picker("Icona", selection: $newTagIconName) {
                                ForEach(CardTagCatalog.customIconOptions, id: \.self) { iconName in
                                    Label(iconLabel(for: iconName), systemImage: iconName)
                                        .tag(iconName)
                                }
                            }
                            .pickerStyle(.menu)
                        }
                    }
                    .navigationTitle("Aggiungi tag")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Annulla") {
                                newTagText = ""
                                newTagIconName = "tag.fill"
                                isShowingAddTagSheet = false
                            }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Aggiungi") {
                                let success = onAddTag(newTagText, newTagIconName)
                                if success {
                                    newTagText = ""
                                    newTagIconName = "tag.fill"
                                    isShowingAddTagSheet = false
                                }
                            }
                            .disabled(!canAddNewTag)
                        }
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingAddTagSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
    }
}
