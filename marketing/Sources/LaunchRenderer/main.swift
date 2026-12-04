import AppKit
import Foundation

// Usage (from the repository root, see scripts/make-launch-assets.sh):
//   LaunchRenderer stills <folder>     website pictures
//   LaunchRenderer video <file.mp4>    the launch video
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
case "frames":
    try LaunchVideo.previewFrames(into: target)
default:
    FileHandle.standardError.write(Data("Unknown command \(arguments[0])\n".utf8))
    exit(2)
}
print("Wrote \(target.path)")
