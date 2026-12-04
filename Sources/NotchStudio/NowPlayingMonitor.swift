import AppKit
import Foundation
import IslandKit
import IslandUI
import Observation
import os

private let logger = Logger(subsystem: "com.notchstudio.NotchStudio", category: "nowplaying")

/// Follows what Spotify and the Music app are playing, and sends them play/pause/next/previous.
/// No polling: both apps announce every change (song, play, pause) to the whole Mac, and
/// quitting is noticed through NSWorkspace. Controls use Apple Events, which macOS asks the
/// user to allow once per music app.
@MainActor
@Observable
final class NowPlayingMonitor {
    private(set) var board = NowPlayingBoard()
    // App-lifetime observers: never removed because the monitor lives as long as the app.
    @ObservationIgnored private var tokens: [any NSObjectProtocol] = []

    private struct Player {
        let source: NowPlayingSource
        let bundleID: String
        let notification: String
    }

    private static let players = [
        Player(
            source: .spotify,
            bundleID: "com.spotify.client",
            notification: "com.spotify.client.PlaybackStateChanged"
        ),
        Player(source: .music, bundleID: "com.apple.Music", notification: "com.apple.Music.playerInfo"),
    ]

    init() {
        let center = DistributedNotificationCenter.default()
        for player in Self.players {
            tokens.append(
                center.addObserver(forName: Notification.Name(player.notification), object: nil, queue: .main) {
                    [weak self] note in
                    let track = NowPlayingParser.track(from: note.userInfo ?? [:], source: player.source)
                    MainActor.assumeIsolated { self?.board.update(player.source, with: track) }
                }
            )
        }
        tokens.append(
            NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.didTerminateApplicationNotification,
                object: nil,
                queue: .main
            ) { [weak self] note in
                let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
                let bundleID = app?.bundleIdentifier
                MainActor.assumeIsolated { self?.playerQuit(bundleID) }
            }
        )
    }

    /// What the Now playing tile shows in the notch.
    var display: MusicDisplay {
        board.current.map(MusicDisplay.track) ?? .nothing
    }

    var actions: WidgetActions {
        var actions = WidgetActions()
        actions.playPause = { [weak self] in self?.send("playpause") }
        actions.next = { [weak self] in self?.send("next track") }
        actions.previous = { [weak self] in self?.send("previous track") }
        return actions
    }

    private func playerQuit(_ bundleID: String?) {
        guard let player = Self.players.first(where: { $0.bundleID == bundleID }) else { return }
        board.update(player.source, with: nil)
    }

    /// Sends a fixed command to the app that's showing. The command text is a constant from this
    /// file, never user or app data, so nothing can be injected into the script.
    private func send(_ command: String) {
        guard
            let source = board.current?.source,
            let player = Self.players.first(where: { $0.source == source })
        else { return }
        var error: NSDictionary?
        NSAppleScript(source: "tell application id \"\(player.bundleID)\" to \(command)")?.executeAndReturnError(&error)
        if let error {
            logger.error("Music control failed: \(error, privacy: .public)")
        } else {
            // No song or user data: just which command went to which app.
            logger.info("Sent \(command, privacy: .public) to \(player.bundleID, privacy: .public)")
        }
    }
}
