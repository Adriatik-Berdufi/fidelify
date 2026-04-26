import SwiftUI

struct StyledTextField: View {
    let title: String
    @Binding var text: String
    let icon: String
    var monospaced = false
    var helperMessage: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundStyle(Color(red: 0.16, green: 0.49, blue: 0.53))
                    .frame(width: 18)

                TextField(title, text: $text)
                    .font(monospaced ? .body.monospaced() : .body)
            }
            .padding(14)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(0.45), lineWidth: 1)
            )

            if let helperMessage {
                Text(helperMessage)
                    .font(.caption2)
                    .foregroundStyle(.orange)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)
            }
        }
    }
}
