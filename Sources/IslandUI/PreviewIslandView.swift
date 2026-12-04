public import IslandKit
public import SwiftUI

/// What the real notch shows during "Preview on my Mac": the island at `size`, or a black
/// notch-shaped hover target when nothing is showing. Reports hover so the app can expand it.
public struct PreviewIslandView: View {
    let document: IslandDocument
    let size: IslandSize?
    let onHover: (Bool) -> Void

    public init(document: IslandDocument, size: IslandSize?, onHover: @escaping (Bool) -> Void) {
        self.document = document
        self.size = size
        self.onHover = onHover
    }

    public var body: some View {
        Group {
            if let size {
                IslandView(layout: document.layout(for: size), size: size)
            } else {
                IslandShape(bottomRadius: 10).fill(Color.black)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .contentShape(Rectangle())
        .onHover(perform: onHover)
        .accessibilityLabel("Island preview")
    }
}
