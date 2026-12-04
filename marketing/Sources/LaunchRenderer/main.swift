import AppKit
import Foundation

// Usage (from the repository root, see scripts/make-launch-assets.sh):
//   LaunchRenderer stills <folder>     website pictures
//   LaunchRenderer video <file.mp4>    the launch video
//   LaunchRenderer gallery <folder>    Product Hunt / social gallery pictures (1270 × 760)
//   LaunchRenderer gif <file.gif>      a looping GIF of the island
//   LaunchRenderer vertical <file.mp4> the 9:16 cut for social video
//   LaunchRenderer vframes <folder>    a few vertical frames as PNGs
//   LaunchRenderer frames <folder>     a few video frames as PNGs, to check by eye
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)

let arguments = Array(CommandLine.arguments.dropFirst())
guard arguments.count == 2 else {
    FileHandle.standardError.write(Data("Usage: LaunchRenderer stills|video <path>\n".utf8))
    exit(2)
}
let target = URL(fileURLWithPath: arguments[1])
switch arguments[0] {
case "stills":
    try Stills.render(into: target)
case "video":
    try await LaunchVideo.render(to: target)
case "gallery":
    try GalleryCards.render(into: target)
case "gif":
    try LoopingGif.render(to: target)
case "vertical":
    try await VerticalVideo.render(to: target)
case "vframes":
    try VerticalVideo.previewFrames(into: target)
case "frames":
    try LaunchVideo.previewFrames(into: target)
default:
    FileHandle.standardError.write(Data("Unknown command \(arguments[0])\n".utf8))
    exit(2)
}
print("Wrote \(target.path)")
