import SwiftUI
import SwiftData

extension SettingsView {
    func summaryTextColor(for kind: SummaryKind) -> Color {
        switch kind {
        case .added:
            return .green
        case .modified:
            return .orange
        case .deleted:
            return .red
        }
    }

    func iconBinding(for tag: String) -> Binding<String> {
        Binding(
            get: { icon(for: tag) },
            set: { newIcon in
                draftTagIcons[tag] = newIcon
            }
        )
    }

    func icon(for tag: String) -> String {
        if let selected = draftTagIcons[tag], CardTagCatalog.customIconOptions.contains(selected) {
            return selected
        }

        if let savedCustomIcon = CardTagCatalog.customIconName(for: tag), CardTagCatalog.customIconOptions.contains(savedCustomIcon) {
            return savedCustomIcon
        }

        return CardTagCatalog.iconName(for: tag)
    }

    func iconLabel(for iconName: String) -> String {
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
}
