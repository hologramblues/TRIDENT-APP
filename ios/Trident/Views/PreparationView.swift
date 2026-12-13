import SwiftUI

private enum PrepPalette {
    static let background = Color(red: 0.047, green: 0.051, blue: 0.071)
    static let panel = Color(red: 0.094, green: 0.098, blue: 0.125)
    static let muted = Color(red: 0.64, green: 0.64, blue: 0.70)
    static func accent(_ name: String) -> Color {
        switch name {
        case "Bleu": return Color(red: 0.57, green: 0.72, blue: 1)
        case "Ivoire": return Color(red: 0.87, green: 0.83, blue: 0.74)
        default: return Color(red: 0.65, green: 0.61, blue: 1)
        }
    }
}
private struct PrepPanel: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(17).frame(maxWidth: .infinity, alignment: .leading)
            .background(PrepPalette.panel, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.08)))
    }
}
private struct PrepHeading: View {
    let text: String
    var body: some View {
        Text(text.uppercased()).font(.system(size: 11, weight: .semibold))
            .tracking(1.6).foregroundStyle(PrepPalette.muted).padding(.top, 10)
    }
}
private struct PrepPrimary: ButtonStyle {
    let accent: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 16, weight: .semibold))
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .foregroundStyle(Color.black).background(accent.opacity(configuration.isPressed ? 0.75 : 1), in: RoundedRectangle(cornerRadius: 13))
    }
}

/// Espace privé de préparation. Les écrans de performance conservent leur camouflage.
struct PreparationView: View {
    @EnvironmentObject var app: AppState
    @AppStorage("tr_accent") private var accentName = "Violet"
    private var accent: Color { PrepPalette.accent(accentName) }
    var body: some View {
        TabView(selection: $app.preparationTab) {
            NavigationStack(path: $app.preparationPath) {
                RoutineLibraryView()
                    .navigationDestination(for: PreparationRoutine.self) { RoutinePreparationView(routine: $0) }
            }.tabItem { Label("Routines", systemImage: "square.stack.3d.up") }.tag(0)
            NavigationStack { PreparationConnectionsView() }
                .tabItem { Label("Connexions", systemImage: "antenna.radiowaves.left.and.right") }.tag(1)
            NavigationStack { PreparationSettingsView() }
                .tabItem { Label("Réglages", systemImage: "slider.horizontal.3") }.tag(2)
        }
        .tint(accent).preferredColorScheme(.dark)
    }
}

