import IslandKit
import Testing

@Suite("Now playing: reading what music apps announce")
struct NowPlayingParserTests {
    @Test("Spotify's announcement gives the song, artist and playing state")
    func spotify() throws {
        let info: [AnyHashable: Any] = [
            "Name": "Weightless", "Artist": "Marconi Union", "Album": "Weightless", "Player State": "Playing",
        ]
        let track = try #require(NowPlayingParser.track(from: info, source: .spotify))
        #expect(
            track == NowPlayingTrack(title: "Weightless", artist: "Marconi Union", isPlaying: true, source: .spotify)
        )
    }

    @Test("Apple Music's announcement, paused")
    func music() throws {
        let info: [AnyHashable: Any] = ["Name": "Clair de Lune", "Artist": "Debussy", "Player State": "Paused"]
        let track = try #require(NowPlayingParser.track(from: info, source: .music))
        #expect(!track.isPlaying)
        #expect(track.source == .music)
    }

    @Test("Stopped, or no song name, means nothing to show")
    func stoppedOrEmpty() {
        #expect(NowPlayingParser.track(from: ["Name": "X", "Player State": "Stopped"], source: .music) == nil)
        #expect(NowPlayingParser.track(from: ["Player State": "Playing"], source: .spotify) == nil)
        #expect(NowPlayingParser.track(from: ["Name": "   ", "Player State": "Playing"], source: .spotify) == nil)
    }

    @Test("A missing artist is fine; very long text is shortened safely")
    func missingArtistAndLongText() throws {
        let long = String(repeating: "a", count: 500)
        let track = try #require(
            NowPlayingParser.track(from: ["Name": long, "Player State": "Playing"], source: .spotify)
        )
        #expect(track.artist == "")
        #expect(track.title.count == NowPlayingParser.maxTextLength)
    }
}

@Suite("Now playing: which source the notch shows")
struct NowPlayingBoardTests {
    private let spotify = NowPlayingTrack(title: "A", artist: "x", isPlaying: true, source: .spotify)
    private let music = NowPlayingTrack(title: "B", artist: "y", isPlaying: true, source: .music)

    @Test("Nothing announced yet shows nothing")
    func empty() {
        #expect(NowPlayingBoard().current == nil)
    }

    @Test("A playing source wins over a paused one")
    func playingWins() {
        var board = NowPlayingBoard()
        board.update(.music, with: music)
        var pausedSpotify = spotify
        pausedSpotify.isPlaying = false
        board.update(.spotify, with: pausedSpotify)
        #expect(board.current?.source == .music)
    }

    @Test("When several are playing, the most recent change wins")
    func latestPlayingWins() {
        var board = NowPlayingBoard()
        board.update(.music, with: music)
        board.update(.spotify, with: spotify)
        #expect(board.current?.source == .spotify)
        board.update(.music, with: music)
        #expect(board.current?.source == .music)
    }

    @Test("When everything is paused, the last one stays, shown paused")
    func allPaused() {
        var board = NowPlayingBoard()
        var paused = music
        paused.isPlaying = false
        board.update(.music, with: paused)
        #expect(board.current == paused)
    }

    @Test("A source that stops or quits is dropped")
    func stopDrops() {
        var board = NowPlayingBoard()
        board.update(.spotify, with: spotify)
        board.update(.spotify, with: nil)
        #expect(board.current == nil)
    }
}

@Suite("Live data per tile")
struct LiveDataRelevanceTests {
    private let live = WidgetLiveData(
        timerRemaining: "12:00",
        timerProgress: 0.5,
        music: .track(NowPlayingTrack(title: "A", artist: "B", isPlaying: true, source: .spotify))
    )

    @Test("The timer tile gets the timer, not the music (so music changes don't redraw it)")
    func timerTile() {
        let data = live.relevant(to: .focusTimer)
        #expect(data.timerRemaining == "12:00")
        #expect(data.music == .sample)
    }

    @Test("The music tile gets the music, not the timer (so it doesn't redraw every second)")
    func musicTile() {
        let data = live.relevant(to: .nowPlaying)
        #expect(data.music == live.music)
        #expect(data.timerRemaining == WidgetLiveData.sample.timerRemaining)
    }

    @Test("The meeting and word tiles get only their own data")
    func meetingAndWordTiles() {
        var data = live
        data.meeting = .noneToday
        data.words = .progress(written: 300, goal: 1_000)
        #expect(data.relevant(to: .nextMeeting).meeting == .noneToday)
        #expect(data.relevant(to: .nextMeeting).music == .sample)
        #expect(data.relevant(to: .wordGoal).words == .progress(written: 300, goal: 1_000))
        #expect(data.relevant(to: .wordGoal).timerRemaining == WidgetLiveData.sample.timerRemaining)
    }
}
