import FamilyControls
import Foundation
import ManagedSettings
import Observation

struct Mode: Codable, Identifiable {
    var id = UUID()
    var name: String
    var symbol: String
    var tint: Int
    var selection = FamilyActivitySelection()
}

/// A registered NFC card, keyed by its UID. Tapping it starts its mode; only it ends that mode.
struct Card: Codable, Identifiable {
    var id: String
    var name: String
    var modeID: UUID
}

struct Lock: Codable {
    var modeID: UUID
    var cardID: String
    var started: Date
}

struct Session: Codable {
    var start: Date
    var end: Date
}

/// Everything the app knows, saved as one JSON blob. The shields themselves live in
/// ManagedSettings, which the system keeps through app kills and reboots.
@MainActor @Observable final class Store {
    static let emergencyAllowance = 5

    var modes: [Mode] = [] { didSet { save() } }
    var cards: [Card] = [] { didSet { save() } }
    private(set) var lock: Lock? { didSet { save() } }
    private(set) var sessions: [Session] = [] { didSet { save() } }
    private(set) var emergencies: [Date] = [] { didSet { save() } }

    private struct Saved: Codable {
        var modes: [Mode], cards: [Card], lock: Lock?, sessions: [Session], emergencies: [Date]
    }

    private let key = "trinity.state"
    private let shields = ManagedSettingsStore()
    private var loading = false

    init() {
        loading = true
        defer { loading = false }
        if let data = UserDefaults.standard.data(forKey: key), let s = try? JSONDecoder().decode(Saved.self, from: data) {
            modes = s.modes; cards = s.cards; lock = s.lock; sessions = s.sessions; emergencies = s.emergencies
        } else {
            modes = [
                Mode(name: "Sleep", symbol: "moon.fill", tint: 0),
                Mode(name: "Work", symbol: "briefcase.fill", tint: 1),
                Mode(name: "Family", symbol: "figure.2.and.child.holdinghands", tint: 2),
            ]
        }
        // Keep the shields in step with the saved lock (e.g. after a reinstall).
        if let lock, let m = mode(lock.modeID) { apply(m) } else { shields.clearAllSettings() }
    }

    private func save() {
        guard !loading else { return }
        let s = Saved(modes: modes, cards: cards, lock: lock, sessions: sessions, emergencies: emergencies)
        if let data = try? JSONEncoder().encode(s) { UserDefaults.standard.set(data, forKey: key) }
    }

    func mode(_ id: UUID) -> Mode? { modes.first { $0.id == id } }
    func card(_ id: String) -> Card? { cards.first { $0.id == id } }

    func start(_ card: Card) {
        guard lock == nil, let m = mode(card.modeID) else { return }
        apply(m)
        lock = Lock(modeID: m.id, cardID: card.id, started: .now)
    }

    func end() {
        guard let lock else { return }
        shields.clearAllSettings()
        sessions.append(Session(start: lock.started, end: .now))
        self.lock = nil
    }

    var emergenciesLeft: Int {
        let month = Calendar.current.dateInterval(of: .month, for: .now)!
        return max(0, Self.emergencyAllowance - emergencies.filter { month.contains($0) }.count)
    }

    func emergencyUnlock() {
        guard emergenciesLeft > 0 else { return }
        emergencies.append(.now)
        end()
    }

    /// Seconds locked since midnight, counting the lock in progress.
    func lockedToday(now: Date = .now) -> TimeInterval {
        let midnight = Calendar.current.startOfDay(for: now)
        var all = sessions.map { ($0.start, $0.end) }
        if let lock { all.append((lock.started, now)) }
        return all.reduce(0) { $0 + max(0, $1.1.timeIntervalSince(max($1.0, midnight))) }
    }

    func upsert(_ card: Card) {
        if let i = cards.firstIndex(where: { $0.id == card.id }) { cards[i] = card } else { cards.append(card) }
    }

    func delete(card id: String) { cards.removeAll { $0.id == id } }

    func addMode() -> UUID {
        let m = Mode(name: "New mode", symbol: "circle.fill", tint: modes.count % Theme.tints.count)
        modes.append(m)
        return m.id
    }

    func delete(mode id: UUID) {
        guard lock?.modeID != id, !cards.contains(where: { $0.modeID == id }) else { return }
        modes.removeAll { $0.id == id }
    }

    private func apply(_ m: Mode) {
        let s = m.selection
        shields.shield.applications = s.applicationTokens.isEmpty ? nil : s.applicationTokens
        shields.shield.applicationCategories = s.categoryTokens.isEmpty ? nil : .specific(s.categoryTokens)
        shields.shield.webDomains = s.webDomainTokens.isEmpty ? nil : s.webDomainTokens
        shields.shield.webDomainCategories = s.categoryTokens.isEmpty ? nil : .specific(s.categoryTokens)
    }
}

extension Mode {
    var blocking: String {
        let s = selection
        let parts = [
            (s.applicationTokens.count, "app"), (s.categoryTokens.count, "category"), (s.webDomainTokens.count, "site"),
        ].filter { $0.0 > 0 }.map { n, w in "\(n) \(n == 1 ? w : (w == "category" ? "categories" : w + "s"))" }
        return parts.isEmpty ? "Blocks nothing yet" : parts.joined(separator: " · ")
    }

    var blocksSomething: Bool {
        !selection.applicationTokens.isEmpty || !selection.categoryTokens.isEmpty || !selection.webDomainTokens.isEmpty
    }
}

func duration(_ t: TimeInterval) -> String {
    let m = Int(t) / 60
    return m >= 60 ? "\(m / 60)h \(m % 60)m" : "\(m)m"
}
