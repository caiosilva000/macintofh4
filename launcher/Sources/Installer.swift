import Foundation
import CryptoKit

struct Bottle: Identifiable, Hashable {
    let id: String
    let url: URL
    let name: String
    let hasGame: Bool

    var gameURL: URL? { Installer.findGame(in: url) }
    var steamPath: String { "C:\\Program Files (x86)\\Steam" }
}

enum LauncherError: LocalizedError {
    case crossOverMissing
    case notABottle(String)
    case patchesMissing(String)
    case applyFailed(String)

    var errorDescription: String? {
        switch self {
        case .crossOverMissing:
            return "CrossOver was not found in /Applications. Install CrossOver 26.3 or newer first."
        case .notABottle(let p):
            return "No Windows prefix found at " + p + "."
        case .patchesMissing(let p):
            return "Patch files are missing from " + p + "."
        case .applyFailed(let m):
            return m
        }
    }
}

enum Patch: String, CaseIterable {
    case kernelbase = "kernelbase.dll"
    case d3d12 = "d3d12.dll"
}

struct Installer {
    let crossOver: URL
    let patches: URL


    // MARK: - Discovery

    static func locateCrossOver() -> URL? {
        let candidates = [
            "/Applications/CrossOver.app/Contents/SharedSupport/CrossOver",
            NSHomeDirectory() + "/Applications/CrossOver.app/Contents/SharedSupport/CrossOver"
        ]
        for path in candidates where FileManager.default.fileExists(atPath: path + "/lib/wine") {
            return URL(fileURLWithPath: path)
        }
        return nil
    }

    static func locatePatches() -> URL? {
        var candidates: [URL] = []
        if let res = Bundle.main.resourceURL {
            candidates.append(res.appendingPathComponent("patches"))
        }
        let exe = URL(fileURLWithPath: CommandLine.arguments[0]).resolvingSymlinksInPath()
        candidates.append(exe.deletingLastPathComponent().appendingPathComponent("patches"))
        candidates.append(URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("patches"))
        for url in candidates {
            if FileManager.default.fileExists(atPath: url.appendingPathComponent("kernelbase.dll").path) {
                return url
            }
        }
        return nil
    }

    static func bottleName(_ url: URL) -> String {
        url.lastPathComponent
    }

