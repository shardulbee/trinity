import FamilyControls
import SwiftUI

struct ModesView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var path: [UUID] = []

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    ForEach(store.modes) { m in
                        NavigationLink(value: m.id) {
                            HStack(spacing: 14) {
                                Image(systemName: m.symbol).font(.system(size: 15, weight: .semibold)).foregroundStyle(m.color).frame(width: 24)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(m.name).font(.system(size: 17, weight: .medium))
                                    Text(cardsText(m)).font(.system(size: 13)).dim(0.5)
                                }
                                Spacer()
                                Text(m.blocking).font(.system(size: 13)).dim(m.blocksSomething ? 0.5 : 0.85)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                } footer: {
                    Text("Each card starts one mode. Only that card ends it.")
                }
                Section {
                    Button { path.append(store.addMode()) } label: { Label("New mode", systemImage: "plus") }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bg)
            .navigationTitle("Modes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done", systemImage: "checkmark") { dismiss() } } }
            .navigationDestination(for: UUID.self) { ModeEditor(id: $0) }
        }
    }

    private func cardsText(_ m: Mode) -> String {
        let names = store.cards.filter { $0.modeID == m.id }.map(\.name)
        return names.isEmpty ? "No card yet" : names.joined(separator: ", ")
    }
}

struct ModeEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let id: UUID
    @State private var picking = false

    var body: some View {
        @Bindable var store = store
        if let i = store.modes.firstIndex(where: { $0.id == id }) {
            let m = store.modes[i]
            let locked = store.lock?.modeID == id
            let inUse = store.cards.contains { $0.modeID == id }
            Form {
                Section { TextField("Name", text: $store.modes[i].name) }
                Section("Symbol") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                        ForEach(Theme.symbols, id: \.self) { s in
                            Image(systemName: s).font(.system(size: 17, weight: .medium))
                                .frame(width: 44, height: 44)
                                .background(s == m.symbol ? m.color.opacity(0.5) : Theme.fg.opacity(0.05), in: .circle)
                                .onTapGesture { store.modes[i].symbol = s }
                        }
                    }
                    .padding(.vertical, 6)
                }
                Section("Colour") {
                    HStack {
                        ForEach(Theme.tints.indices, id: \.self) { t in
                            Circle().fill(Theme.tints[t]).frame(width: 30, height: 30)
                                .overlay(Circle().strokeBorder(Theme.fg, lineWidth: t == m.tint ? 2 : 0).padding(-4))
                                .frame(maxWidth: .infinity)
                                .onTapGesture { store.modes[i].tint = t }
                        }
                    }
                    .padding(.vertical, 6)
                }
                Section {
                    Button { picking = true } label: { Label(m.blocksSomething ? "Change apps and sites" : "Choose apps and sites", systemImage: "app.badge") }
                        .disabled(locked)
                    ForEach(Array(m.selection.applicationTokens), id: \.self) { Label($0) }
                    ForEach(Array(m.selection.categoryTokens), id: \.self) { Label($0) }
                    ForEach(Array(m.selection.webDomainTokens), id: \.self) { Label($0) }
                } header: {
                    Text("Blocks")
                } footer: {
                    if locked { Text("You can't change what a mode blocks while it's on.") }
                }
                Section {
                    Button("Delete mode", role: .destructive) { store.delete(mode: id); dismiss() }
                        .disabled(locked || inUse)
                } footer: {
                    if inUse { Text("Move or delete its cards first.") }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bg)
            .navigationTitle(m.name)
            .familyActivityPicker(isPresented: $picking, selection: $store.modes[i].selection)
        }
    }
}
