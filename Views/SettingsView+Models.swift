import SwiftUI
import SwiftData

extension SettingsView {
    struct TagRename {
        let oldTag: String
        var newTag: String
    }

    enum SummaryKind {
        case added
        case modified
        case deleted
    }

    struct SummaryEntry: Identifiable {
        let id = UUID()
        let text: String
        let kind: SummaryKind
    }
}
