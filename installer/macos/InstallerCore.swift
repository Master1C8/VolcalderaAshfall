import CryptoKit
import Darwin
import Foundation

struct InstallFailure: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

struct PackageConfig: Codable, Sendable {
    let schemaVersion: Int
    let steamApp: Int
    let steamBuild: Int
    let gameVersion: String
    let localeCount: Int
    let guards: [String: String]
    let originals: [String: String]
    let files: [String: String]
}

private struct Receipt: Codable {
    let build: Int
    let files: [String: String]
}

private struct Change: Codable {
    let path: String
    let before: String
    let after: String
}

private struct Journal: Codable {
    let previous: String
    let next: String
    let changes: [Change]
}

struct InstallerCore: Sendable {
    static let gameName = "Volcaldera Ashfall Demo"
    static let stateName = ".vnrevival-ashfall"
    static var fm: FileManager { .default }

    let root: URL
    let resources: URL
    let config: PackageConfig

    init(root: URL, resources: URL) throws {
        self.root = root.resolvingSymlinksInPath().standardizedFileURL
        self.resources = resources.standardizedFileURL
        config = try JSONDecoder().decode(PackageConfig.self, from: Data(contentsOf: resources.appendingPathComponent("PackageConfig.json")))
        guard config.schemaVersion == 1, config.steamApp == 5333400, config.steamBuild == 26499342,
              config.localeCount == 28, !config.files.isEmpty, !config.guards.isEmpty,
              Set(config.originals.keys).isSubset(of: config.files.keys),
              Set(config.guards.keys).isDisjoint(with: config.files.keys) else {
            throw InstallFailure("Invalid localization package.")
        }
        for table in [config.guards, config.originals, config.files] {
            for (path, hash) in table {
                guard path.hasPrefix("game/"), Self.validPath(path), Self.validHash(hash) else {
                    throw InstallFailure("Invalid localization file: \(path)")
                }
            }
        }
    }

    private var state: URL { root.appendingPathComponent(Self.stateName) }
    private var receipt: URL { state.appendingPathComponent("installed.json") }
    private var pending: URL { state.appendingPathComponent("pending") }

    static func resolve(_ candidate: URL) -> URL? {
        let root = candidate.pathExtension == "app" ? candidate.deletingLastPathComponent() : candidate
        guard fm.fileExists(atPath: root.appendingPathComponent("AshfallGame.app/Contents/MacOS/AshfallGame").path),
              fm.fileExists(atPath: root.appendingPathComponent("game/script_version.txt").path) else { return nil }
        return root
    }

