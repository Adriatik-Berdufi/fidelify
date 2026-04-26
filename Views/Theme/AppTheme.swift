import SwiftUI

enum AppTheme {
    struct ColorOption: Identifiable {
        let id: String
        let name: String
        let color: Color
    }

    static let screenBackground = LinearGradient(
        colors: [
            Color(uiColor: .systemBackground),
            Color(uiColor: .secondarySystemBackground)
        ],
        startPoint: .top,
        endPoint: .bottom
    )

    static let colorOptions: [ColorOption] = [
        ColorOption(id: "", name: "Automatico", color: Color(uiColor: .secondaryLabel)),
        ColorOption(id: "blue", name: "Blu", color: Color(red: 0.11, green: 0.49, blue: 0.73)),
        ColorOption(id: "green", name: "Verde", color: Color(red: 0.14, green: 0.55, blue: 0.45)),
        ColorOption(id: "teal", name: "Turchese", color: Color(red: 0.11, green: 0.56, blue: 0.58)),
        ColorOption(id: "mint", name: "Menta", color: Color(red: 0.26, green: 0.67, blue: 0.55)),
        ColorOption(id: "orange", name: "Arancio", color: Color(red: 0.75, green: 0.42, blue: 0.23)),
        ColorOption(id: "yellow", name: "Giallo", color: Color(red: 0.82, green: 0.64, blue: 0.16)),
        ColorOption(id: "red", name: "Rosso", color: Color(red: 0.72, green: 0.26, blue: 0.28)),
        ColorOption(id: "rose", name: "Rosa", color: Color(red: 0.74, green: 0.33, blue: 0.48)),
        ColorOption(id: "purple", name: "Viola", color: Color(red: 0.48, green: 0.32, blue: 0.72)),
        ColorOption(id: "indigo", name: "Indaco", color: Color(red: 0.32, green: 0.35, blue: 0.74)),
        ColorOption(id: "brown", name: "Marrone", color: Color(red: 0.53, green: 0.38, blue: 0.28)),
        ColorOption(id: "graphite", name: "Grafite", color: Color(red: 0.33, green: 0.36, blue: 0.40))
    ]

    static func tint(for card: Item) -> Color {
        if !card.colorID.isEmpty, let selected = colorOptions.first(where: { $0.id == card.colorID }) {
            return selected.color
        }

        let selectable = colorOptions.filter { !$0.id.isEmpty }
        let sum = card.storeName.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return selectable[sum % selectable.count].color
    }
}
