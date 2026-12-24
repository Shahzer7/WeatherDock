import SwiftUI

/// Decorative only: this window never owns app icons, launch actions or pointer input.
struct DockEffectView: View {
    var store: Store
    var preview = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    var body: some View {
        ZStack {
            LinearGradient(colors: store.colors.map { $0.opacity(reduceTransparency ? 0.08 : store.preferences.tint * 0.65) }, startPoint: .topLeading, endPoint: .bottomTrailing)
            if store.preferences.motionEnabled {
                WeatherMotion(theme: store.theme, isActive: preview || store.shelfIsVisible, desktopPanel: !preview)
                    .opacity(reduceTransparency ? 0.15 : 1)
            }
        }
        .mask(RoundedRectangle(cornerRadius: store.preferences.radius).fill(.white).padding(3).blur(radius: 3))
        .animation(reduceMotion || !store.preferences.motionEnabled ? nil : .easeInOut(duration: 0.8), value: store.theme)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A labeled illustration in the studio, never a second on-desktop launcher.
struct DockPreviewView: View {
    var store: Store
    private let symbols = ["face.smiling.fill", "safari.fill", "folder.fill", "calendar", "gearshape.fill", "trash.fill"]
    var body: some View {
        HStack(spacing: 22) {
            ForEach(Array(symbols.enumerated()), id: \.offset) { index, symbol in
                Image(systemName: symbol).font(.system(size: 31)).foregroundStyle([Color.blue, .cyan, .blue, .red, .gray, .white][index])
                    .frame(width: 44, height: 44).background(.white.opacity(0.13), in: RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24))
        .background { DockEffectView(store: store, preview: true).padding(-12) }
        .accessibilityLabel("Illustration of weather effects behind the system Dock")
    }
}
