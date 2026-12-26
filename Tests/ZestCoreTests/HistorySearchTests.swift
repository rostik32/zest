import Testing
@testable import ZestCore

@Suite struct HistorySearchTests {
    let controller = CompletionController(engine: Fixtures.engine())

    init() {
        controller.settings.historySearch = true
        for command in ["ls", "git checkout main", "docker run -it alpine", "for f in *; do\n  echo $f\ndone", "git commit -m \"a {cursor} b\""] {
            controller.handle(.exec(session: "s", command: command))
        }
    }

    func line(_ buffer: String, session: String = "s") -> ShellProtocol.Line {
        .init(session: session, cwd: "/work", cursor: buffer.unicodeScalars.count, buffer: buffer)
    }

    func press(_ key: ShellProtocol.Key, _ buffer: String) -> ShellProtocol.Reply? {
        controller.handle(.key(sequence: "1", key: key, line(buffer)))
    }

    var names: [String] { controller.current.items.map(\.name) }

    @Test func listsNewestFirstOnAnEmptyLine() {
        #expect(press(.search, "") == .consumed)
        #expect(controller.current.visible)
        #expect(names == ["git commit -m \"a {cursor} b\"", "for f in *; do ⏎   echo $f ⏎ done", "docker run -it alpine", "git checkout main", "ls"])
    }

    @Test func typingNarrowsTheList() {
        _ = press(.search, "")
        controller.handle(.line(line("main git")))  // words in any order
        #expect(names == ["git checkout main"])
        #expect(controller.current.items.first?.matchedIndices == [0, 1, 2, 13, 14, 15, 16])
        controller.handle(.line(line("dkr")))  // letters in order
        #expect(names == ["docker run -it alpine"])
        controller.handle(.line(line("zzz")))
        #expect(!controller.current.visible)
        controller.handle(.line(line("")))
        #expect(names.count == 5)
    }

    @Test func enterPutsTheCommandOnTheLineInEveryMode() {
        for enter in CompletionController.EnterBehavior.allCases {
            controller.settings.enter = enter
            _ = press(.search, "check")
            #expect(press(.enter, "check") == .recall(cursor: 17, buffer: "git checkout main"))
            controller.handle(.end(session: "s"))
        }
    }

    @Test func multilineAndLiteralText() {
        _ = press(.search, "echo")
        #expect(press(.enter, "echo") == .recall(cursor: 29, buffer: "for f in *; do\n  echo $f\ndone"))
        controller.handle(.end(session: "s"))
        _ = press(.search, "commit")
        #expect(press(.tab, "commit") == .recall(cursor: 28, buffer: "git commit -m \"a {cursor} b\""))
    }

    @Test func anotherCtrlRGoesToAnOlderCommand() {
        _ = press(.search, "git")
        #expect(press(.search, "git") == .consumed)
        #expect(controller.current.selected == 1)
        #expect(press(.enter, "git") == .recall(cursor: 17, buffer: "git checkout main"))
    }

    @Test func escapeEndsTheSearch() {
        _ = press(.search, "git c")
        #expect(press(.escape, "git c") == .consumed)
        #expect(!controller.current.visible)
        controller.handle(.line(line("git ch")))
        #expect(controller.current.selectedItem?.name == "checkout")
    }

    @Test func anotherShellEndsTheSearch() {
        _ = press(.search, "")
        controller.handle(.line(line("git ch", session: "other")))
        #expect(controller.current.selectedItem?.name == "checkout")
    }

    @Test func leavesTheKeyAloneWhenOffOrWithoutAMatch() {
        #expect(press(.search, "zzz") == .pass)
        controller.settings.historySearch = false
        #expect(press(.search, "") == .pass)
        #expect(!controller.current.visible)
    }
}
