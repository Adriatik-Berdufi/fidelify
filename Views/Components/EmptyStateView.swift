import SwiftUI

struct EmptyStateView: View {
    var onCreateTapped: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "wallet.pass.fill")
                .font(.system(size: 44))
                .foregroundStyle(Color(red: 0.10, green: 0.45, blue: 0.52))

            Text("Nessuna Card Salvata")
                .font(.title3.weight(.bold))
                .fontDesign(.rounded)
                .foregroundStyle(.primary)

            Text("Aggiungi la prima card fedeltà e portala sempre con te.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            Button {
                onCreateTapped()
            } label: {
                Label("Aggiungi Card", systemImage: "plus")
                    .font(.headline)
                    .fontDesign(.rounded)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(Color(red: 0.12, green: 0.47, blue: 0.53), in: Capsule())
            }
        }
        .padding(24)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.5), lineWidth: 1)
        )
        .padding()
    }
}