private struct RoutineLibraryView: View {
    @EnvironmentObject var app: AppState
    @AppStorage("tr_accent") private var accentName = "Violet"
    @AppStorage("tr_or_source") private var source = "SubVox"
    @ObservedObject private var remote = OracleRemoteService.shared
    @State private var showAll = false
    private var accent: Color { PrepPalette.accent(accentName) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("TRIDENT").font(.system(size: 11, weight: .semibold)).tracking(2.3).foregroundStyle(accent)
                HStack {
                    Text("Vos routines.").font(.system(size: 32, weight: .bold))
                    Spacer()
                    Button { app.screen = .oracleStage } label: {
                        Image(systemName: "lock").frame(width: 44, height: 44).background(PrepPalette.panel, in: Circle())
                    }.accessibilityLabel("Passer à l’écran discret")
                }
                Text("Préparez ici. Jouez l’esprit libre.").font(.subheadline).foregroundStyle(PrepPalette.muted)
                NavigationLink(value: PreparationRoutine.oracle) {
                    VStack(alignment: .leading, spacing: 15) {
                        HStack {
                            Image(systemName: "sparkles").font(.title2).foregroundStyle(accent)
                                .frame(width: 44, height: 44).background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 13))
                            Spacer()
                            Image(systemName: "arrow.up.right").foregroundStyle(accent)
                        }
                        Text("L’Oracle").font(.title2.weight(.semibold)).foregroundStyle(.white)
                        Text("Un mot. Un reading personnel.").font(.subheadline).foregroundStyle(PrepPalette.muted)
                        ViewThatFits(in: .horizontal) {
                            HStack { tag(source, "mic"); outputTags }
                            VStack(alignment: .leading, spacing: 6) { tag(source, "mic"); HStack { outputTags } }
                        }
                    }.padding(20).frame(maxWidth: .infinity, alignment: .leading)
                        .background(LinearGradient(colors: [accent.opacity(0.15), PrepPalette.panel], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 22))
                        .overlay(RoundedRectangle(cornerRadius: 22).stroke(accent.opacity(0.16)))
                }.buttonStyle(.plain)
                PrepHeading(text: "Votre répertoire")
                VStack(spacing: 0) {
                    ForEach(Array(PreparationRoutine.allCases.dropFirst().prefix(showAll ? 8 : 3))) { routine in
                        NavigationLink(value: routine) {
                            HStack(spacing: 13) {
                                Image(systemName: routine.symbol).frame(width: 36, height: 36)
                                    .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 11))
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(routine.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                                    Text(routine.subtitle).font(.caption).foregroundStyle(PrepPalette.muted)
                                }
                                Spacer(minLength: 4)
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(PrepPalette.muted)
                            }.padding(16).frame(maxWidth: .infinity, alignment: .leading)
                        }.buttonStyle(.plain)
                        if routine != (showAll ? .dob : .binary) { Divider().padding(.leading, 65) }
                    }
                }.background(PrepPalette.panel, in: RoundedRectangle(cornerRadius: 18))
                Button(showAll ? "Réduire le répertoire" : "Voir les 9 routines") { showAll.toggle() }.frame(minHeight: 44)
            }.padding(22)
        }.background(PrepPalette.background).toolbar(.hidden, for: .navigationBar)
    }
    @ViewBuilder private var outputTags: some View {
        if remote.watchEnabled { tag("Watch", "applewatch") }
        if remote.peekEnabled { tag("PeekSmith", "antenna.radiowaves.left.and.right") }
    }
    private func tag(_ text: String, _ icon: String) -> some View {
        Label(text, systemImage: icon).font(.system(size: 11)).padding(.horizontal, 8).padding(.vertical, 6)
            .foregroundStyle(.white.opacity(0.8)).background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 7))
    }
}

