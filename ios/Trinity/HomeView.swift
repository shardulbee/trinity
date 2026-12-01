import SwiftUI

struct CardDraft: Identifiable {
    var uid: String
    var name: String
    var modeID: UUID?
    var isNew: Bool
    var id: String { uid }
}

struct HomeView: View {
    @Environment(Store.self) private var store
    @State private var draft: CardDraft?
    @State private var showModes = false

    var body: some View {
        ZStack {
            Backdrop()
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Unlocked").font(.system(size: 28, weight: .semibold))
                        TimelineView(.periodic(from: .now, by: 60)) { ctx in
                            Text("\(duration(store.lockedToday(now: ctx.date))) locked today").font(.system(size: 15)).dim()
                        }
                    }
                    Spacer()
                    CircleButton(symbol: "square.stack") { showModes = true }
                }
                .padding(.top, 16)

                if store.cards.isEmpty {
                    Spacer()
                    Button { Task { await add() } } label: {
                        VStack(spacing: 10) {
                            Image(systemName: "wave.3.right").font(.system(size: 22, weight: .semibold))
                            Text("Add your first card").font(.system(size: 17, weight: .semibold))
                            Text("Hold the top of your phone to it").font(.system(size: 14)).dim()
                        }
                        .frame(maxWidth: .infinity).frame(height: 204)
                        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Theme.fg.opacity(0.2), style: StrokeStyle(lineWidth: 1.5, dash: [6, 6])))
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: -130) {
                            ForEach(store.cards) { c in
                                Tile(title: c.name, mode: store.mode(c.modeID), uid: c.id)
                                    .onTapGesture { draft = CardDraft(uid: c.id, name: c.name, modeID: c.modeID, isNew: false) }
                            }
                        }
                        .padding(.vertical, 32)
                    }
                    .scrollIndicators(.hidden)
                    Text("Tap a card to start its mode.").font(.system(size: 14)).dim().padding(.bottom, 20)
                }

                HStack(spacing: 10) {
                    GlassButton(title: "Tap a card") { Task { await tap() } }
                    CircleButton(symbol: "plus", size: 54) { Task { await add() } }
                }
                .padding(.bottom, 8)
            }
            .padding(.horizontal, 24)
        }
        .sheet(item: $draft) { CardForm(draft: $0) }
        .sheet(isPresented: $showModes) { ModesView() }
    }

    /// Starts the tapped card's mode, or offers to register an unknown card.
    private func tap() async {
        guard let uid = try? await CardReader.shared.scan("Hold your phone to a card.", respond: { uid in
            if let c = store.card(uid), let m = store.mode(c.modeID) { return .ok("\(m.name) started") }
            return .ok("New card")
        }) else { return }
        if let c = store.card(uid), store.mode(c.modeID) != nil { store.start(c) } else { draft = CardDraft(uid: uid, name: "", modeID: nil, isNew: true) }
    }

    private func add() async {
        guard let uid = try? await CardReader.shared.scan("Hold your phone to the new card.") else { return }
        if let c = store.card(uid) {
            draft = CardDraft(uid: uid, name: c.name, modeID: c.modeID, isNew: false)
        } else {
            draft = CardDraft(uid: uid, name: "", modeID: nil, isNew: true)
        }
    }
}

struct LockedView: View {
    @Environment(Store.self) private var store
    let lock: Lock
    @State private var confirming = false

    var body: some View {
        let mode = store.mode(lock.modeID)
        let card = store.card(lock.cardID)
        ZStack {
            Backdrop(glow: mode?.color ?? Theme.warm)
            VStack(spacing: 0) {
                Text("Since \(lock.started.formatted(date: .omitted, time: .shortened))").font(.system(size: 15, weight: .semibold)).dim(0.65).padding(.top, 24)
                Spacer()
                Tile(title: card?.name ?? "Card", mode: mode, uid: lock.cardID, big: true) {
                    TimelineView(.periodic(from: lock.started, by: 1)) { ctx in
                        Text(clock(ctx.date.timeIntervalSince(lock.started))).font(.system(size: 44, weight: .light).monospacedDigit())
                    }
                }
                .shadow(color: .black.opacity(0.5), radius: 40, y: 24)
                VStack(spacing: 6) {
                    Text("Unlock with \(card?.name ?? "the same card")").font(.system(size: 17, weight: .medium))
                    Text(mode?.blocking ?? "").font(.system(size: 15)).dim()
                }
                .padding(.top, 36)
                Spacer()
                GlassButton(title: "Scan to unlock") { Task { await unlock() } }
                Button { confirming = true } label: {
                    Text("Emergency unlock · \(store.emergenciesLeft) left").font(.system(size: 13, weight: .medium)).dim(0.55)
                        .frame(maxWidth: .infinity).padding(.vertical, 16).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .disabled(store.emergenciesLeft == 0)
            }
            .padding(.horizontal, 24)
        }
        .confirmationDialog("Unlock without \(card?.name ?? "the card")?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Use an emergency unlock", role: .destructive) { store.emergencyUnlock() }
        } message: {
            Text("You have \(store.emergenciesLeft) left this month.")
        }
    }

    private func unlock() async {
        guard (try? await CardReader.shared.scan("Hold your phone to \(store.card(lock.cardID)?.name ?? "the card").", respond: { uid in
            if uid == lock.cardID { return .ok("Unlocked") }
            let name = store.card(lock.cardID)?.name ?? "the card that locked it"
            if let other = store.card(uid) { return .fail("That's \(other.name). Use \(name).") }
            return .fail("Not this card. Use \(name).")
        })) != nil else { return }
        store.end()
    }

    private func clock(_ t: TimeInterval) -> String {
        let s = Int(t)
        return String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60)
    }
}
