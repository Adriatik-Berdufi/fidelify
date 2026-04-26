//
//  ContentView.swift
//  private-fidelity
//
//  Created by Adriatik Berdufi on 18/04/2026.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\Item.sortOrder), SortDescriptor(\Item.createdAt, order: .reverse)]) private var cards: [Item]

    @State private var isPresentingAddCard = false
    @State private var isPresentingImportPicker = false
    @State private var isPresentingExportPicker = false
    @State private var isPresentingSettings = false
    @State private var draggedCard: Item?
    @State private var selectedCard: Item?
    @State private var importAlertMessage: String?
    @State private var exportAlertMessage: String?
    @State private var shareSheetItem: ShareSheetItem?
    @State private var allCardsFilter: AllCardsFilter = .all
    @State private var searchText = ""

    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.screenBackground
                    .ignoresSafeArea()

                if cards.isEmpty {
                    EmptyStateView {
                        isPresentingAddCard = true
                    }
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            sectionTitle("Preferiti")

                            LazyVGrid(columns: gridColumns, spacing: 12) {
                                ForEach(filteredPreferredCards) { card in
                                    cardTile(card, context: .favorites)
                                }
                            }

                            sectionTitle("Tutte le card")

                            Picker("Filtro card", selection: $allCardsFilter) {
                                ForEach(AllCardsFilter.allCases) { filter in
                                    Text(filter.title).tag(filter)
                                }
                            }
                            .pickerStyle(.segmented)

                            if allCardsFilter == .all {
                                LazyVGrid(columns: gridColumns, spacing: 12) {
                                    ForEach(filteredAllCards) { card in
                                        cardTile(card, context: .all)
                                    }
                                }
                            } else {
                                ForEach(allCardsGroupedByTag) { group in
                                    sectionTitle(CardTagCatalog.displayName(for: group.tag))

                                    LazyVGrid(columns: gridColumns, spacing: 12) {
                                        ForEach(group.cards) { card in
                                            cardTile(card, context: .all)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 6)
                        .padding(.bottom, 16)
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 4) {
                        Button {
                            isPresentingAddCard = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                        }

                        Menu {
                            Button("Impostazioni", systemImage: "gearshape") {
                                isPresentingSettings = true
                            }

                            Button("Aggiungi", systemImage: "plus.circle") {
                                isPresentingAddCard = true
                            }

                            Button("Importa", systemImage: "square.and.arrow.down") {
                                isPresentingImportPicker = true
                            }

                            Button("Esporta", systemImage: "square.and.arrow.up") {
                                isPresentingExportPicker = true
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.title3)
                        }
                    }
                }
            }
            .sheet(isPresented: $isPresentingAddCard) {
                AddCardView()
            }
            .sheet(isPresented: $isPresentingExportPicker) {
                ExportCardsView(cards: cards) { selectedCards in
                    exportCards(selectedCards)
                }
            }
            .sheet(isPresented: $isPresentingSettings) {
                SettingsView()
            }
            .fileImporter(
                isPresented: $isPresentingImportPicker,
                allowedContentTypes: [CardTransferCodec.fileType, .json],
                allowsMultipleSelection: false
            ) { result in
                importCard(from: result)
            }
            .sheet(item: $shareSheetItem) { item in
                ActivityView(activityItems: [item.url])
            }
            .navigationDestination(item: $selectedCard) { card in
                CardDetailView(card: card)
            }
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: "Cerca negozio"
            )
            .alert("Importazione", isPresented: importAlertIsPresented) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(importAlertMessage ?? "")
            }
            .alert("Esportazione", isPresented: exportAlertIsPresented) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(exportAlertMessage ?? "")
            }
        }
    }

    private var preferredCards: [Item] {
        cards
            .filter { $0.isFavorite }
            .sorted { lhs, rhs in
                if lhs.favoriteOrder == rhs.favoriteOrder {
                    return lhs.sortOrder < rhs.sortOrder
                }
                return lhs.favoriteOrder < rhs.favoriteOrder
            }
    }

    private var allCards: [Item] {
        cards.sorted { $0.sortOrder < $1.sortOrder }
    }

    private var normalizedSearchText: String {
        searchText.trimmedCardInput().lowercased()
    }

    private var filteredPreferredCards: [Item] {
        guard !normalizedSearchText.isEmpty else {
            return preferredCards
        }
        return preferredCards.filter {
            $0.storeName.lowercased().contains(normalizedSearchText)
        }
    }

    private var filteredAllCards: [Item] {
        guard !normalizedSearchText.isEmpty else {
            return allCards
        }
        return allCards.filter {
            $0.storeName.lowercased().contains(normalizedSearchText)
        }
    }

    private var allCardsGroupedByTag: [TagGroup] {
        let grouped = Dictionary(grouping: filteredAllCards) { card in
            normalizedTag(card.tag)
        }

        var groups: [TagGroup] = []
        for tag in CardTagCatalog.all where grouped[tag] != nil {
            groups.append(TagGroup(tag: tag, cards: grouped[tag] ?? []))
        }

        let knownTags = Set(CardTagCatalog.all)
        let unknownTags = grouped.keys
            .filter { !knownTags.contains($0) }
            .sorted()
        for tag in unknownTags {
            groups.append(TagGroup(tag: tag, cards: grouped[tag] ?? []))
        }

        return groups
    }

    private func normalizedTag(_ tag: String?) -> String {
        (tag ?? "").trimmedCardInput()
    }

    @ViewBuilder
    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.headline.weight(.semibold))
            .foregroundStyle(.secondary)
    }

    private enum CardListContext {
        case favorites
        case all
    }

    private enum AllCardsFilter: String, CaseIterable, Identifiable {
        case all
        case byTag

        var id: Self { self }

        var title: String {
            switch self {
            case .all:
                return "Tutte"
            case .byTag:
                return "Per Tag"
            }
        }
    }

    private struct TagGroup: Identifiable {
        let tag: String
        let cards: [Item]

        var id: String {
            tag.isEmpty ? "__no_tag__" : tag
        }
    }

    @ViewBuilder
    private func cardTile(_ card: Item, context: CardListContext) -> some View {
        switch context {
        case .favorites:
            baseCardTile(card)
                .onDrop(
                    of: [UTType.text],
                    delegate: CardDropDelegate(
                        targetCard: card,
                        cards: preferredCards,
                        draggedCard: $draggedCard,
                        onMove: moveFavoriteCard
                    )
                )
        case .all:
            baseCardTile(card)
                .onDrop(
                    of: [UTType.text],
                    delegate: CardDropDelegate(
                        targetCard: card,
                        cards: allCards,
                        draggedCard: $draggedCard,
                        onMove: moveCard
                    )
                )
        }
    }

    private func baseCardTile(_ card: Item) -> some View {
        CardRowView(card: card)
            .onTapGesture {
                selectedCard = card
            }
            .onDrag {
                draggedCard = card
                return NSItemProvider(object: NSString(string: card.barcodeValue))
            }
    }

    private var importAlertIsPresented: Binding<Bool> {
        Binding(
            get: { importAlertMessage != nil },
            set: { newValue in
                if !newValue {
                    importAlertMessage = nil
                }
            }
        )
    }

    private var exportAlertIsPresented: Binding<Bool> {
        Binding(
            get: { exportAlertMessage != nil },
            set: { newValue in
                if !newValue {
                    exportAlertMessage = nil
                }
            }
        )
    }

    private func importCard(from result: Result<[URL], Error>) {
        do {
            let urls = try result.get()
            guard let url = urls.first else {
                importAlertMessage = "Nessun file selezionato."
                return
            }

            let hasAccess = url.startAccessingSecurityScopedResource()
            defer {
                if hasAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            let fileData = try Data(contentsOf: url)
            let transferredCards = try CardTransferCodec.decodeCards(fileData)
            var nextSortOrder = (cards.map(\.sortOrder).max() ?? -1) + 1
            var nextFavoriteOrder = (cards.filter(\.isFavorite).map(\.favoriteOrder).max() ?? -1) + 1

            for transferredCard in transferredCards {
                let item = Item(
                    ownerName: transferredCard.ownerName,
                    storeName: transferredCard.storeName,
                    barcodeValue: transferredCard.barcodeValue,
                    tag: transferredCard.tag,
                    sortOrder: nextSortOrder,
                    favoriteOrder: transferredCard.isFavorite ? nextFavoriteOrder : 0,
                    isFavorite: transferredCard.isFavorite,
                    colorID: transferredCard.colorID
                )
                modelContext.insert(item)
                nextSortOrder += 1
                if transferredCard.isFavorite {
                    nextFavoriteOrder += 1
                }
            }

            try modelContext.save()
            importAlertMessage = transferredCards.count == 1
                ? "Card importata con successo."
                : "\(transferredCards.count) card importate con successo."
        } catch {
            importAlertMessage = "Importazione fallita: \(error.localizedDescription)"
        }
    }

    private func exportCards(_ selectedCards: [Item]) {
        guard !selectedCards.isEmpty else {
            exportAlertMessage = "Seleziona almeno una card da esportare."
            return
        }

        do {
            let payloads = selectedCards.map {
                CardTransferPayload(
                    ownerName: $0.ownerName,
                    storeName: $0.storeName,
                    barcodeValue: $0.barcodeValue,
                    tag: $0.tag ?? "",
                    colorID: $0.colorID,
                    isFavorite: $0.isFavorite
                )
            }
            let fileURL = try CardTransferCodec.encodeCardsToTemporaryFile(payloads)
            shareSheetItem = ShareSheetItem(url: fileURL)
        } catch {
            exportAlertMessage = "Esportazione fallita: \(error.localizedDescription)"
        }
    }

    private func moveCard(_ dragged: Item, before target: Item) {
        guard dragged.persistentModelID != target.persistentModelID else {
            return
        }

        var reorderedCards = allCards

        guard
            let fromIndex = reorderedCards.firstIndex(where: { $0.persistentModelID == dragged.persistentModelID }),
            let toIndex = reorderedCards.firstIndex(where: { $0.persistentModelID == target.persistentModelID })
        else {
            return
        }

        reorderedCards.move(fromOffsets: IndexSet(integer: fromIndex), toOffset: toIndex > fromIndex ? toIndex + 1 : toIndex)

        for (index, card) in reorderedCards.enumerated() {
            card.sortOrder = index
        }

        do {
            try modelContext.save()
        } catch {
            assertionFailure("Errore salvataggio ordinamento tutte le card: \(error.localizedDescription)")
        }
    }

    private func moveFavoriteCard(_ dragged: Item, before target: Item) {
        guard dragged.persistentModelID != target.persistentModelID else {
            return
        }

        var reorderedFavorites = preferredCards

        guard
            let fromIndex = reorderedFavorites.firstIndex(where: { $0.persistentModelID == dragged.persistentModelID }),
            let toIndex = reorderedFavorites.firstIndex(where: { $0.persistentModelID == target.persistentModelID })
        else {
            return
        }

        reorderedFavorites.move(fromOffsets: IndexSet(integer: fromIndex), toOffset: toIndex > fromIndex ? toIndex + 1 : toIndex)

        for (index, card) in reorderedFavorites.enumerated() {
            card.favoriteOrder = index
        }

        do {
            try modelContext.save()
        } catch {
            assertionFailure("Errore salvataggio ordinamento preferiti: \(error.localizedDescription)")
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Item.self, inMemory: true)
}
