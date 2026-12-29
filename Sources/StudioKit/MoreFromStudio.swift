#if canImport(SwiftUI) && canImport(UIKit)
import SwiftUI
import UIKit

/// "More from AS Apps" as a `Form`/`List` section.
public struct MoreFromStudioSection: View {
    @State private var apps = StudioApps.others

    public init() {}

    public var body: some View {
        Section {
            ForEach(apps) { app in
                StudioAppRow(app: app, textColor: .primary, secondaryColor: .secondary)
            }
        } header: {
            Label {
                Text("More from AS Apps", bundle: .module)
            } icon: {
                Image(systemName: "square.grid.2x2")
            }
            .loadsStudioApps(into: $apps)
        } footer: {
            Text("Small, private utilities from the same studio.", bundle: .module)
        }
    }
}

/// "More from AS Apps" rows without section chrome, for custom (non-`Form`) settings screens.
public struct MoreFromStudioList: View {
    private let rowSpacing: CGFloat
    private let textColor: Color
    private let secondaryColor: Color
    @State private var apps = StudioApps.others

    public init(rowSpacing: CGFloat = 14, textColor: Color = .primary, secondaryColor: Color = .secondary) {
        self.rowSpacing = rowSpacing
        self.textColor = textColor
        self.secondaryColor = secondaryColor
    }

    public var body: some View {
        VStack(spacing: rowSpacing) {
            ForEach(apps) { app in
                StudioAppRow(app: app, textColor: textColor, secondaryColor: secondaryColor)
                    .buttonStyle(.plain)
            }
        }
        .loadsStudioApps(into: $apps)
    }
}

private extension View {
    /// Swaps in the list from the site once it arrives.
    func loadsStudioApps(into apps: Binding<[StudioApp]>) -> some View {
        task {
            guard let fresh = await StudioApps.loadOthers(), fresh != apps.wrappedValue else { return }
            withAnimation(.smooth) { apps.wrappedValue = fresh }
        }
    }
}

struct StudioAppRow: View {
    let app: StudioApp
    let textColor: Color
    let secondaryColor: Color
    @Environment(\.openURL) private var openURL
    @State private var loadedIcon: UIImage?
    @State private var showsDetail = false
    @Namespace private var zoom

    var body: some View {
        Button {
            if app.detail != nil {
                StudioKit.track?("cross_promo_opened", ["app": app.id])
                showsDetail = true
            } else {
                StudioKit.track?("cross_promo_tapped", ["app": app.id])
                openURL(app.storeURL)
            }
        } label: {
            HStack(spacing: 12) {
                icon
                    .frame(width: 34, height: 34)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(secondaryColor.opacity(0.25), lineWidth: 0.5)
                    }
                    .zoomSource(id: app.id, in: zoom)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(app.name)
                        .font(.body)
                        .foregroundStyle(textColor)
                    Text(app.blurb)
                        .font(.caption)
                        .foregroundStyle(secondaryColor)
                }
                Spacer()
                Image(systemName: app.detail == nil ? "arrow.up.forward" : "chevron.forward")
                    .font(.caption)
                    .foregroundStyle(secondaryColor.opacity(0.6))
            }
            .contentShape(Rectangle())
        }
        .accessibilityHint(app.detail == nil ? Text("Opens the App Store", bundle: .module) : Text(verbatim: ""))
        .sheet(isPresented: $showsDetail) {
            StudioAppDetailView(app: app).zoomDestination(id: app.id, in: zoom)
        }
    }

    @ViewBuilder private var icon: some View {
        if let image = UIImage(named: app.iconName, in: .module, with: nil) ?? loadedIcon {
            Image(uiImage: image).resizable().scaledToFill()
        } else {
            Image(systemName: "app.fill").resizable().scaledToFit().foregroundStyle(secondaryColor)
                .task {
                    let icon = await StudioAppsFeed.icon(for: app).flatMap(UIImage.init(data:))
                    withAnimation(.smooth) { loadedIcon = icon }
                }
        }
    }
}
#endif
