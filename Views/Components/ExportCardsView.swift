import SwiftUI
import SwiftData

struct ExportCardsView: View {
    @Environment(\.dismiss) private var dismiss

    let cards: [Item]
    let onExport: ([Item]) -> Void
    @State private var selectedIDs: Set<PersistentIdentifier> = []

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if cards.isEmpty {
                    ContentUnavailableView("Nessuna card", systemImage: "tray")
                        .frame(maxHeight: .infinity)
                } else {
                    List(cards, id: \.persistentModelID) { card in
                        Button {
                            toggleSelection(for: card.persistentModelID)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: selectedIDs.contains(card.persistentModelID) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selectedIDs.contains(card.persistentModelID) ? Color.accentColor : Color.secondary)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(card.storeName)
                                        .foregroundStyle(.primary)
                                    Text(card.barcodeValue)
                                        .font(.caption.monospaced())
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .listStyle(.plain)

                    VStack(spacing: 10) {
                        Button("Esporta (\(selectedCards.count))") {
                            onExport(selectedCards)
                            dismiss()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(selectedCards.isEmpty)
                        .frame(maxWidth: .infinity)
                    }
                    .padding()
                }
            }
            .navigationTitle("Esporta Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(selectedIDs.count == cards.count ? "Deseleziona" : "Seleziona tutte") {
                        if selectedIDs.count == cards.count {
                            selectedIDs.removeAll()
                        } else {
                            selectedIDs = Set(cards.map(\.persistentModelID))
                        }
                    }
                    .disabled(cards.isEmpty)
                }
            }
        }
    }

    private var selectedCards: [Item] {
        cards.filter { selectedIDs.contains($0.persistentModelID) }
    }

    private func toggleSelection(for id: PersistentIdentifier) {
        if selectedIDs.contains(id) {
            selectedIDs.remove(id)
        } else {
            selectedIDs.insert(id)
        }
    }
}
