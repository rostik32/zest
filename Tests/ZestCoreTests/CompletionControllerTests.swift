import Testing
@testable import ZestCore

@Suite struct CompletionControllerTests {
    let controller = CompletionController(engine: Fixtures.engine())

    func line(_ buffer: String, cursor: Int? = nil) -> ShellProtocol.Line {
        .init(session: "s", cwd: "/work", cursor: cursor ?? buffer.unicodeScalars.count, buffer: buffer)
    }

    func type(_ buffer: String) {
        controller.handle(.line(line(buffer)))
    }

    func press(_ key: ShellProtocol.Key, _ buffer: String) -> ShellProtocol.Reply? {
        controller.handle(.key(sequence: "1", key: key, line(buffer)))
    }

    @Test func showsPopupWhileTyping() {
        type("git ch")
        #expect(controller.current.visible)
        #expect(controller.current.selectedItem?.name == "checkout")
    }

    @Test func hiddenForEmptyLine() {
        type("")
        #expect(!controller.current.visible)
        #expect(press(.tab, "") == .pass)
    }

    @Test(arguments: ["'", "\"", ""])
    func directoryCompletionOnEnter(quote: String) {
        let fs = FakeFileSystem(tree: [
            "/": [FileEntry(name: "Applications", isDirectory: true)],
            "/Applications": [FileEntry(name: "Utilities", isDirectory: true)],
        ])
        let engine = Engine(store: SpecStore(directories: [Fixtures.specs]), fileSystem: fs)
        let controller = CompletionController(engine: engine)
        let input = line("cd \(quote)/Applications\(quote)")
        controller.handle(.line(input))
        let reply = controller.handle(.key(sequence: "1", key: .enter, input))
        let prefix = "cd \(quote)/Applications/"
        let cursor = prefix.unicodeScalars.count
        #expect(reply == .set(cursor: cursor, buffer: prefix + quote))

        // The cursor stays inside the quotes so a second completion can descend.
        let next = line(prefix + quote, cursor: cursor)
        controller.handle(.line(next))
        #expect(controller.current.selectedItem?.name == "Utilities/")
        #expect(controller.handle(.key(sequence: "2", key: .tab, next)) ==
            .set(cursor: cursor + 10, buffer: prefix + "Utilities/" + quote))
    }

    @Test func enterRunsAFullyTypedQuotedFile() {
        // Nothing is left to add, so Enter runs the command as it does without quotes.
        for text in ["cat < notes.md", "cat < \"notes.md\"", "cat < 'notes.md'"] {
            type(text)
            #expect(controller.current.items.first?.name == "notes.md")
            #expect(press(.enter, text) == .pass)
        }
    }

    @Test func tabInsertsSelection() {
        type("git ch")
        #expect(press(.tab, "git ch") == .set(cursor: 13, buffer: "git checkout "))
    }

    @Test func clickedItemIsInsertedByTheNextTab() throws {
        type("git c")
        let items = controller.current.items
        let index = try #require(items.firstIndex { $0.name == "clone" })
        #expect(index != 0)
        #expect(controller.select(index: index))
        #expect(controller.current.selected == index)
        #expect(press(.tab, "git c") == .set(cursor: 10, buffer: "git clone "))
        #expect(!controller.select(index: 99))
    }

    @Test func tabCyclesAndEnterInserts() throws {
        // Even when Enter always runs the command: nothing else would insert.
        for enter in CompletionController.EnterBehavior.allCases {
            controller.settings.enter = enter
            controller.settings.tab = .cycle
            type("")
            type("git ")
            let count = controller.current.items.count
            #expect(count > 2)
            #expect(press(.tab, "git ") == .consumed)
            #expect(controller.current.selected == 1)
            #expect(press(.shiftTab, "git ") == .consumed)
            #expect(press(.shiftTab, "git ") == .consumed)
            #expect(controller.current.selected == count - 1)  // before the first comes the last
            #expect(press(.tab, "git ") == .consumed)
            #expect(controller.current.selected == 0)
            #expect(press(.enter, "git ") == .set(cursor: 13, buffer: "git checkout "))
        }
    }

    @Test func tabCyclingKeepsEnterUntilYouPick() {
        controller.settings.tab = .cycle
        type("git ")
        #expect(press(.enter, "git ") == .pass)
        controller.settings.enter = .run
        type("git chec")
        #expect(press(.enter, "git chec") == .pass)
    }

    @Test func aClickInsertsWhenTabCycles() throws {
        controller.settings.tab = .cycle
        type("git c")
        let index = try #require(controller.current.items.firstIndex { $0.name == "clone" })
        #expect(controller.select(index: index))
        #expect(press(.tab, "git c") == .set(cursor: 10, buffer: "git clone "))
    }

    @Test func shiftTabIsLeftAloneWhenTabInserts() {
        type("git c")
        #expect(press(.shiftTab, "git c") == .pass)
        #expect(controller.current.visible)
    }

    @Test func arrowsMoveSelection() {
        type("git c")
        #expect(press(.down, "git c") == .consumed)
        let second = controller.current.selectedItem?.name
        #expect(press(.up, "git c") == .consumed)
        #expect(controller.current.selected == 0)
        #expect(second != controller.current.items.first?.name)
    }

    @Test func escapeHidesUntilTheLineChanges() {
        type("git c")
        #expect(press(.escape, "git c") == .consumed)
        #expect(!controller.current.visible)
        #expect(press(.tab, "git c") == .pass)
        type("git co")
        #expect(controller.current.visible)
    }

    @Test func positionTravelsWithTheLine() {
        controller.handle(.hello(session: "s", pid: 1, app: "ghostty", historyFile: "/dev/null"))
        let start = ShellProtocol.GridPosition(row: 5, column: 17, rows: 35, columns: 99)
        controller.handle(.position(session: "s", start))
        type("git ch")
        #expect(controller.current.start == start)
    }

    @Test func disconnectHidesThatSessionsPopup() {
        controller.handle(.hello(session: "s", pid: 1, app: "x", historyFile: "/dev/null"))
        type("git ch")
        #expect(controller.current.visible)
        controller.handle(.disconnected(session: "other"))
        #expect(controller.current.visible)
        controller.handle(.disconnected(session: "s"))
        #expect(!controller.current.visible)
        #expect(controller.current.line == nil)
    }

    @Test func hiddenPopupLetsKeysThroughUntilTheLineChanges() {
        type("git ch")
        controller.hide()
        #expect(!controller.current.visible)
        #expect(press(.tab, "git ch") == .pass)
        // Results computed again for the same line (e.g. a generator finished) keep it closed.
        type("git ch")
        #expect(!controller.current.visible)
        type("git che")
        #expect(controller.current.visible)
    }

    @Test func enterAfterSpaceRunsTheCommand() {
        type("git ")
        #expect(controller.current.visible)
        #expect(press(.enter, "git ") == .pass)
    }

    @Test(arguments: ["cd Desktop/", "cd \"Desktop/\"", "cd 'Desktop/'"])
    func enterAfterAFolderRunsTheCommand(text: String) {
        let fs = FakeFileSystem(tree: [
            "/work": [FileEntry(name: "Desktop", isDirectory: true)],
            "/work/Desktop": [FileEntry(name: "data", isDirectory: true), FileEntry(name: "other", isDirectory: true)],
        ])
        let controller = CompletionController(engine: Engine(store: SpecStore(directories: [Fixtures.specs]), fileSystem: fs))
        // Inside quotes the cursor is before the closing one, where completing a folder leaves it.
        let quoted = text.hasSuffix("/") ? 0 : 1
        let input = line(text, cursor: text.unicodeScalars.count - quoted)
        controller.handle(.line(input))
        #expect(controller.current.selectedItem?.name == "data/")
        #expect(controller.handle(.key(sequence: "1", key: .enter, input)) == .pass)

        // A folder picked with the arrows is still inserted.
        controller.handle(.line(line("")))
        controller.handle(.line(input))
        #expect(controller.handle(.key(sequence: "2", key: .down, input)) == .consumed)
        guard case .set(_, let buffer) = controller.handle(.key(sequence: "3", key: .enter, input)) else {
            Issue.record("Enter did not insert the picked folder")
            return
        }
        #expect(buffer.contains("Desktop/other/"))
    }

    @Test func enterWhileTypingInserts() {
        type("git chec")
        #expect(press(.enter, "git chec") == .set(cursor: 13, buffer: "git checkout "))
    }

    @Test func enterAfterArrowsInserts() {
        type("git ")
        _ = press(.down, "git ")
        #expect(press(.enter, "git ") == .set(cursor: 11, buffer: "git commit "))
    }

    @Test func enterRunsWhenTypedWordIsComplete() {
        type("git -C Desktop/ ")
        type("git commit --amend")
        #expect(press(.enter, "git commit --amend") == .pass)
    }

    @Test func enterBehaviorSettings() {
        controller.settings.enter = .run
        type("git chec")
        #expect(press(.enter, "git chec") == .pass)
        controller.settings.enter = .insert
        type("git ")
        #expect(press(.enter, "git ") == .set(cursor: 13, buffer: "git checkout "))
    }

    @Test func endOfLineHides() {
        type("git c")
        controller.handle(.end(session: "s"))
        #expect(!controller.current.visible)
    }

    @Test func hidesMissingCommandsPerSession() {
        // Until the shell says what it can run, nothing is hidden.
        type("gi")
        #expect(controller.current.selectedItem?.name == "git")
        controller.handle(.commands(session: "s", ShellCommands(path: "/nowhere")))
        type("g")
        type("gi")
        #expect(!controller.current.visible)
        let other = ShellProtocol.Line(session: "other", cwd: "/work", cursor: 2, buffer: "gi")
        controller.handle(.line(other))
        #expect(controller.current.selectedItem?.name == "git")
    }

    @Test func aliasesPerSession() {
        controller.handle(.aliases(session: "s", ["g": "git"]))
        type("g ch")
        #expect(controller.current.selectedItem?.name == "checkout")
    }

    @Test func executedCommandsBecomeHistory() {
        controller.handle(.exec(session: "s", command: "git clone https://example.com/repo"))
        type("git cl")
        #expect(controller.current.items.last?.name == "git clone https://example.com/repo")
    }

    @Test func disabled() {
        controller.settings.enabled = false
        type("git ch")
        #expect(!controller.current.visible)
    }

    @Test func metafiedHistory() throws {
        // How zsh writes "cd Прив": every byte of a non-ASCII character becomes 0x83, byte ^ 0x20.
        var bytes: [UInt8] = Array("cd ".utf8)
        for byte in "Прив".utf8 {
            bytes += byte >= 0x83 ? [0x83, byte ^ 0x20] : [byte]
        }
        let path = try temporaryFile(bytes: bytes + [0x0A])
        var store = HistoryStore()
        store.load(path: path)
        #expect(store.entries == ["cd Прив"])
    }

    @Test func historyFileFormats() throws {
        let path = try temporaryFile(": 1700000000:0;ls -la\n: 1700000001:0;echo one\\\ntwo\nplain command\nls -la\n")
        var store = HistoryStore()
        store.load(path: path)
        #expect(store.entries == ["ls -la", "plain command", "echo one\ntwo"])
    }
}
