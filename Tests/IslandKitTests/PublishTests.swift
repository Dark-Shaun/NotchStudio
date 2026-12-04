import IslandKit
import Testing

@Suite("Publish progress")
struct PublishProgressTests {
    @Test("A new publish has the four steps, all waiting")
    func initial() {
        let progress = PublishProgress()
        #expect(progress.steps.map(\.step) == [.check, .save, .send, .confirm])
        #expect(progress.steps.allSatisfy { $0.status == .waiting })
        #expect(!progress.isFinished)
    }

    @Test("Steps move through working to done, and the run finishes after the last one")
    func happyPath() {
        var progress = PublishProgress()
        for step in PublishStep.allCases {
            progress.begin(step)
            #expect(progress.status(of: step) == .working)
            progress.complete(step)
        }
        #expect(progress.steps.allSatisfy { $0.status == .done })
        #expect(progress.isFinished)
        #expect(progress.didSucceed)
    }

    @Test("A failed step stops the run with its reason; later steps stay waiting")
    func failure() {
        var progress = PublishProgress()
        progress.begin(.check)
        progress.complete(.check)
        progress.begin(.save)
        progress.fail(.save, reason: "Disk full")
        #expect(progress.status(of: .save) == .failed("Disk full"))
        #expect(progress.status(of: .send) == .waiting)
        #expect(progress.isFinished)
        #expect(!progress.didSucceed)
    }
}

@Suite("Publish checks")
struct PublishCheckTests {
    @Test("An island with a Wings or Large design can be published")
    func publishable() {
        #expect(PublishCheck.problem(with: IslandTemplates.writer) == nil)
    }

    @Test("An island with neither Wings nor Large designed is refused in plain words")
    func nothingToShow() {
        var doc = IslandTemplates.writer
        doc.layouts[.wings] = nil
        doc.layouts[.large] = nil
        #expect(PublishCheck.problem(with: doc) != nil)
    }

    @Test("File names are made safe: no folders, no hidden files, never empty")
    func safeFileName() {
        #expect(PublishCheck.fileName(for: "Writer") == "Writer.island")
        #expect(PublishCheck.fileName(for: "../../etc/passwd") == "etc-passwd.island")
        #expect(PublishCheck.fileName(for: ".hidden") == "hidden.island")
        #expect(PublishCheck.fileName(for: "  ") == "Island.island")
        #expect(PublishCheck.fileName(for: "a:b/c") == "a-b-c.island")
    }
}
