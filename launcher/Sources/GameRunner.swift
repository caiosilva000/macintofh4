import Foundation

final class GameRunner: ObservableObject {
    enum Stage: Equatable {
        case idle
        case steam
        case waiting
        case game
        case failed(String)

        var isActive: Bool { self != .idle && self != .failed("") }
    }

    @Published private(set) var stage: Stage = .idle
    @Published var status = ""

    private var steam: Process?
    private var game: Process?
    private var pendingWork: DispatchWorkItem?
    var log: ((String) -> Void)?

    var running: Bool {
        if case .game = stage { return true }
        return false
    }

    static func wineBinary(_ crossOver: URL) -> URL? {
        for rel in ["bin/wine64", "bin/wine", "wine/bin/wine64"] {
            let url = crossOver.appendingPathComponent(rel)
            if FileManager.default.isExecutableFile(atPath: url.path) { return url }
        }
        return nil
    }

    static func windowsPath(of url: URL, in bottle: Bottle) -> String? {
        let prefix = bottle.url.appendingPathComponent("drive_c").path
        let full = url.path
        guard full.hasPrefix(prefix) else { return nil }
        return "C:" + String(full.dropFirst(prefix.count)).replacingOccurrences(of: "/", with: "\\")
    }

    func play(bottle: Bottle, crossOver: URL, env: [String: String], delay: Double) {
        guard stage == .idle || { if case .failed = stage { return true }; return false }() else { return }
        guard let wine = Self.wineBinary(crossOver) else {
            stage = .failed("wine binary not found inside CrossOver")
            log?("wine binary not found inside " + crossOver.path)
            return
        }
        guard let gameURL = bottle.gameURL else {
            stage = .failed("ForzaHorizon4.exe not found in this bottle")
            log?("ForzaHorizon4.exe not found in " + bottle.url.path)
            return
        }
        guard let gamePath = Self.windowsPath(of: gameURL, in: bottle) else {
            stage = .failed("Could not map the game path into the bottle")
            return
        }

        var runEnv = ProcessInfo.processInfo.environment
        for (k, v) in env { runEnv[k] = v }
        runEnv["WINEPREFIX"] = bottle.url.path
        runEnv["WINEDEBUG"] = "-all"
        runEnv["WINEDLLOVERRIDES"] = "xinput1_3=n"

        let steamDir = gameURL
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let steamExe = steamDir.appendingPathComponent("steam.exe")

        if FileManager.default.fileExists(atPath: steamExe.path) {
            stage = .steam
            status = "Starting Steam"
            log?("starting Steam silently")
            let p = Process()
            p.executableURL = wine
            p.arguments = ["C:\\Program Files (x86)\\Steam\\steam.exe", "-silent"]
            p.currentDirectoryURL = steamDir
            p.environment = runEnv
            p.standardOutput = FileHandle.nullDevice
            p.standardError = FileHandle.nullDevice
            do { try p.run(); steam = p } catch {
                log?("Steam did not start: " + error.localizedDescription)
            }
        }

        stage = .waiting
        status = "Waiting for Steam"
        log?("launching the game in " + String(Int(delay)) + "s")

        let work = DispatchWorkItem { [weak self] in
            guard let self, self.stage == .waiting else { return }
            self.log?("launching " + gamePath)
            let p = Process()
            p.executableURL = wine
            p.arguments = [gamePath]
            p.currentDirectoryURL = gameURL.deletingLastPathComponent()
            p.environment = runEnv
            p.terminationHandler = { [weak self] _ in
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.stage = .idle
                    self.status = "Game exited"
                    self.log?("game process exited")
                }
            }
            do {
                try p.run()
                self.game = p
                self.stage = .game
                self.status = "Running"
            } catch {
                self.stage = .failed("Could not start the game")
                self.log?("launch failed: " + error.localizedDescription)
            }
        }
        pendingWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    func stop() {
        pendingWork?.cancel()
        pendingWork = nil
        game?.terminate()
        steam?.terminate()
        game = nil
        steam = nil
        stage = .idle
        status = "Stopped"
        log?("processes terminated")
    }
}
