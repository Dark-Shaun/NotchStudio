import AppKit
import SwiftUI

/// Privacy (35.5–40 s) and the end card (40–45 s). Local times.
@MainActor
enum EndScenes {
    static func privacy(_ t: Double) -> some View {
        let lines = ["No account.", "No internet.", "Nothing leaves your Mac."]
        return ZStack {
            Wallpaper().opacity(0.6)
            VStack(alignment: .leading, spacing: 22) {
                ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                    let start = 0.4 + Double(index) * 0.6
                    HStack(spacing: 18) {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.teal)
                        Text(line).foregroundStyle(.white)
                    }
                    .font(.system(size: 48, weight: .semibold))
                    .opacity(Motion.progress(t, start, start + 0.4))
                    .offset(x: Motion.mix(24, 0, Motion.progress(t, start, start + 0.5)))
                }
                Text("Free and open source.")
                    .font(.system(size: 48, weight: .semibold))
                    .foregroundStyle(Brand.teal)
                    .padding(.top, 18)
                    .opacity(Motion.progress(t, 2.5, 2.9))
            }
        }
        .frame(width: Brand.canvas.width, height: Brand.canvas.height)
        .background(Color.black)
        .opacity(Motion.window(t, 0, 4.5, fade: 0.35))
    }

    static func endCard(_ t: Double, icon: NSImage?, canvas: CGSize = Brand.canvas) -> some View {
        let appear = Motion.progress(t, 0.2, 1.0)
        return ZStack {
            Wallpaper().frame(width: canvas.width, height: canvas.height).clipped()
            VStack(spacing: 22) {
                if let icon {
                    Image(nsImage: icon).resizable().frame(width: 150, height: 150)
                        .scaleEffect(Motion.mix(0.86, 1, appear))
                        .opacity(appear)
                }
                Text("Notch Studio")
                    .font(.system(size: 66, weight: .bold)).tracking(-1.5).foregroundStyle(.white)
                    .opacity(Motion.progress(t, 0.5, 1.1))
                Text("Free for Mac  ·  macOS 14 or later  ·  Apple Silicon and Intel")
                    .font(.system(size: 22, weight: .medium)).foregroundStyle(Brand.muted)
                    .opacity(Motion.progress(t, 0.9, 1.5))
                Text("dark-shaun.github.io/NotchStudio")
                    .font(.system(size: 26, weight: .semibold)).foregroundStyle(Brand.teal)
                    .padding(.top, 8)
                    .opacity(Motion.progress(t, 1.3, 1.9))
            }
        }
        .frame(width: canvas.width, height: canvas.height)
        .background(Color.black)
    }
}