    static func detect() -> URL? {
        let home = fm.homeDirectoryForCurrentUser
        let steam = home.appendingPathComponent("Library/Application Support/Steam")
        let field = #""path"\s*"([^"]+)""#
        func libraries(_ root: URL) -> [URL] {
            let file = root.appendingPathComponent("steamapps/libraryfolders.vdf")
            guard let text = try? String(contentsOf: file, encoding: .utf8),
                  let regex = try? NSRegularExpression(pattern: field) else { return [] }
            return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap {
                guard let range = Range($0.range(at: 1), in: text) else { return nil }
                return URL(fileURLWithPath: text[range].replacingOccurrences(of: #"\\"#, with: #"\"#))
            }
        }
        let volumes = fm.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: [.skipHiddenVolumes]) ?? []
        let external = volumes.flatMap { [$0] + ((try? fm.contentsOfDirectory(at: $0, includingPropertiesForKeys: [.isDirectoryKey], options: .skipsHiddenFiles)) ?? []) }
        return ([steam] + libraries(steam) + external).lazy
            .compactMap { library in resolve(library.appendingPathComponent("steamapps/common/\(gameName)")) }
            .first
    }

    func install(restore: Bool = false, didWrite: (Int) throws -> Void = { _ in }) throws {
        try verifyGame()
        try Self.ensureDirectory(state, below: root)
        let lock = try Self.safeURL("lock", below: state)
        _ = try Self.hash(at: lock)
        let fd = open(lock.path, O_RDWR | O_CREAT | O_NOFOLLOW, 0o600)
        guard fd >= 0 else { throw InstallFailure("Cannot open the installer lock.") }
        defer { close(fd) }
        guard flock(fd, LOCK_EX | LOCK_NB) == 0 else { throw InstallFailure("Another installer is already running.") }

        try recover()
        let previous = try readReceipt()
        if restore && previous == nil { return }
        let priorDigest = try Self.hash(at: receipt)
        var changes: [Change] = []
        for (path, after) in config.files.sorted(by: { $0.key < $1.key }) {
            let gameFile = try Self.safeURL(path, below: root)
            let before = try Self.hash(at: gameFile)
            let originalHash = config.originals[path] ?? ""
            let expected = previous?.files[path] ?? originalHash
            guard before == expected else { throw InstallFailure("File has changed or belongs to another mod: \(path)") }
            if !restore {
                let payload = try Self.safeURL("Payload/\(path)", below: resources)
                guard try Self.hash(at: payload) == after else { throw InstallFailure("Installer file failed SHA-256: \(path)") }
            }
            if !originalHash.isEmpty {
                let backup = try Self.safeURL("originals/\(path)", below: state)
                let backupHash = try Self.hash(at: backup)
                if backupHash.isEmpty && previous == nil {
                    try Self.write(from: gameFile, hash: originalHash, to: backup, below: state)
                } else if backupHash != originalHash {
                    throw InstallFailure("Original backup is missing or has changed: \(path)")
                }
            }
            let wanted = restore ? originalHash : after
            if before != wanted { changes.append(Change(path: path, before: before, after: wanted)) }
        }
        if changes.isEmpty { return }

        let work = state.appendingPathComponent("work-\(UUID().uuidString)")
        try Self.ensureDirectory(work, below: state)
        defer { try? Self.fm.removeItem(at: work) }
        let nextData = try restore ? nil : Self.encode(Receipt(build: config.steamBuild, files: config.files))
        for change in changes {
            if !change.before.isEmpty {
                try Self.write(from: try Self.safeURL(change.path, below: root), hash: change.before,
                               to: try Self.safeURL("before/\(change.path)", below: work), below: work)
            }
            if !change.after.isEmpty {
                let source = restore
                    ? try Self.safeURL("originals/\(change.path)", below: state)
                    : try Self.safeURL("Payload/\(change.path)", below: resources)
                try Self.write(from: source, hash: change.after,
                               to: try Self.safeURL("after/\(change.path)", below: work), below: work)
            }
        }
        let journal = Journal(previous: priorDigest, next: nextData.map(Self.digest) ?? "", changes: changes)
        try Self.encode(journal).write(to: work.appendingPathComponent("journal.json"), options: .atomic)
        guard try Self.hash(at: receipt) == journal.previous else {
            throw InstallFailure("Installer state changed during staging.")
        }
        try Self.fm.moveItem(at: work, to: pending)
        do {
            for (index, change) in changes.enumerated() {
                try apply(change, rollback: false)
                try didWrite(index + 1)
            }
            if let nextData { try nextData.write(to: receipt, options: .atomic) }
            else { try Self.fm.removeItem(at: receipt) }
            try recover()
        } catch {
            do { try recover() }
            catch let recovery { throw InstallFailure("\(error.localizedDescription) Recovery: \(recovery.localizedDescription)") }
            throw error
        }
    }

    private func verifyGame() throws {
        guard Self.resolve(root) != nil else { throw InstallFailure("Select the Volcaldera Ashfall Demo installation folder.") }
        for (path, expected) in config.guards {
            guard try Self.hash(at: Self.safeURL(path, below: root)) == expected else {
                throw InstallFailure("Unsupported demo version. Steam build \(config.steamBuild) is required.")
            }
        }
        let common = root.deletingLastPathComponent()
        if common.lastPathComponent == "common" {
            let acf = common.deletingLastPathComponent().appendingPathComponent("appmanifest_5333400.acf")
            if Self.fm.fileExists(atPath: acf.path) {
                let text = try String(contentsOf: acf, encoding: .utf8)
                let build = #""buildid"\s*"\#(config.steamBuild)""#
                guard text.range(of: build, options: .regularExpression) != nil else {
                    throw InstallFailure("Unsupported Steam build. Install build \(config.steamBuild).")
                }
            }
        }
    }

    private func readReceipt() throws -> Receipt? {
        guard try !Self.hash(at: receipt).isEmpty else { return nil }
        let value = try JSONDecoder().decode(Receipt.self, from: Data(contentsOf: receipt))
        guard value.build == config.steamBuild, Set(value.files.keys) == Set(config.files.keys),
              value.files.values.allSatisfy(Self.validHash) else { throw InstallFailure("Unrecognized installation receipt.") }
        return value
    }

    private func recover() throws {
        guard try Self.kind(at: pending) != nil else { return }
        try Self.ensureDirectory(pending, below: state)
        let file = try Self.safeURL("journal.json", below: pending)
        guard try !Self.hash(at: file).isEmpty else { throw InstallFailure("Interrupted installation journal is missing.") }
        let journal = try JSONDecoder().decode(Journal.self, from: Data(contentsOf: file))
        guard journal.previous != journal.next, [journal.previous, journal.next].allSatisfy({ $0.isEmpty || Self.validHash($0) }),
              Set(journal.changes.map(\.path)).count == journal.changes.count, !journal.changes.isEmpty,
              journal.changes.allSatisfy({ c in config.files[c.path] != nil && c.before != c.after &&
                  [c.before, c.after].allSatisfy { $0.isEmpty || Self.validHash($0) } })
        else { throw InstallFailure("Unexpected interrupted installation journal.") }
        let now = try Self.hash(at: receipt)
        if now == journal.next {
            for change in journal.changes {
                guard try Self.hash(at: Self.safeURL(change.path, below: root)) == change.after
                else { throw InstallFailure("Committed file has changed: \(change.path)") }
            }
        } else if now == journal.previous {
            for change in journal.changes.reversed() { try apply(change, rollback: true) }
        } else {
            throw InstallFailure("Installer receipt changed during recovery.")
        }
        try Self.fm.removeItem(at: pending)
    }

    private func apply(_ change: Change, rollback: Bool) throws {
        let target = try Self.safeURL(change.path, below: root)
        let current = try Self.hash(at: target)
        let wanted = rollback ? change.before : change.after
        if current == wanted { return }
        guard current == (rollback ? change.after : change.before) else {
            throw InstallFailure("File was modified while the installer was running: \(change.path)")
        }
        if wanted.isEmpty { try Self.fm.removeItem(at: target) }
        else {
            let source = try Self.safeURL("\(rollback ? "before" : "after")/\(change.path)", below: pending)
            try Self.write(from: source, hash: wanted, to: target, below: root)
        }
    }

    static func encode<T: Encodable>(_ value: T) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(value)
    }

