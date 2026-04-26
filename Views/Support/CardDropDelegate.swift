import SwiftUI
import SwiftData

struct CardDropDelegate: DropDelegate {
    let targetCard: Item
    let cards: [Item]
    @Binding var draggedCard: Item?
    let onMove: (Item, Item) -> Void

    func dropEntered(info: DropInfo) {
        guard let draggedCard else {
            return
        }

        guard draggedCard.persistentModelID != targetCard.persistentModelID else {
            return
        }

        let draggedExists = cards.contains { $0.persistentModelID == draggedCard.persistentModelID }
        let targetExists = cards.contains { $0.persistentModelID == targetCard.persistentModelID }

        guard draggedExists, targetExists else {
            return
        }

        onMove(draggedCard, targetCard)
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        if let draggedCard, draggedCard.persistentModelID != targetCard.persistentModelID {
            onMove(draggedCard, targetCard)
        }
        self.draggedCard = nil
        return true
    }
}
