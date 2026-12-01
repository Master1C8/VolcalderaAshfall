import Darwin
import Foundation

@main
struct MacTransactionTests {
    static var fm: FileManager { .default }

    static func main() throws {
        let arguments = CommandLine.arguments
        let game = URL(fileURLWithPath: arguments[1])
        let resources = URL(fileURLWithPath: arguments[2])
        let core = try InstallerCore(root: game, resources: resources)
        if arguments.count == 4 && arguments[3] == "--interrupt" {
            try core.install { if $0 == 7 { _exit(79) } }
            throw InstallFailure("Forced interruption did not run")
        }
        if arguments.count == 4 && arguments[3] == "--install-only" {
            try core.install()
            return
        }
        let config = core.config
        let state = game.appendingPathComponent(InstallerCore.stateName)
        let installed = state.appendingPathComponent("installed.json")
        let pending = state.appendingPathComponent("pending")
        let first = config.files.keys.sorted()[0]
        let added = config.files.keys.sorted().first { config.originals[$0] == nil }!
        let unrelated = game.appendingPathComponent("game/saves/keep.bin")
        let official = game.appendingPathComponent("game/tl/es/keep.rpy")
        let otherMod = game.appendingPathComponent("game/mods/another-mod.txt")
        let protected = [unrelated, official, otherMod]
        let protectedHashes = try protected.map { try hash($0) }
        func expect(_ installedFiles: Bool) throws {
            for (name, digest) in config.files {
                let want = installedFiles ? digest : config.originals[name] ?? ""
                try check(try hash(game.appendingPathComponent(name)) == want, name)
            }
            try check(try protected.map { try hash($0) } == protectedHashes, "Unrelated files changed.")
        }

        try expect(false)
        do {
            try core.install { if $0 == 3 { throw InstallFailure("test injected failure") } }
            throw InstallFailure("Expected rollback")
        } catch {
            try check(error.localizedDescription == "test injected failure", error.localizedDescription)
        }
        try expect(false)
        try check(!fm.fileExists(atPath: pending.path), "Rollback left a pending transaction")
        print("Failure after three writes rolled back every file")

        let child = Process()
        child.executableURL = URL(fileURLWithPath: arguments[0])
        child.arguments = [game.path, resources.path, "--interrupt"]
        try child.run()
        child.waitUntilExit()
        try check(child.terminationStatus == 79 && fm.fileExists(atPath: pending.path), "Crash checkpoint absent")
        try check(try hash(game.appendingPathComponent(first)) != (config.originals[first] ?? ""), "No partial writes")
        try core.install()
        try expect(true)
        try check(!fm.fileExists(atPath: pending.path), "Recovered transaction did not commit")
        print("Recovered after process exit and installed the full payload")

        let receipt = try Data(contentsOf: installed)
        let modification = try fm.attributesOfItem(atPath: installed.path)[.modificationDate] as? Date
        try core.install()
        try check(try Data(contentsOf: installed) == receipt &&
            (fm.attributesOfItem(atPath: installed.path)[.modificationDate] as? Date) == modification, "Repeat attempted new writes")
        try expect(true)
        print("Second installation was a no-op")

        try core.install(restore: true)
        try expect(false)
        try check(!fm.fileExists(atPath: installed.path), "Restore retained installed ownership")
        print("Restored three original scripts and removed only owned overlay files")

        let foreign = game.appendingPathComponent(added)
        try Data("other-mod".utf8).write(to: foreign)
        do {
            try core.install()
            throw InstallFailure("Installer accepted a foreign file")
        } catch {
            try check(error.localizedDescription.contains("another mod"), error.localizedDescription)
        }
        try check(try Data(contentsOf: foreign) == Data("other-mod".utf8), "Foreign file altered")
        try fm.removeItem(at: foreign)
        try fm.createSymbolicLink(at: foreign, withDestinationURL: otherMod)
        do {
            try core.install()
            throw InstallFailure("Installer accepted a linked path")
        } catch {
            try check(error.localizedDescription.contains("Linked"), error.localizedDescription)
        }
        try fm.removeItem(at: foreign)
        try expect(false)
        print("Rejected foreign files and links without modifying protected data")
    }

    static func check(_ expression: @autoclosure () throws -> Bool, _ message: String) throws {
        if try !expression() { throw InstallFailure(message) }
    }

    static func hash(_ file: URL) throws -> String {
        guard fm.fileExists(atPath: file.path) else { return "" }
        return InstallerCore.digest(try Data(contentsOf: file))
    }
}