private struct RoutinePreparationView: View {
    let routine: PreparationRoutine
    @EnvironmentObject var app: AppState
    @ObservedObject private var remote = OracleRemoteService.shared
    @AppStorage("tr_accent") private var accentName = "Violet"
    @AppStorage("tr_or_source") private var source = "SubVox"
    @AppStorage("tr_or_style") private var style = "intuition nue"
    @State private var preview = false
    @State private var hasKey = false
    private var active: Bool { !remote.playback.readingID.isEmpty }
    private var launchAllowed: Bool { routine != .oracle || (source != "Pluma · Bridge" && (remote.watchEnabled || remote.peekEnabled) && (hasKey || !remote.playback.cues.isEmpty)) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 17) {
                Text(routine == .oracle ? "READING" : "RÉPERTOIRE").font(.caption).tracking(2).foregroundStyle(PrepPalette.accent(accentName))
                Text(routine.title).font(.largeTitle.bold())
                Text(routine.subtitle).foregroundStyle(PrepPalette.muted)
                PrepHeading(text: "Préparer le tour")
                VStack(alignment: .leading, spacing: 18) {
                    PrepHeading(text: "01 · Recevoir")
                    if routine == .oracle {
                        Picker("Entrée", selection: $source) {
                            Text("SubVox").tag("SubVox")
                            Text("Pluma · Bridge").tag("Pluma · Bridge")
                            Text("Saisie manuelle").tag("Saisie manuelle")
                        }.pickerStyle(.menu).labelsHidden()
                        Text(source == "Pluma · Bridge" ? "Le raccordement Bridge reste à développer." : source == "SubVox" ? "Texte transmis par votre raccourci SubVox." : "Ajouter une fiche depuis l’écran de saisie.")
                            .font(.caption).foregroundStyle(PrepPalette.muted)
                    } else {
                        Text(routine == .trident ? "Trois mots · saisie ou raccourci" : "Réponses du spectateur").font(.subheadline)
                    }
                    Divider()
                    PrepHeading(text: routine == .oracle ? "02 · Composer" : "02 · Jouer")
                    if routine == .oracle {
                        Picker("Habillage", selection: $style) {
                            Text("Intuitif").tag("intuition nue"); Text("Tarot").tag("tarot")
                            Text("Numérologie").tag("numérologie"); Text("Astrologie").tag("astrologie")
                            Text("Lecture de main").tag("lecture de main"); Text("Prénom").tag("prénom")
                            Text("Profil de naissance").tag("profil de naissance")
                        }.pickerStyle(.menu).labelsHidden()
                        Text("Appliqué aux nouvelles captures.").font(.caption).foregroundStyle(PrepPalette.muted)
                    } else {
                        Text(routine == .trident ? "Déduction silencieuse dans le faux Notes." : "Les réglages et gestes de cet effet restent disponibles à l’ouverture.")
                            .font(.subheadline).foregroundStyle(PrepPalette.muted)
                    }
                    Divider()
                    PrepHeading(text: "03 · Recevoir les indications")
                    if routine == .oracle {
                        Toggle("Apple Watch", isOn: Binding(get: { remote.watchEnabled }, set: { remote.setOutputs(watch: $0, peek: remote.peekEnabled) })).disabled(active)
                        Toggle("PeekSmith", isOn: Binding(get: { remote.peekEnabled }, set: { remote.setOutputs(watch: remote.watchEnabled, peek: $0) })).disabled(active)
                        if active { Text("Arrêtez le reading pour modifier ses sorties.").font(.caption).foregroundStyle(PrepPalette.muted) }
                    } else { Text(routine == .trident ? "Faux Notes" : "Peek discret · réglages du hub").font(.subheadline) }
                }.modifier(PrepPanel())
                if routine == .oracle {
                    Button("Aperçu des indications →") { preview = true }.frame(minHeight: 44)
                    if active {
                        Text(remote.playback.cues.isEmpty ? "Reading en préparation" : "Reading en cours · \(remote.playback.index + 1)/\(remote.playback.cues.count)")
                            .font(.subheadline).foregroundStyle(PrepPalette.muted)
                        Button("Arrêter le reading", role: .destructive) { remote.clear() }.frame(minHeight: 44)
                    }
                    Button("Saisie et file de spectateurs") { app.openHub("oracle") }.frame(minHeight: 44)
                    if !hasKey { Text("Renseignez la clé de génération dans Réglages pour créer un reading.").font(.caption).foregroundStyle(PrepPalette.muted) }
                }
                Button { launch() } label: { Label(routine == .oracle && active ? "Reprendre le tour" : "Lancer le tour", systemImage: "play.fill") }
                    .buttonStyle(PrepPrimary(accent: PrepPalette.accent(accentName)))
                    .disabled(!launchAllowed).opacity(launchAllowed ? 1 : 0.4)
                Text(routine == .oracle ? "Écran noir pendant le tour. Maintenez le coin haut-gauche pour revenir." : "L’effet s’ouvre dans son écran de performance habituel.")
                    .font(.caption).foregroundStyle(PrepPalette.muted)
            }.padding(22)
        }.background(PrepPalette.background).navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .onAppear { hasKey = !KeychainStore.getKey().isEmpty }
            .sheet(isPresented: $preview) { OracleIndicationsPreview(watch: remote.watchEnabled, peek: remote.peekEnabled) }
            .onChange(of: remote.playback.readingID) { _ in hasKey = !KeychainStore.getKey().isEmpty }
    }
    private func launch() {
        if routine == .oracle {
            if source == "Saisie manuelle" && !active { app.openHub("oracle") }
            else { _ = HubStore.shared.webView(app: app); app.screen = .oracleStage }
        } else if routine == .trident {
            remote.clear(); app.screen = .notes
        } else { remote.clear(); app.openHub(routine.rawValue) }
    }
}

