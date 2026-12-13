import Foundation
import Combine
import WatchConnectivity

/// L'état vit sur l'iPhone, indépendamment des timers JavaScript de la webview.
@MainActor
final class OracleRemoteService: NSObject, ObservableObject, WCSessionDelegate {
    static let shared = OracleRemoteService()
    @Published private(set) var playback = OraclePlayback()
    @Published private(set) var watchStatus = "Vérification…"
    @Published private(set) var watchEnabled = UserDefaults.standard.object(forKey: "tr_or_watch") as? Bool ?? true
    @Published private(set) var peekEnabled = UserDefaults.standard.object(forKey: "tr_or_peek") as? Bool ?? true
    var onChange: (([String: Any]) -> Void)?
    private var session: WCSession?

    override init() {
        super.init()
        if WCSession.isSupported() {
            session = WCSession.default
            session?.delegate = self
            session?.activate()
        }
    }
    func setOutputs(watch: Bool, peek: Bool) {
        guard playback.readingID.isEmpty else { return }
        watchEnabled = watch; peekEnabled = peek
        UserDefaults.standard.set(watch, forKey: "tr_or_watch")
        UserDefaults.standard.set(peek, forKey: "tr_or_peek")
        playback.configurationChanged()
        publish()
    }
    private var watchSnapshot: [String: Any] {
        var state = playback.snapshot
        if !watchEnabled { state["readingID"] = ""; state["cue"] = ""; state["index"] = 0; state["count"] = 0 }
        return state
    }
    func prepare(_ id: String) { playback.prepare(id); publish() }
    func load(_ id: String, cues: [String], select: Bool) { playback.load(id, cues: cues, select: select); publish() }
    func clear(_ id: String? = nil) {
        let wasActive = !playback.readingID.isEmpty
        playback.clear(id)
        if wasActive && playback.readingID.isEmpty { PeekSmithService.shared.send("") }
        publish()
    }
    func move(_ delta: Int) { if playback.move(delta) { publish() } }
    /// Les numéros sont ceux du protocole existant ; à confirmer sur le matériel.
    func peekButton(_ button: Int) -> Bool {
        guard !playback.readingID.isEmpty else { return false }
        guard peekEnabled else { return true }
        if button == 1 { move(1) }
        if button == 2 { move(-1) }
        return true // une touche Oracle ne déclenche jamais un autre effet du hub
    }
    func resendPeek() {
        guard peekEnabled else { return }
        PeekSmithService.shared.send(playback.snapshot["cue"] as? String ?? "")
    }
    private func publish() {
        let state = playback.snapshot
        if !playback.readingID.isEmpty { resendPeek() }
        onChange?(state)
        watchStatus = session?.activationState != .activated ? "Vérification…" : session?.isPaired != true ? "Non jumelée" : session?.isWatchAppInstalled != true ? "App à installer" : session?.isReachable == true ? "Connectée" : "Hors portée"
        guard let session, session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        try? session.updateApplicationContext(watchSnapshot)
        if session.isReachable { session.sendMessage(watchSnapshot, replyHandler: nil, errorHandler: { _ in }) }
    }
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in self.publish() }
    }
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in self.publish() }
    }
    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        Task { @MainActor in
            if self.watchEnabled, message["command"] as? String == "navigate" {
                self.playback.receive(message)
                self.publish()
            }
            replyHandler(self.watchSnapshot)
        }
    }
}