    static func digest(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private static func validHash(_ hash: String) -> Bool {
        hash.range(of: "^[0-9a-f]{64}$", options: .regularExpression) != nil
    }

    private static func validPath(_ path: String) -> Bool {
        path.split(separator: "/", omittingEmptySubsequences: false).allSatisfy {
            !$0.isEmpty && $0 != "." && $0 != ".." && $0.range(of: "^[a-zA-Z0-9_.-]+$", options: .regularExpression) != nil
        }
    }

    private static func kind(at url: URL) throws -> FileAttributeType? {
        do { return try fm.attributesOfItem(atPath: url.path)[.type] as? FileAttributeType }
        catch let error as NSError where error.domain == NSCocoaErrorDomain && [NSFileNoSuchFileError, NSFileReadNoSuchFileError].contains(error.code) { return nil }
    }

    private static func safeURL(_ relative: String, below base: URL) throws -> URL {
        guard validPath(relative) else { throw InstallFailure("Unsafe file path: \(relative)") }
        var result = base
        let parts = relative.split(separator: "/")
        for (index, part) in parts.enumerated() {
            result.appendPathComponent(String(part))
            if let kind = try kind(at: result) {
                let isFinal = index == parts.count - 1
                guard kind == .typeDirectory || (isFinal && kind == .typeRegular) else {
                    throw InstallFailure("Linked or unsupported path: \(relative)")
                }
            }
        }
        return result
    }

    private static func hash(at url: URL) throws -> String {
        guard let kind = try kind(at: url) else { return "" }
        guard kind == .typeRegular else { throw InstallFailure("Expected a regular file: \(url.lastPathComponent)") }
        return try digest(Data(contentsOf: url, options: .mappedIfSafe))
    }

    private static func ensureDirectory(_ url: URL, below base: URL) throws {
        if url.path == base.path { return }
        let relative = String(url.path.dropFirst(base.path.count + 1))
        _ = try safeURL(relative, below: base)
        try fm.createDirectory(at: url, withIntermediateDirectories: true)
    }

    private static func write(from source: URL, hash: String, to target: URL, below base: URL) throws {
        guard try kind(at: source) == .typeRegular else { throw InstallFailure("Backup or payload file missing.") }
        let bytes = try Data(contentsOf: source, options: .mappedIfSafe)
        guard digest(bytes) == hash else { throw InstallFailure("File integrity check failed: \(source.lastPathComponent)") }
        try ensureDirectory(target.deletingLastPathComponent(), below: base)
        try bytes.write(to: target, options: .atomic)
    }
}