private struct OracleIndicationsPreview: View {
    let watch: Bool
    let peek: Bool
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    private let cues = ["ENVIE PARTIR", "PEUR DE PERDRE", "PAS UNE FUITE", "CHOISIR SOI"]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    Text("Un regard suffit.").font(.title.bold())
                    Text("Exemple de reading · « départ »").font(.subheadline).foregroundStyle(PrepPalette.muted)
                    if watch {
                        VStack(spacing: 20) {
                            Text(cues[index]).font(.system(size: 24, weight: .medium, design: .monospaced)).multilineTextAlignment(.center)
                            Text("\(index + 1) / \(cues.count)").font(.caption).foregroundStyle(.secondary)
                        }.padding(22).frame(width: 205, height: 230).background(.black, in: RoundedRectangle(cornerRadius: 48))
                            .overlay(RoundedRectangle(cornerRadius: 48).stroke(.gray, lineWidth: 5))
                            .contentShape(Rectangle())
                            .gesture(TapGesture(count: 2).exclusively(before: TapGesture(count: 1)).onEnded { gesture in
                                switch gesture { case .first: move(-1); case .second: move(1) }
                            }).accessibilityLabel("Exemple Apple Watch")
                    }
                    if peek {
                        Text(cues[index]).font(.system(size: 18, design: .monospaced)).foregroundStyle(.green.opacity(0.7))
                            .padding(16).background(.black, in: RoundedRectangle(cornerRadius: 9))
                    }
                    if !watch && !peek { Text("Choisissez au moins un afficheur.").foregroundStyle(.secondary) }
                    HStack(spacing: 24) {
                        Button("← Précédent") { move(-1) }.disabled(index == 0)
                        Button("Suivant →") { move(1) }.disabled(index == cues.count - 1)
                    }.frame(minHeight: 44)
                    Text("Aperçu local : rien n’est envoyé aux appareils.").font(.caption).foregroundStyle(PrepPalette.muted)
                }.padding(24)
            }.background(PrepPalette.background).toolbar { Button("Fermer") { dismiss() } }
        }.preferredColorScheme(.dark)
    }
    private func move(_ delta: Int) { index = min(max(0, index + delta), cues.count - 1) }
}

private struct PreparationConnectionsView: View {
    @EnvironmentObject var app: AppState
    @ObservedObject private var ps = PeekSmithService.shared
    @ObservedObject private var remote = OracleRemoteService.shared
    @State private var preview = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 17) {
                PrepHeading(text: "Votre matériel")
                Text("Connexions").font(.largeTitle.bold())
                Text("Les entrées et les sorties, au même endroit.").foregroundStyle(PrepPalette.muted)
                PrepHeading(text: "Entrées")
                VStack(spacing: 20) {
                    connection("SubVox", "Voix · Raccourci iOS", "mic", "À tester")
                    Divider()
                    connection("Pluma → Bridge", "Pad Iarvel", "pencil.tip", "À raccorder")
                }.modifier(PrepPanel())
                Text("SubVox transmet par votre raccourci. Trident ne peut pas vérifier sa configuration automatiquement.")
                    .font(.caption).foregroundStyle(PrepPalette.muted)
                PrepHeading(text: "Afficheurs")
                VStack(spacing: 20) {
                    connection("Apple Watch", "Tap / double tap", "applewatch", remote.watchStatus)
                    Divider()
                    connection("PeekSmith", "Suivant / précédent", "antenna.radiowaves.left.and.right", ps.isConnected ? "Connecté" : "Non connecté")
                    Button(ps.isConnected ? "PeekSmith connecté" : "Connecter le PeekSmith") {
                        _ = HubStore.shared.webView(app: app)
                        ps.start()
                    }.disabled(ps.isConnected).frame(minHeight: 44)
                }.modifier(PrepPanel())
                Button("Aperçu local des afficheurs") { preview = true }.frame(minHeight: 44)
                Button("Réglages des connexions du hub") { app.openHub("settings") }.frame(minHeight: 44)
            }.padding(22)
        }.background(PrepPalette.background).toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $preview) { OracleIndicationsPreview(watch: true, peek: true) }
    }
    private func connection(_ name: String, _ detail: String, _ icon: String, _ status: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).frame(width: 30)
            VStack(alignment: .leading, spacing: 5) { Text(name).font(.subheadline.weight(.semibold)); Text(detail).font(.caption).foregroundStyle(PrepPalette.muted) }
            Spacer(minLength: 0)
            Text(status).font(.caption).foregroundStyle(PrepPalette.muted).multilineTextAlignment(.trailing)
        }
    }
}

