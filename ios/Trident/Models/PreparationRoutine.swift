import Foundation

enum PreparationRoutine: String, CaseIterable, Identifiable, Hashable {
    case oracle, trident, card, binary, prenoms, pin, csc, anagram, dob
    var id: String { rawValue }
    var title: String {
        switch self {
        case .oracle: return "L’Oracle"
        case .trident: return "Trident"
        case .card: return "Carte pensée"
        case .binary: return "Enigma"
        case .prenoms: return "Prénoms"
        case .pin: return "Code PIN"
        case .csc: return "Cryptogramme"
        case .anagram: return "Anagrammes"
        case .dob: return "Date de naissance"
        }
    }
    var subtitle: String {
        switch self {
        case .oracle: return "Un mot. Un reading personnel."
        case .trident: return "Trois mots, une pensée."
        case .card: return "Une carte à révéler."
        case .binary: return "Une pensée, quelques indices."
        case .prenoms: return "Retrouver un prénom."
        case .pin: return "Quatre chiffres secrets."
        case .csc: return "Un code à trois chiffres."
        case .anagram: return "Remonter jusqu’au mot."
        case .dob: return "Un jour qui compte."
        }
    }
    var symbol: String {
        switch self {
        case .oracle: return "sparkles"
        case .trident: return "triangle"
        case .card: return "suit.club"
        case .binary: return "circle.hexagongrid"
        case .prenoms: return "person"
        case .pin: return "key"
        case .csc: return "viewfinder"
        case .anagram: return "textformat.abc"
        case .dob: return "calendar"
        }
    }
}
