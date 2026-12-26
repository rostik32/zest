import Testing
@testable import ZestCore

/// Commands zest has a spec for but the shell can't run are not suggested.
@Suite struct MissingCommandsTests {
    let engine: Engine = {
        let fs = FakeFileSystem(tree: [
            "/bin": [FileEntry(name: "git", isDirectory: false), FileEntry(name: "sudo", isDirectory: false),
                     FileEntry(name: "tool", isDirectory: true)],
            "/work/bin": [FileEntry(name: "ddx", isDirectory: false)],
        ])
        var settings = EngineSettings()
        settings.pathCommands = false
        return Engine(store: SpecStore(directories: [Fixtures.specs]), fileSystem: fs, settings: settings)
    }()

    func names(
        _ buffer: String, path: String? = "/bin", names: Set<String> = [], aliases: [String: String] = [:],
        engine: Engine? = nil
    ) -> [String] {
        (engine ?? self.engine).complete(CompletionRequest(
            buffer: buffer, cwd: "/work", aliases: aliases,
            commands: path.map { ShellCommands(path: $0, names: names) })).items.map(\.name)
    }

    @Test func onlyInstalledCommands() {
        #expect(names("").sorted() == ["command", "git", "sudo"])  // `command` is a builtin
        #expect(names("dd") == [])
        #expect(names("tool") == [])  // a folder on $PATH is not a program
    }

    @Test func functionsAndAliasesCount() {
        #expect(names("dd", names: ["ddx"]) == ["ddx"])
        #expect(names("dd", aliases: ["ddx": "echo"]) == ["ddx"])
    }

    @Test func relativeFoldersOnPath() {
        #expect(names("dd", path: "/bin:bin") == ["ddx"])
    }

    @Test func nothingIsHiddenWithoutTheShellsPathOrWithTheSettingOff() {
        #expect(names("dd", path: nil) == ["ddx"])
        engine.settings.hideMissingCommands = false
        #expect(names("dd") == ["ddx"])
    }

    @Test func yourOwnSpecsAlwaysShow() {
        let mine = TempFiles.folder(["mything.yaml": "name: mything\ndescription: Mine\n"])
        let store = SpecStore(directories: [mine, Fixtures.specs])
        let engine = Engine(store: store, fileSystem: FakeFileSystem(tree: [:]))
        #expect(names("myt", engine: engine) == ["mything"])
        #expect(names("gi", engine: engine) == [])
    }

    @Test func afterSudoButNotAfterRunnersOfRemoteCommands() {
        #expect(names("sudo ddx") == [])
        #expect(names("sudo gi") == ["git"])
        // `remote` stands for npx or `docker exec`: what it runs need not be installed here.
        let folder = TempFiles.folder([
            "remote.yaml": "name: remote\nargs:\n  name: command\n  isCommand: true\n",
            "ddx.yaml": "name: ddx\n",
        ])
        let engine = Engine(store: SpecStore(directories: [folder]), fileSystem: FakeFileSystem(tree: [:]))
        #expect(names("remote dd", engine: engine) == ["ddx"])
    }

    @Test func historyOfAMissingCommand() {
        func history(_ path: String?) -> [String] {
            engine.complete(CompletionRequest(
                buffer: "ddx r", cwd: "/work", history: ["ddx run"],
                commands: path.map { ShellCommands(path: $0) })).items.filter { $0.kind == .history }.map(\.name)
        }
        #expect(history(nil) == ["ddx run"])
        #expect(history("/work/bin") == ["ddx run"])
        #expect(history("/bin") == [])
    }

    @Test func aMissingCommandStillCompletesOnceTyped() {
        #expect(names("git ch", path: "/nowhere").first == "checkout")
    }

    @Test func programsOnRealFolders() throws {
        let dir = try temporaryDirectory()
        try write("#!/bin/sh\n", to: dir + "/plain")
        #expect(LocalFileSystem().programs(dir) == [])  // not executable
        let before = LocalFileSystem().modified(dir)
        #expect(before != nil)
        #expect(LocalFileSystem().programs("/bin").contains("ls"))
        #expect(LocalFileSystem().modified(dir + "/none") == nil)
    }
}
