import SwiftUI

struct RootView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        content
            .overlay { if scenePhase != .active { Color.black.ignoresSafeArea() } }
            .onChange(of: app.screen, perform: updateIdleTimer)
            // discrétion : dès que l'app passe en arrière-plan (sélecteur d'apps,
            // capture iOS), la révélation est cachée — aucun mot ne doit apparaître
            // sur la vignette du multitâche
            .onChange(of: scenePhase) { phase in
                if phase != .active { app.notesHide() }
            }
    }

    /// Keep-awake : l'écran ne doit JAMAIS se verrouiller pendant le tour
    /// (cycle, chargement, Notes en attente, ou hub en performance). Gain vs la PWA.
    private func updateIdleTimer(_ s: Screen) {
        let keepAwake = s == .cycle || s == .loading || s == .notes || s == .hub || s == .oracleStage
        UIApplication.shared.isIdleTimerDisabled = keepAwake
    }

    // AnyView par cas : coupe l'inférence de type combinée des 5 écrans,
    // qui faisait dépasser le budget du type-checker.
    private var content: AnyView {
        switch app.screen {
        case .lock: return AnyView(LockView())
        case .preparation: return AnyView(PreparationView())
        case .oracleStage: return AnyView(OracleStageView())
        case .hub: return AnyView(
            ZStack {
                Color.black.ignoresSafeArea()
                HubView(app: app).ignoresSafeArea().opacity(app.hubRequest == nil ? 1 : 0)
                if app.hubNavigationError {
                    VStack(spacing: 20) {
                        Text("Impossible d’ouvrir cet écran.").foregroundColor(.gray)
                        Button("Revenir aux routines") { app.hubRequest = nil; app.hubNavigationError = false; app.screen = .preparation }
                    }
                }
            }
        )
        case .settings: return AnyView(SettingsView())
        case .input: return AnyView(InputView())
        case .loading: return AnyView(LoadingView())
        case .cycle: return AnyView(CycleView())
        case .notes: return AnyView(NotesView())
        }
    }
}
