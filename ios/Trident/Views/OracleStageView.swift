import SwiftUI

/// Téléphone caché : pas de texte sensible ni de bouton lumineux.
struct OracleStageView: View {
    @EnvironmentObject var app: AppState
    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black.ignoresSafeArea()
            Color.black.frame(width: 72, height: 72)
                .contentShape(Rectangle())
                .onLongPressGesture(minimumDuration: 1.2) { app.screen = .preparation }
                .accessibilityLabel("Revenir à la préparation")
        }
    }
}
