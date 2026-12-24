import SwiftUI
import AppKit

struct MaterialSurface: NSViewRepresentable {
    let material: ShelfMaterial
    func makeNSView(context: Context) -> NSVisualEffectView { let view = NSVisualEffectView(); view.blendingMode = .behindWindow; view.state = .active; return view }
    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = material == .glass ? .hudWindow : .popover
        view.state = material == .solid ? .inactive : .active
    }
}
struct ShelfView: View {
    var store: Store
    var preview = true
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: store.theme.symbol).font(.system(size: 26)).foregroundStyle(store.colors.first ?? .cyan).accessibilityHidden(true)
            if store.preferences.showTemperature {
                VStack(alignment: .leading, spacing: 3) {
                    Text(store.theme.title).font(.system(size: 12, weight: .semibold))
                    Text(store.weatherLabel).font(.system(size: 10)).foregroundStyle(.secondary).lineLimit(1)
                }.frame(width: 130, alignment: .leading)
                Divider().frame(height: 28)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(store.apps.prefix(10), id: \.processIdentifier) { app in
                        Button { if !preview { store.launch(app) } } label: {
                            Image(nsImage: app.icon ?? NSImage()).resizable().scaledToFit().frame(width: store.preferences.iconSize, height: store.preferences.iconSize)
                        }.buttonStyle(.plain).help(app.localizedName ?? "Application").accessibilityLabel("Open \(app.localizedName ?? "application")")
                    }
                    if store.apps.isEmpty { Text("Your running apps appear here").font(.caption).foregroundStyle(.secondary) }
                }
            }.scrollDisabled(preview)
        }
        .padding(.horizontal, 18).padding(.vertical, 15)
        .background {
            if reduceTransparency || store.preferences.material == .solid { Color(nsColor: .windowBackgroundColor) } else { MaterialSurface(material: store.preferences.material) }
        }
        .overlay {
            LinearGradient(colors: store.colors.map { $0.opacity(store.preferences.tint * 0.65) }, startPoint: .topLeading, endPoint: .bottomTrailing).allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: store.preferences.radius))
        .overlay(RoundedRectangle(cornerRadius: store.preferences.radius).strokeBorder(.white.opacity(0.25), lineWidth: 1).allowsHitTesting(false))
        .accessibilityElement(children: .contain)
    }
}
