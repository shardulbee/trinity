import SwiftUI

/// Name a card and choose the mode it starts. Also edits and deletes existing cards.
struct CardForm: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var draft: CardDraft
    @FocusState private var naming: Bool
    @State private var showModes = false

    var body: some View {
        let mode = draft.modeID.flatMap { store.mode($0) }
        ZStack {
            Backdrop(glow: mode?.color ?? Theme.warm)
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(draft.isNew ? "New card" : "Card").font(.system(size: 15, weight: .semibold)).dim(0.65)
                    Spacer()
                    CircleButton(symbol: "xmark", size: 40) { dismiss() }
                }
                .padding(.top, 20)

                Tile(title: "", mode: mode, uid: draft.uid, big: true, fullUID: true)
                    .overlay(alignment: .topLeading) {
                        TextField("Name", text: $draft.name, prompt: Text("Where is it?").foregroundStyle(Theme.fg.opacity(0.35)))
                            .font(.system(size: 22, weight: .semibold))
                            .focused($naming)
                            .submitLabel(.done)
                            .padding(.leading, 24).padding(.top, 20).padding(.trailing, 60)
                    }
                    .padding(.top, 24)

                Text("Starts").font(.system(size: 13, weight: .medium)).dim().padding(.top, 32)
                ScrollView(.horizontal) {
                    GlassEffectContainer {
                        HStack(spacing: 8) {
                            ForEach(store.modes) { m in
                                let on = m.id == draft.modeID
                                Button { draft.modeID = m.id; naming = false } label: {
                                    Label(m.name, systemImage: m.symbol).font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(Theme.fg.opacity(on ? 1 : 0.55))
                                        .padding(.horizontal, 16).frame(height: 44).contentShape(.capsule)
                                }
                                .buttonStyle(.plain)
                                .glassEffect(on ? .regular.tint(m.color.opacity(0.55)).interactive() : .regular.interactive(), in: .capsule)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .scrollIndicators(.hidden)
                .padding(.top, 10)

                Group {
                    if let mode {
                        if mode.blocksSomething {
                            Text("Only this card ends \(mode.name). \(mode.blocking).")
                        } else {
                            Text("Only this card ends \(mode.name). \(Text("\(mode.name) blocks nothing yet.").foregroundStyle(Theme.fg))")
                        }
                    } else {
                        Text("Pick the mode this card starts.")
                    }
                }
                .font(.system(size: 15)).dim().padding(.top, 12)

                Button("Edit modes") { showModes = true }.font(.system(size: 15, weight: .semibold)).padding(.top, 10)

                Spacer()
                if !draft.isNew {
                    Button("Delete card", role: .destructive) { store.delete(card: draft.uid); dismiss() }
                        .font(.system(size: 15, weight: .medium)).foregroundStyle(.red.opacity(0.85))
                        .frame(maxWidth: .infinity).padding(.bottom, 14)
                }
                Button {
                    guard let id = draft.modeID else { return }
                    store.upsert(Card(id: draft.uid, name: name, modeID: id))
                    dismiss()
                } label: {
                    Text("Save card").font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.bg)
                        .frame(maxWidth: .infinity).frame(height: 54)
                        .background(Theme.fg.opacity(canSave ? 1 : 0.3), in: .capsule)
                }
                .buttonStyle(.plain)
                .disabled(!canSave)
                .padding(.bottom, 8)
            }
            .padding(.horizontal, 24)
        }
        .onAppear { if draft.isNew { naming = true } }
        .sheet(isPresented: $showModes) { ModesView() }
    }

    private var name: String { draft.name.trimmingCharacters(in: .whitespaces) }
    private var canSave: Bool { !name.isEmpty && draft.modeID != nil }
}
