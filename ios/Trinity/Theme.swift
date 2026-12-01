import SwiftUI

enum Theme {
    static let bg = Color(red: 0.085, green: 0.08, blue: 0.075)
    static let fg = Color(red: 0.93, green: 0.92, blue: 0.89)
    static let warm = Color(red: 0.45, green: 0.38, blue: 0.30)
    static let tints: [Color] = [
        Color(red: 0.36, green: 0.38, blue: 0.62), // indigo
        Color(red: 0.30, green: 0.50, blue: 0.40), // green
        Color(red: 0.78, green: 0.45, blue: 0.30), // clay
        Color(red: 0.66, green: 0.36, blue: 0.45), // rose
        Color(red: 0.28, green: 0.52, blue: 0.60), // teal
        Color(red: 0.62, green: 0.56, blue: 0.36), // ochre
    ]
    static let symbols = [
        "moon.fill", "briefcase.fill", "figure.2.and.child.holdinghands", "book.fill",
        "dumbbell.fill", "fork.knife", "car.fill", "leaf.fill", "laptopcomputer", "circle.fill",
    ]
}

extension Mode {
    var color: Color { Theme.tints[tint % Theme.tints.count] }
}

struct Backdrop: View {
    var glow: Color = Theme.warm
    var body: some View {
        ZStack {
            Theme.bg
            RadialGradient(colors: [glow.opacity(0.35), .clear], center: .init(x: 0.5, y: 0.42), startRadius: 0, endRadius: 380)
        }
        .ignoresSafeArea()
    }
}

/// The on-screen likeness of a physical card: place, mode, and the tail of its UID.
struct Tile<Middle: View>: View {
    var title: String
    var mode: Mode?
    var uid: String
    var big = false
    var fullUID = false
    @ViewBuilder var middle: Middle

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Text(title).font(.system(size: big ? 22 : 18, weight: .semibold)).lineLimit(1)
                Spacer()
                Image(systemName: mode?.symbol ?? "questionmark").font(.system(size: big ? 18 : 15, weight: .medium)).foregroundStyle(Theme.fg.opacity(0.7))
            }
            Spacer(minLength: 0)
            middle
            Spacer(minLength: 0)
            HStack {
                Text(mode?.name ?? "No mode").font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.fg.opacity(0.6))
                Spacer()
                Text(fullUID ? uid : "··" + uid.suffix(5)).font(.system(size: 11, design: .monospaced)).foregroundStyle(Theme.fg.opacity(0.4))
            }
        }
        .padding(big ? 24 : 20)
        .frame(maxWidth: .infinity).frame(height: big ? 216 : 204)
        .contentShape(.rect)
        .glassEffect(.regular.tint((mode?.color ?? .gray).opacity(0.28)), in: .rect(cornerRadius: big ? 26 : 22, style: .continuous))
    }
}

extension Tile where Middle == EmptyView {
    init(title: String, mode: Mode?, uid: String, big: Bool = false, fullUID: Bool = false) {
        self.init(title: title, mode: mode, uid: uid, big: big, fullUID: fullUID) { EmptyView() }
    }
}

struct GlassButton: View {
    var title: String
    var symbol: String? = "wave.3.right"
    var tint: Color? = nil
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if let symbol { Label(title, systemImage: symbol) } else { Text(title) }
            }
            .font(.system(size: 17, weight: .semibold))
            .frame(maxWidth: .infinity).frame(height: 54)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(tint.map { .regular.tint($0.opacity(0.5)).interactive() } ?? .regular.interactive(), in: .capsule)
    }
}

struct CircleButton: View {
    var symbol: String
    var size: CGFloat = 44
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: size * 0.36, weight: .semibold))
                .frame(width: size, height: size).contentShape(.circle)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
    }
}

extension View {
    func dim(_ o: Double = 0.6) -> some View { foregroundStyle(Theme.fg.opacity(o)) }
}