    static func findGame(in bottle: URL) -> URL? {
        let direct = ["Program Files (x86)/Steam/steamapps/common/ForzaHorizon4/ForzaHorizon4.exe",
                      "Program Files/Steam/steamapps/common/ForzaHorizon4/ForzaHorizon4.exe",
                      "steamapps/common/ForzaHorizon4/ForzaHorizon4.exe",
                      "Program Files (x86)/SteamLibrary/steamapps/common/ForzaHorizon4/ForzaHorizon4.exe"]
        let fm = FileManager.default
        for rel in direct {
            let url = bottle.appendingPathComponent(rel)
            if fm.fileExists(atPath: url.path) { return url }
        }
        let roots = ["Program Files (x86)/Steam", "Program Files/Steam", "SteamLibrary", "Games"]
        for root in roots {
            let base = bottle.appendingPathComponent(root)
            guard let e = fm.enumerator(at: base, includingPropertiesForKeys: nil,
                                        options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { continue }
            for case let item as URL in e {
                if item.lastPathComponent == "ForzaHorizon4.exe" { return item }
            }
        }
        return nil
    }

    static func bottles(crossOver: URL) -> [Bottle] {
        let fm = FileManager.default
        let dir = URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent("Library/Application Support/CrossOver/Bottles")
        guard let items = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.isDirectoryKey]) else { return [] }
        var out: [Bottle] = []
        for item in items {
            guard (try? item.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else { continue }
            guard fm.fileExists(atPath: item.appendingPathComponent("drive_c").path) else { continue }
            out.append(Bottle(id: item.path, url: item, name: bottleName(item), hasGame: findGame(in: item) != nil))
        }
        return out.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    static func bottle(at url: URL) throws -> Bottle {
        let fm = FileManager.default
        guard fm.fileExists(atPath: url.appendingPathComponent("drive_c").path) else {
            throw LauncherError.notABottle(url.path)
        }
        return Bottle(id: url.path, url: url, name: bottleName(url), hasGame: findGame(in: url) != nil)
    }

    // MARK: - State

    var engineDir: URL { crossOver.appendingPathComponent("lib/wine/x86_64-windows") }
    func bottleDir(_ bottle: Bottle) -> URL { bottle.url.appendingPathComponent("drive_c/windows/system32") }

    func installed(_ bottle: Bottle) -> Bool {
        let fm = FileManager.default
        for dir in [engineDir, bottleDir(bottle)] {
            for patch in Patch.allCases {
                if !fm.fileExists(atPath: dir.appendingPathComponent(patch.rawValue).path) { return false }
            }
        }
        return fm.fileExists(atPath: bottle.url.appendingPathComponent("drive_c/windows/system32/apd12.dll").path)
    }

    func missingProvider(_ bottle: Bottle) -> Bool {
        !FileManager.default.fileExists(atPath: bottle.url.appendingPathComponent("drive_c/windows/system32/apd12.dll").path)
    }

    // MARK: - Install

    func install(into bottle: Bottle, env: [String: String], log: (String) -> Void) throws {
        let fm = FileManager.default
        guard fm.fileExists(atPath: patches.appendingPathComponent("kernelbase.dll").path) else {
            throw LauncherError.patchesMissing(patches.path)
        }
        guard fm.fileExists(atPath: engineDir.path) else {
            throw LauncherError.applyFailed("CrossOver engine directory is missing: " + engineDir.path)
        }

        for dir in [engineDir, bottleDir(bottle)] {
            for patch in Patch.allCases {
                let src = patches.appendingPathComponent(patch.rawValue)
                let dst = dir.appendingPathComponent(patch.rawValue)
                let bak = dir.appendingPathComponent(patch.rawValue + ".bak_macintofh4")
                if fm.fileExists(atPath: dst.path), !fm.fileExists(atPath: bak.path) {
                    try fm.copyItem(at: dst, to: bak)
                    log("backed up " + dst.path)
                }
                if fm.fileExists(atPath: dst.path) { try fm.removeItem(at: dst) }
                try fm.copyItem(at: src, to: dst)
                let a = try Self.sha256(src)
                let b = try Self.sha256(dst)
                guard a == b else { throw LauncherError.applyFailed("checksum mismatch after copying " + dst.path) }
                log("installed " + patch.rawValue + " -> " + dst.path)
            }
        }

        if missingProvider(bottle) {
            log("warning: apd12.dll (GPTK 4 D3DMetal provider) is missing from the bottle")
        }

        try writeEnvironment(bottle: bottle, env: env, log: log)
        log("done. start Steam in this bottle, then launch the game.")
    }

    func writeEnvironment(bottle: Bottle, env: [String: String], log: (String) -> Void) throws {
        let conf = bottle.url.appendingPathComponent("cxbottle.conf")
        guard FileManager.default.fileExists(atPath: conf.path) else {
            log("cxbottle.conf not found; the launcher will pass the variables at runtime instead")
            return
        }
        var text = try String(contentsOf: conf, encoding: .utf8)
        let backup = conf.appendingPathExtension("bak_macintofh4")
        if !FileManager.default.fileExists(atPath: backup.path) {
            try? FileManager.default.copyItem(at: conf, to: backup)
        }

        var lines = text.components(separatedBy: "\n")
        guard let header = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "[EnvironmentVariables]" }) else {
            log("no [EnvironmentVariables] section in cxbottle.conf; runtime variables will be used instead")
            return
        }

        var end = lines.count
        var i = header + 1
        while i < lines.count {
            let t = lines[i].trimmingCharacters(in: .whitespaces)
            if t.hasPrefix("[") { end = i; break }
            i += 1
        }

        for (key, value) in env.sorted(by: { $0.key < $1.key }) {
            let entry = "\"" + key + "\" = \"" + value + "\""
            if let existing = lines[header..<end].firstIndex(where: {
                $0.trimmingCharacters(in: .whitespaces).hasPrefix("\"" + key + "\"")
            }) {
                lines[existing] = entry
            } else {
                lines.insert(entry, at: end)
                end += 1
            }
        }
        text = lines.joined(separator: "\n")
        try text.write(to: conf, atomically: true, encoding: .utf8)
        log("wrote " + String(env.count) + " environment variables to cxbottle.conf")
    }

    func uninstall(from bottle: Bottle, log: (String) -> Void) -> Int {
        let fm = FileManager.default
        var restored = 0
        for dir in [engineDir, bottleDir(bottle)] {
            for patch in Patch.allCases {
                let dst = dir.appendingPathComponent(patch.rawValue)
                let bak = dir.appendingPathComponent(patch.rawValue + ".bak_macintofh4")
                if fm.fileExists(atPath: bak.path) {
                    try? fm.removeItem(at: dst)
                    if (try? fm.moveItem(at: bak, to: dst)) != nil {
                        restored += 1
                        log("restored " + dst.path)
                    }
                }
            }
        }
        let conf = bottle.url.appendingPathComponent("cxbottle.conf")
        let bak = conf.appendingPathExtension("bak_macintofh4")
        if fm.fileExists(atPath: bak.path) {
            try? fm.removeItem(at: conf)
            try? fm.moveItem(at: bak, to: conf)
            log("restored cxbottle.conf")
        }
        return restored
    }

    // MARK: - Helpers

    static func sha256(_ url: URL) throws -> String {
        let data = try Data(contentsOf: url)
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
