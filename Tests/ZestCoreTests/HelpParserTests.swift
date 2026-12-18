import Testing
@testable import ZestCore

@Suite struct HelpParserTests {
    func names(_ result: HelpParser.Result) -> [String] {
        result.subcommands.compactMap { $0.name.all.first }
    }

    @Test func cobraWithColons() {
        let help = """
        Work seamlessly with GitHub from the command line.

        CORE COMMANDS
          auth:          Authenticate gh and git with GitHub
          pr:            Manage pull requests

        HELP TOPICS
          environment:   Environment variables that can be used with gh
          exit-codes:    Exit codes used by gh

        FLAGS
          --help      Show help for command
          --version   Show gh version
        """
        let result = HelpParser.parse(help)
        #expect(names(result) == ["auth", "pr"])
        #expect(result.subcommands.first?.description == "Authenticate gh and git with GitHub")
        #expect(result.options.count == 2)
    }

    @Test func dockerPlugins() {
        let help = """
        Management Commands:
          builder     Manage builds
          compose*    Docker Compose
          scout*      Docker Scout
        """
        #expect(names(HelpParser.parse(help)) == ["builder", "compose", "scout"])
    }

    @Test func npmCommandParagraph() {
        let help = """
        All commands:

            access, adduser, audit, bugs, cache, ci, completion,
            config, dedupe

        Specify configs in the ini-formatted file:
        """
        #expect(names(HelpParser.parse(help)) == ["access", "adduser", "audit", "bugs", "cache", "ci", "completion", "config", "dedupe"])
    }

    @Test func keepsColonsInsideNames() {
        let help = """
        Commands:
          apps:list [platform]    List FirebaseApps within a Firebase project.
          deploy                  Deploy code and assets to your Firebase project
        """
        #expect(names(HelpParser.parse(help)) == ["apps:list", "deploy"])
    }

    @Test func opensslGrid() {
        let help = """
        help:

        Standard commands
        asn1parse         ca                ciphers           cmp               
        s_client          version           x509              

        Message Digest commands (see the `dgst' command for more details)
        blake2b512        md5               sha512-224        
        sm3               

        Cipher commands (see the `enc' command for more details)
        aes-128-cbc       base64            zlib              
        """
        #expect(names(HelpParser.parse(help)) == [
            "asn1parse", "ca", "ciphers", "cmp", "s_client", "version", "x509",
            "blake2b512", "md5", "sha512-224", "sm3", "aes-128-cbc", "base64", "zlib",
        ])
    }

    @Test func gitCommandGroups() {
        let help = """
        usage: git [-v | --version] [-h | --help] [-C <path>] [-c <name>=<value>]
                   <command> [<args>]

        These are common Git commands used in various situations:

        start a working area (see also: git help tutorial)
           clone      Clone a repository into a new directory
           init       Create an empty Git repository or reinitialize an existing one

        grow, mark and tweak your common history
           branch     List, create, or delete branches

        'git help -a' and 'git help -g' list available subcommands and some
        concept guides. See 'git help <command>' or 'git help <concept>'
        """
        let result = HelpParser.parse(help, programWords: ["git"])
        #expect(names(result) == ["clone", "init", "branch"])
        #expect(result.subcommands.last?.description == "List, create, or delete branches")
    }

    @Test func brewExamples() {
        let help = """
        Example usage:
          brew search TEXT|/REGEX/
          brew install FORMULA|CASK...

        Troubleshooting:
          brew install --verbose --debug FORMULA|CASK
          brew doctor

        Further help:
          man brew
          https://docs.brew.sh
        """
        #expect(names(HelpParser.parse(help, programWords: ["brew"])) == ["search", "install", "doctor"])
    }

    @Test func examplesAreIgnoredWhenThereIsARealList() {
        let help = """
        Examples:
          tool fetch
          tool example-only

        Commands:
          fetch    Download everything
        """
        #expect(names(HelpParser.parse(help, programWords: ["tool"])) == ["fetch"])
    }

    @Test func proseAfterCommandsIsNotACommand() {
        let help = """
        Commands:
          run      Run the app

        see the manual for more:
          https://example.com
          first   example
        """
        #expect(names(HelpParser.parse(help)) == ["run"])
    }

    @Test func failuresSayWhatWentWrong() {
        func message(_ result: ShellResult) -> String { HelpParser.failure(command: "x", help: result) }
        #expect(message(ShellResult(stdout: "", stderr: "env: x: No such file or directory", status: 127)).contains("not found"))
        #expect(message(ShellResult(stdout: "\n")).contains("printed nothing"))
        #expect(message(ShellResult(stdout: "", stderr: "usage: x [file]", status: 1)).contains("no commands or options"))
    }
}

@Suite struct SpecYAMLTests {
    @Test func quotesWordsYAMLReadsAsBooleans() throws {
        var spec = Spec(name: Names(["make"]))
        spec.options = [Option(name: Names(["-j"]), description: "Jobs")]
        spec.options?[0].args = OneOrMany([Arg(name: "n")])
        let yaml = try SpecStore.encodeYAML(spec)
        #expect(yaml.contains("name: 'n'"))
    }
}
