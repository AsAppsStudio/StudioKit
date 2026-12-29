#if canImport(SwiftUI) && canImport(UIKit)
import SwiftUI
import UIKit

/// One AS Apps title: icon, screenshots, what it does and the way to the App Store.
struct StudioAppDetailView: View {
    let app: StudioApp
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorScheme) private var colorScheme
    @State private var icon: UIImage?
    /// `nil` while loading, empty when none arrived.
    @State private var screenshots: [UIImage]?
    @State private var hasEntered = false
    @State private var glowTurns = false

    init(app: StudioApp) {
        self.app = app
        _icon = State(initialValue: UIImage(named: app.iconName, in: .module, with: nil))
        _screenshots = State(initialValue: (app.detail?.screenshots ?? 0) > 0 ? nil : [])
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                header
                if screenshots?.isEmpty != true { carousel }
                features
            }
            .padding(.top, 56)
            .padding(.bottom, 24)
            .background(alignment: .top) { glow }
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemBackground))
        .safeAreaInset(edge: .bottom) { storeButton }
        .overlay(alignment: .topTrailing) { closeButton }
        .task { await load() }
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(duration: 0.7, bounce: 0.25)) { hasEntered = true }
            guard !reduceMotion else { return }
            withAnimation(.linear(duration: 24).repeatForever(autoreverses: false)) { glowTurns = true }
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            iconImage
                .frame(width: 112, height: 112)
                .clipShape(RoundedRectangle(cornerRadius: 25, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 25, style: .continuous)
                        .strokeBorder(.white.opacity(0.25), lineWidth: 0.5)
                }
                .shadow(color: .black.opacity(0.25), radius: 18, y: 10)
                .scaleEffect(hasEntered ? 1 : 0.85)
                .padding(.bottom, 12)
                .accessibilityHidden(true)
            Text(app.name)
                .font(.title.bold())
                .accessibilityAddTraits(.isHeader)
            Text(app.blurb)
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
        .modifier(Entrance(step: 0, hasEntered: hasEntered))
    }

    /// The icon itself, blurred and turning slowly, so every app brings its own colors.
    private var glow: some View {
        iconImage
            .frame(width: 440, height: 440)
            .clipShape(Circle())
            .rotationEffect(.degrees(glowTurns ? 360 : 0))
            .blur(radius: 70)
            .saturation(2.2)
            .brightness(colorScheme == .dark ? 0 : 0.3)
            .opacity(hasEntered ? 0.45 : 0)
            .offset(y: -190)
            .frame(maxWidth: .infinity)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var carousel: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 14) {
                if let screenshots {
                    ForEach(Array(screenshots.enumerated()), id: \.offset) { _, image in
                        shot { Image(uiImage: image).resizable().scaledToFill() }
                    }
                } else {
                    ForEach(0..<3, id: \.self) { _ in shot { Color(.secondarySystemFill) } }
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .contentMargins(.horizontal, 24, for: .scrollContent)
        .accessibilityHidden(true)
        .modifier(Entrance(step: 1, hasEntered: hasEntered))
    }

    private func shot(@ViewBuilder _ content: () -> some View) -> some View {
        content()
            .frame(width: 190, height: 412)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color(.separator), lineWidth: 0.5)
            }
            .shadow(color: .black.opacity(0.14), radius: 12, y: 6)
            .scrollTransition(axis: .horizontal) { [reduceMotion] view, phase in
                view
                    .scaleEffect(reduceMotion || phase.isIdentity ? 1 : 0.9)
                    .rotation3DEffect(
                        .degrees(reduceMotion ? 0 : phase.value * -14), axis: (0, 1, 0), perspective: 0.6
                    )
                    .opacity(phase.isIdentity ? 1 : 0.7)
            }
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: 22) {
            ForEach(Array((app.detail?.features ?? []).enumerated()), id: \.offset) { index, feature in
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: 16))
                layout {
                    Image(systemName: feature.symbol)
                        .font(.title2)
                        .foregroundStyle(.tint)
                        .frame(width: 36)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(feature.title).font(.headline)
                        Text(feature.text).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
                .modifier(Entrance(step: index + 2, hasEntered: hasEntered))
            }
        }
        .frame(maxWidth: 520, alignment: .leading)
        .padding(.horizontal, 24)
    }

    private var storeButton: some View {
        Button {
            StudioKit.track?("cross_promo_tapped", ["app": app.id])
            openURL(app.storeURL)
        } label: {
            Text("View on the App Store", bundle: .module)
                .font(.headline)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color(.systemBackground))
                .padding(.horizontal, 20)
                .frame(maxWidth: 520, minHeight: 52)
                .background(Color(.label), in: .capsule)
        }
        .buttonStyle(PressedButtonStyle())
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .background {
            LinearGradient(
                colors: [Color(.systemBackground).opacity(0), Color(.systemBackground)],
                startPoint: .top, endPoint: .init(x: 0.5, y: 0.4)
            )
            .ignoresSafeArea()
        }
    }

    private var closeButton: some View {
        Button { dismiss() } label: {
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 36, height: 36)
                .background(.regularMaterial, in: .circle)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressedButtonStyle())
        .accessibilityLabel(Text("Close", bundle: .module))
        .padding(12)
    }

    @ViewBuilder private var iconImage: some View {
        if let icon {
            Image(uiImage: icon).resizable().scaledToFill()
        } else {
            Color(.secondarySystemFill)
        }
    }

    private func load() async {
        async let shots = StudioAppsFeed.screenshots(for: app)
        // The built-in icon is made for a small row, so the page takes the large one.
        if let large = await StudioAppsFeed.icon(for: app).flatMap(UIImage.init(data:)) {
            withAnimation(.smooth) { icon = large }
        }
        var images: [UIImage] = []
        for data in await shots {
            if let image = await UIImage(data: data)?.byPreparingForDisplay() { images.append(image) }
        }
        withAnimation(.smooth) { screenshots = images }
    }
}

private struct PressedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}

/// Rises into place, each `step` a little after the one before. Only fades with Reduce Motion.
private struct Entrance: ViewModifier {
    let step: Int
    let hasEntered: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(hasEntered ? 1 : 0)
            .offset(y: hasEntered || reduceMotion ? 0 : 24)
            .animation(.spring(duration: 0.6, bounce: 0.2).delay(Double(step) * 0.07), value: hasEntered)
    }
}

extension View {
    /// The page grows out of the row's icon on iOS 18 and later.
    @ViewBuilder func zoomSource(id: String, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18, *) { matchedTransitionSource(id: id, in: namespace) } else { self }
    }

    @ViewBuilder func zoomDestination(id: String, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18, *) { navigationTransition(.zoom(sourceID: id, in: namespace)) } else { self }
    }
}
#endif
