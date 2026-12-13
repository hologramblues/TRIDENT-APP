import Foundation

/// Position unique du reading. Les appareils n'avancent jamais leur propre copie.
struct OraclePlayback {
    let session = UUID().uuidString
    private(set) var readingID = ""
    private(set) var cues: [String] = []
    private(set) var index = 0
    private(set) var revision = 0
    private var commands: [String] = []

    var snapshot: [String: Any] {
        ["session": session, "readingID": readingID, "revision": revision,
         "cue": cues.isEmpty ? "" : cues[index], "index": index, "count": cues.count]
    }
    mutating func configurationChanged() { revision += 1 }
    mutating func prepare(_ id: String) {
        guard readingID.isEmpty, !id.isEmpty else { return }
        readingID = id; index = 0; cues = []; revision += 1
    }
    /// Un résultat tardif ne remplace jamais le spectateur choisi entre-temps.
    mutating func load(_ id: String, cues incoming: [String], select: Bool = false) {
        guard !id.isEmpty, select || (readingID == id && cues.isEmpty) else { return }
        let lines = incoming.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard !lines.isEmpty, lines.count <= 30,
              lines.allSatisfy({ !$0.isEmpty && $0.count <= 14 && !$0.contains("\n") && !$0.contains("\r") }) else { return }
        readingID = id; cues = lines; index = 0; revision += 1
    }
    mutating func clear(_ id: String? = nil) {
        guard id == nil || id == readingID else { return }
        readingID = ""; cues = []; index = 0; revision += 1
    }
    @discardableResult mutating func move(_ delta: Int) -> Bool {
        guard !cues.isEmpty, delta == 1 || delta == -1 else { return false }
        let next = min(max(0, index + delta), cues.count - 1)
        guard next != index else { return false }
        index = next; revision += 1; return true
    }
    mutating func receive(_ message: [String: Any]) {
        guard let id = message["commandID"] as? String, !commands.contains(id),
              message["session"] as? String == session,
              message["readingID"] as? String == readingID,
              message["revision"] as? Int == revision,
              let delta = message["delta"] as? Int else { return }
        commands.append(id); if commands.count > 100 { commands.removeFirst() }
        move(delta)
    }
}
