import SwiftUI
import AppKit

/// The official store banner for Forza Horizon 4, bundled with the app.
/// Artwork is (c) Microsoft / Playground Games; see the README for attribution.
struct HeroBanner: View {
    var height: CGFloat = 300

    private var image: NSImage? {
        guard let url = Bundle.main.url(forResource: "hero", withExtension: "jpg") else { return nil }
        return NSImage(contentsOf: url)
    }

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(nsImage: image)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFill()
                } else {
                    Theme.surface
                }
            }
            .frame(height: height)
            .clipped()
    }
}