private struct PreparationSettingsView: View {
    @EnvironmentObject var app: AppState
    @AppStorage("tr_accent") private var accentName = "Violet"
    @State private var editingKey = false
    @State private var key = ""
    @State private var hasKey = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 17) {
                PrepHeading(text: "À votre main")
                Text("Réglages").font(.largeTitle.bold())
                Text("Préparer une fois. Retrouver ses repères.").foregroundStyle(PrepPalette.muted)
                PrepHeading(text: "Apparence")
                Picker("Couleur d’accent", selection: $accentName) {
                    ForEach(["Violet", "Bleu", "Ivoire"], id: \.self) { Text($0) }
                }.modifier(PrepPanel())
                PrepHeading(text: "Pendant le tour")
                VStack(spacing: 17) {
                    setting("Écran du téléphone", "Noir")
                    Divider(); setting("Apple Watch", "Tap / double tap")
                    Divider(); setting("PeekSmith", "Deux boutons")
                    Divider(); setting("Boutons de volume", "Non disponibles")
                }.modifier(PrepPanel())
                PrepHeading(text: "Accès privé")
                VStack(alignment: .leading, spacing: 12) {
                    Button { key = ""; editingKey = true } label: { setting("Clé de génération", hasKey ? "Enregistrée" : "À renseigner") }.frame(minHeight: 44)
                    Divider()
                    Button("Verrouillage, prédiction et journal") { app.openSettings() }.frame(minHeight: 44)
                    Divider()
                    Button("Listes, catégories et arbres") { app.openHub("lists") }.frame(minHeight: 44)
                }.modifier(PrepPanel())
            }.padding(22)
        }.background(PrepPalette.background).toolbar(.hidden, for: .navigationBar)
            .onAppear { hasKey = !KeychainStore.getKey().isEmpty }
            .sheet(isPresented: $editingKey, onDismiss: { key = ""; hasKey = !KeychainStore.getKey().isEmpty }) {
                NavigationStack {
                    Form {
                        SecureField("Nouvelle clé Anthropic", text: $key).textInputAutocapitalization(.never).autocorrectionDisabled()
                        Text("La clé est conservée sur cet appareil dans le Keychain.").font(.caption)
                    }.navigationTitle("Clé de génération").navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) { Button("Annuler") { editingKey = false } }
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Enregistrer") { KeychainStore.setKey(key.trimmingCharacters(in: .whitespacesAndNewlines)); editingKey = false }
                                    .disabled(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            }
                        }
                }.preferredColorScheme(.dark)
            }
    }
    private func setting(_ name: String, _ value: String) -> some View {
        HStack { Text(name).foregroundStyle(.white); Spacer(minLength: 12); Text(value).foregroundStyle(PrepPalette.muted).multilineTextAlignment(.trailing) }.font(.subheadline)
    }
}
