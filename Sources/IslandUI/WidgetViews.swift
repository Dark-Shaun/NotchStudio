public import IslandKit
public import SwiftUI

/// Draws one widget with sample data at the density its tile size calls for.
public struct WidgetView: View {
    let widget: WidgetKind
    let accent: Color
    let density: WidgetDensity
    let data: WidgetLiveData
    let actions: WidgetActions?

    public init(
        widget: WidgetKind,
        accent: HexColor,
        size: GridSize,
        data: WidgetLiveData = .sample,
        actions: WidgetActions? = nil
    ) {
        self.widget = widget
        self.accent = Color(accent)
        self.density = WidgetDensity(for: size)
        self.data = data
        self.actions = actions
    }

    public var body: some View {
        Group {
            switch widget {
            case .focusTimer:
                // A paused timer dims: grey ring, softer text.
                FocusTimerWidget(accent: data.isPaused ? IslandInk.secondary : accent, density: density, data: data)
                    .opacity(data.isPaused ? 0.7 : 1)
            case .wordGoal: WordGoalWidget(accent: accent, density: density, words: data.words)
            case .nowPlaying: NowPlayingWidget(accent: accent, density: density, music: data.music, actions: actions)
            case .nextMeeting: NextMeetingWidget(accent: accent, density: density, meeting: data.meeting)
            }
        }
        .foregroundStyle(IslandInk.primary)
        .lineLimit(1)
    }
}

/// Tiny density shared layout: icon, then a short value.
struct TinyRow: View {
    let symbol: String
    let accent: Color
    let text: String

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: symbol).font(.system(size: 10, weight: .semibold)).foregroundStyle(accent)
            Text(text).font(.system(size: 12, weight: .medium)).monospacedDigit()
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct FocusTimerWidget: View {
    let accent: Color
    let density: WidgetDensity
    let data: WidgetLiveData

    private var smallRing: some View {
        ProgressRing(progress: data.timerProgress, accent: accent, lineWidth: 4)
            .frame(maxWidth: 44, maxHeight: 44)
    }

    private var smallTime: some View {
        Text(data.timerRemaining).font(.system(size: 17, weight: .semibold)).monospacedDigit()
    }

    /// The big ring with the time inside; the time shrinks to fit small rings.
    private var ring: some View {
        ZStack {
            ProgressRing(progress: data.timerProgress, accent: accent, lineWidth: 6)
            Text(data.timerRemaining)
                .font(.system(size: 22, weight: .semibold))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .padding(10)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    var body: some View {
        switch density {
        case .tiny:
            HStack(spacing: 5) {
                ProgressRing(progress: data.timerProgress, accent: accent, lineWidth: 2.5).frame(width: 14)
                Text(data.timerRemaining).font(.system(size: 12, weight: .semibold)).monospacedDigit()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .small:
            // Side by side in wide tiles, stacked in narrow ones, so the time is never cut off.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    smallRing
                    smallTime.fixedSize()
                }
                VStack(spacing: 4) {
                    smallRing
                    smallTime.minimumScaleFactor(0.6)
                }
            }
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .regular:
            ViewThatFits(in: .vertical) {
                VStack(spacing: 6) {
                    ring.frame(minWidth: 96, maxWidth: 120, minHeight: 96, maxHeight: 120)
                    Text(WidgetSample.timerLabel).font(.system(size: 12)).foregroundStyle(IslandInk.secondary)
                }
                ring
            }
            .padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct NowPlayingWidget: View {
    let accent: Color
    let density: WidgetDensity
    let music: MusicDisplay
    /// Real buttons in the notch; `nil` in the editor, where the controls are just a picture.
    let actions: WidgetActions?

    private var title: String {
        switch music {
        case .sample: WidgetSample.trackTitle
        case .nothing: "Nothing playing"
        case .track(let track): track.title
        }
    }

    private var artist: String {
        switch music {
        case .sample: WidgetSample.trackArtist
        case .nothing: "Play something in Spotify or Music"
        case .track(let track): track.artist
        }
    }

    private var isPlaying: Bool {
        switch music {
        case .sample: true
        case .nothing: false
        case .track(let track): track.isPlaying
        }
    }

    private var hasTrack: Bool { music != .nothing }

    var body: some View {
        switch density {
        case .tiny:
            // "Nothing playing" doesn't fit beside the notch, so tiny tiles say "No music".
            TinyRow(symbol: WidgetKind.nowPlaying.symbolName, accent: accent, text: hasTrack ? title : "No music")
        case .small, .regular:
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: WidgetKind.nowPlaying.symbolName).font(.system(size: 13)).foregroundStyle(accent)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(title).font(.system(size: 13, weight: .medium))
                        if density == .regular, !artist.isEmpty {
                            Text(artist).font(.system(size: 11)).foregroundStyle(IslandInk.secondary)
                        }
                    }
                    Spacer(minLength: 0)
                    if density == .small, hasTrack { controls(spacing: 12) }
                }
                if density == .regular, hasTrack { controls(spacing: 22).frame(maxWidth: .infinity) }
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .accessibilityElement(children: .contain)
        }
    }

    @ViewBuilder
    private func controls(spacing: CGFloat) -> some View {
        HStack(spacing: spacing) {
            control("backward.fill", label: "Previous track") { actions?.previous() }
            control(isPlaying ? "pause.fill" : "play.fill", label: isPlaying ? "Pause" : "Play") {
                actions?.playPause()
            }
            control("forward.fill", label: "Next track") { actions?.next() }
        }
        .font(.system(size: 11))
    }

    @ViewBuilder
    private func control(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        if actions != nil {
            Button(action: action) {
                Image(systemName: symbol).frame(width: 22, height: 22).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
        } else {
            Image(systemName: symbol).accessibilityHidden(true)
        }
    }
}
