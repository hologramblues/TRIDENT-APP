import Foundation
import Combine
import WebKit
import UIKit

// ————————————————————— Pont natif du hub —————————————————————
// Contrat défini par CLAUDE-HUB-INTEGRATION.md : le HTML détecte
// window.webkit.messageHandlers.hub ; JS→natif via postMessage({cmd,...}),
// natif→JS via window.hubFromNative({type,...}).

@MainActor
final class HubBridge: NSObject, WKScriptMessageHandler {
    weak var webView: WKWebView?
    private let app: AppState
    private let speech = SpeechCapture()
    private var oracleReady = false
    private var deliveringOracle = false
    private var deliveringDestination = false
    private var apiRequests = Set<String>()
    private var cancellables = Set<AnyCancellable>()

    init(app: AppState) {
        self.app = app
        super.init()

        app.$oracleInputs.dropFirst().sink { [weak self] _ in
            Task { @MainActor in self?.deliverOracle() }
        }.store(in: &cancellables)
        app.$hubRequest.dropFirst().sink { [weak self] _ in
            Task { @MainActor in self?.deliverDestination() }
        }.store(in: &cancellables)
        let oracle = OracleRemoteService.shared
        oracle.onChange = { [weak self] snapshot in
            var payload = snapshot; payload["type"] = "oracleState"
            self?.emit(payload)
        }
        let ps = PeekSmithService.shared
        ps.onStatusChange = { [weak self] ok, nom in
            self?.emit(["type": "psStatus", "connected": ok, "name": nom ?? ""])
            if ok, !oracle.playback.readingID.isEmpty { oracle.resendPeek() }
        }
        ps.onButton = { [weak self] btn in
            if !oracle.peekButton(btn), self?.app.screen == .hub { self?.emit(["type": "psButton", "btn": btn]) }
        }

        // le hub attend le transcript CUMULÉ — il fait son propre parsing
        speech.$rawTranscript
            .dropFirst()
            .sink { [weak self] t in self?.emit(["type": "speech", "text": t]) }
            .store(in: &cancellables)
        speech.$errorMessage
            .compactMap { $0 }
            .sink { [weak self] e in self?.emit(["type": "speechError", "error": e]) }
            .store(in: &cancellables)
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let cmd = body["cmd"] as? String else { return }
        // Les commandes sensibles ne proviennent que du document local principal.
        guard message.frameInfo.isMainFrame, message.frameInfo.request.url?.isFileURL == true else { return }
        switch cmd {
        case "oracleReady":
            oracleReady = true
            deliverDestination()
            deliverOracle()
        case "openPreparation":
            app.screen = .preparation
        case "oraclePrepare":
            if let id = body["id"] as? String { OracleRemoteService.shared.prepare(id) }
        case "oracleLoad", "oracleSelect":
            if let id = body["id"] as? String, let cues = body["cues"] as? [String] {
                OracleRemoteService.shared.load(id, cues: cues, select: cmd == "oracleSelect")
                if cmd == "oracleSelect" { app.screen = .oracleStage }
            }
        case "oracleClear":
            OracleRemoteService.shared.clear(body["id"] as? String)
        case "oracleMove":
            if let delta = body["delta"] as? Int { OracleRemoteService.shared.move(delta) }
        case "apiCall":
            guard let id = body["id"] as? String, !apiRequests.contains(id),
                  let system = body["system"] as? String, let user = body["user"] as? String else { return }
            guard apiRequests.count < 3, system.count <= 20000, user.count <= 20000 else {
                emit(["type": "apiError", "id": id, "error": "Trop de demandes. Réessayez."])
                return
            }
            guard !KeychainStore.getKey().isEmpty else {
                emit(["type": "apiError", "id": id, "error": "Renseignez la clé dans les réglages de Trident."])
                return
            }
            apiRequests.insert(id)
            Task {
                defer { apiRequests.remove(id) }
                do {
                    let service = DeductionService(keyProvider: { KeychainStore.getKey() })
                    let text = try await service.callAPI([APIMessage(role: "user", content: user)], system: system)
                    emit(["type": "apiResult", "id": id, "text": text])
                } catch {
                    emit(["type": "apiError", "id": id, "error": "Lecture indisponible. Réessayez."])
                }
            }
        case "haptic":
            // pattern [ms, pause, ms…] : léger si bref, medium sinon
            let pattern = (body["pattern"] as? [Int]) ?? []
            let style: UIImpactFeedbackGenerator.FeedbackStyle = pattern.reduce(0, +) > 60 ? .medium : .light
            UIImpactFeedbackGenerator(style: style).impactOccurred()
        case "openURL":
            if let s = body["url"] as? String, let url = URL(string: s) {
                UIApplication.shared.open(url) // https ET schemes custom (shortcuts:// …)
            }
        case "psConnect":
            PeekSmithService.shared.start() // première popup Bluetooth ici, jamais avant
        case "psSend":
            if OracleRemoteService.shared.playback.readingID.isEmpty,
               let texte = body["text"] as? String { PeekSmithService.shared.send(texte) }
        case "speechStart":
            speech.start()
        case "speechStop":
            speech.stop()
        case "openTrident":
            OracleRemoteService.shared.clear()
            app.screen = .notes // la tuile Trident du hub bascule vers le faux Notes natif
        default:
            break
        }
    }

    private func deliverDestination() {
        guard oracleReady, !deliveringDestination, let payload = app.hubRequest,
              let webView, let data = try? JSONSerialization.data(withJSONObject: payload),
              let json = String(data: data, encoding: .utf8) else { return }
        deliveringDestination = true
        webView.evaluateJavaScript("window.hubOpen(\(json))") { [weak self] result, error in
            guard let self else { return }
            self.deliveringDestination = false
            if self.app.hubRequest?["token"] == payload["token"] {
                if error == nil, result as? Bool == true {
                    self.app.hubRequest = nil
                    self.app.hubNavigationError = false
                } else { self.app.hubNavigationError = true }
            } else { self.deliverDestination() }
        }
    }

    private func deliverOracle() {
        guard oracleReady, !deliveringOracle, let payload = app.oracleInputs.first,
              let webView else { return }
        var enriched = payload
        enriched["habillage"] = UserDefaults.standard.string(forKey: "tr_or_style") ?? "intuition nue"
        guard let data = try? JSONSerialization.data(withJSONObject: enriched),
              let json = String(data: data, encoding: .utf8) else { return }
        deliveringOracle = true
        webView.evaluateJavaScript("window.oracleReceive(\(json))") { [weak self] result, error in
            guard let self else { return }
            self.deliveringOracle = false
            if error == nil, result as? Bool == true {
                self.app.oracleInputs.removeAll { $0["id"] == payload["id"] }
                self.deliverOracle()
            }
        }
    }

    private func emit(_ payload: [String: Any]) {
        guard let webView,
              let data = try? JSONSerialization.data(withJSONObject: payload),
              let json = String(data: data, encoding: .utf8) else { return }
        webView.evaluateJavaScript("window.hubFromNative(\(json))", completionHandler: nil)
    }
}
