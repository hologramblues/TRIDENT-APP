import SwiftUI
import WatchConnectivity

@main
struct TridentWatchApp: App {
    @StateObject private var connection = OracleWatchConnection()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            OracleWatchView(connection: connection)
                .onAppear { connection.setActive(scenePhase == .active) }
                .onChange(of: scenePhase) { phase in
                    connection.setActive(phase == .active)
                }
        }
    }
}

private struct OracleWatchView: View {
    @ObservedObject var connection: OracleWatchConnection

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 10) {
                Spacer(minLength: 0)
                Text(connection.snapshot?.cue.isEmpty == false ? connection.snapshot!.cue : "—")
                    .font(.system(size: 29, weight: .medium, design: .monospaced))
                    .minimumScaleFactor(0.55)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                HStack(spacing: 7) {
                    Circle()
                        .fill(Color.white.opacity(connection.ready ? 0.55 : 0.16))
                        .frame(width: 4, height: 4)
                        .accessibilityLabel(connection.ready ? "Connecté" : "Connexion indisponible")
                    if let snapshot = connection.snapshot, snapshot.count > 0 {
                        Text("\(snapshot.index + 1)/\(snapshot.count)")
                            .monospacedDigit()
                    } else {
                        Text("—")
                    }
                }
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.4))
                .padding(.bottom, 5)
            }
            .padding(.horizontal, 8)
            .frame(width: geometry.size.width, height: geometry.size.height)
            .contentShape(Rectangle())
            // Le double tap est évalué avant le simple : aucun +1 intermédiaire.
            .gesture(TapGesture(count: 2).exclusively(before: TapGesture(count: 1))
                .onEnded { gesture in
                    switch gesture {
                    case .first: connection.navigate(-1)
                    case .second: connection.navigate(1)
                    }
                })
            .accessibilityHint("Touchez pour avancer, touchez deux fois pour revenir.")
            .accessibilityAction(named: Text("Indication suivante")) { connection.navigate(1) }
            .accessibilityAction(named: Text("Indication précédente")) { connection.navigate(-1) }
        }
        .background(Color.black.ignoresSafeArea())
        .foregroundStyle(.white)
    }
}

private struct OracleWatchSnapshot {
    let session: String
    let readingID: String
    let revision: Int
    let cue: String
    let index: Int
    let count: Int

    init?(_ dictionary: [String: Any]) {
        guard let session = dictionary["session"] as? String, UUID(uuidString: session) != nil,
              let readingID = dictionary["readingID"] as? String,
              let revision = dictionary["revision"] as? Int, revision >= 0,
              let cue = dictionary["cue"] as? String,
              let index = dictionary["index"] as? Int,
              let count = dictionary["count"] as? Int, count >= 0,
              (count == 0 ? index == 0 : (index >= 0 && index < count)) else { return nil }
        self.session = session
        self.readingID = readingID
        self.revision = revision
        self.cue = cue
        self.index = index
        self.count = count
    }
}

@MainActor
private final class OracleWatchConnection: NSObject, ObservableObject, WCSessionDelegate {
    @Published private(set) var snapshot: OracleWatchSnapshot?
    @Published private(set) var ready = false
    private let transport: WCSession? = WCSession.isSupported() ? WCSession.default : nil
    private var active = false
    private var fresh = false
    private var lastSession: String?
    private var lastRevision = -1
    private var pendingID: UUID?
    private var timeout: Task<Void, Never>?

    override init() {
        super.init()
        transport?.delegate = self
        transport?.activate()
    }

    func setActive(_ active: Bool) {
        guard self.active != active else { return }
        self.active = active
        invalidate()
        if active { sync() }
    }

    private func invalidate() {
        timeout?.cancel()
        timeout = nil
        pendingID = nil
        fresh = false
        ready = false
        // Aucun texte de spectateur ne reste publié pendant l'inactivité.
        snapshot = nil
    }

    private func sync() {
        guard active, pendingID == nil else { return }
        request(["command": "sync"], isSync: true)
    }

    func navigate(_ delta: Int) {
        guard active, pendingID == nil else { return }
        guard fresh, let snapshot else { sync(); return }
        guard snapshot.count > 0, delta == 1 || delta == -1 else { return }
        request([
            "command": "navigate", "commandID": UUID().uuidString,
            "session": snapshot.session, "readingID": snapshot.readingID,
            "revision": snapshot.revision, "delta": delta
        ], isSync: false)
    }

    private func request(_ message: [String: Any], isSync: Bool) {
        guard let transport, transport.activationState == .activated, transport.isReachable else {
            invalidate()
            return
        }
        let id = UUID()
        pendingID = id
        ready = false
        timeout = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: 4_000_000_000) } catch { return }
            guard let self, self.pendingID == id else { return }
            self.invalidate()
        }
        // sendMessage seulement : une commande perdue ne sera jamais rejouée plus tard.
        transport.sendMessage(message, replyHandler: { [weak self] reply in
            Task { @MainActor in self?.complete(reply, id: id, isSync: isSync) }
        }, errorHandler: { [weak self] _ in
            Task { @MainActor in
                guard let self, self.pendingID == id else { return }
                self.invalidate()
            }
        })
    }

    private func complete(_ reply: [String: Any], id: UUID, isSync: Bool) {
        guard active, pendingID == id else { return }
        timeout?.cancel()
        timeout = nil
        pendingID = nil
        guard let incoming = OracleWatchSnapshot(reply) else { invalidate(); return }
        if !isSync && incoming.session != lastSession {
            invalidate(); sync(); return
        }
        if isSync { fresh = true }
        accept(incoming, authoritative: isSync)
        ready = fresh && snapshot != nil && transport?.isReachable == true
    }

    private func accept(_ incoming: OracleWatchSnapshot, authoritative: Bool = false) {
        guard active, fresh else { return }
        if incoming.session == lastSession {
            guard incoming.revision >= lastRevision else { return }
        } else {
            guard authoritative else { return }
            lastSession = incoming.session
        }
        lastRevision = incoming.revision
        snapshot = incoming
    }

    private func received(_ dictionary: [String: Any]) {
        guard let incoming = OracleWatchSnapshot(dictionary) else { return }
        // Après réveil, seule une réponse sync fraîche autorise l'affichage.
        if fresh && incoming.session != lastSession { sync(); return }
        accept(incoming)
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor [weak self] in self?.sync() }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.invalidate()
            if self.transport?.isReachable == true { self.sync() }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        Task { @MainActor [weak self] in self?.received(message) }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        Task { @MainActor [weak self] in self?.received(applicationContext) }
    }
}
