import Foundation
import Combine

final class GameRunner: ObservableObject {
    enum Stage: Equatable {
        case idle
        case steam
        case waiting(Int)
        case launching
        case running
        case stopped
        case failed(String)

        var isBusy: Bool {
            switch self {
            case .steam, .waiting, .launching, .running: return true
            default: return false
            }
        }

        var title: String {
            switch self {
            case .idle: return "Idle"
            case .steam: return "Starting Steam"
            case .waiting(let s): return "Starting the game in " + String(s) + "s"
            case .launching: return "Launching Forza Horizon 4"
            case .running: return "Game is running"
            case .stopped: return "Stopped"
            case .failed(let m): return m
            }
        }
    }

    @Published private(set) var stage: Stage = .idle
    @Published private(set) var startedAt: Date?

    var log: ((String) -> Void)?

    private var steam: Process?
    private var game: Process?
    private var timer: DispatchSourceTimer?
    private var generation = 0

    var isBusy: Bool { stage.isBusy }

    // MARK: - Discovery

    static func wineBinary(_ crossOver: URL) -> URL? {
        for rel in ["bin/wine64", "bin/wine", "wine/bin/wine64"] {
            let url = crossOver.appendingPathComponent(rel)
            if FileManager.default.isExecutableFile(atPath: url.path) { return url }
        }
        return nil
    }

    static func windowsPath(of url: URL, in bottle: Bottle) -> String? {
        let prefix = bottle.url.appendingPathComponent("drive_c").path + "/"
        let full = url.path
        guard full.hasPrefix(prefix) else { return nil }
        return "C:\\" + String(full.dropFirst(prefix.count)).replacingOccurrences(of: "/", with: "\\")
    }

    static func steamBinary(in bottle: Bottle) -> URL? {
        let candidates = ["drive_c/Program Files (x86)/Steam/steam.exe",
                          "drive_c/Program Files/Steam/steam.exe",
                          "drive_c/Steam/steam.exe"]
        for rel in candidates {
            let url = bottle.url.appendingPathComponent(rel)
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }
        return nil
    }

    static func steamWindowsPath(_ bottle: Bottle) -> String? {
        guard let steam = steamBinary(in: bottle) else { return nil }
        return windowsPath(of: steam, in: bottle)
    }

    // MARK: - Launch

    func play(bottle: Bottle, crossOver: URL, env: [String: String], delay: Double) {
        guard !isBusy else {
            log?("launch ignored: an operation is already running")
            return
        }
        guard let wine = Self.wineBinary(crossOver) else {
            stage = .failed("CrossOver has no wine binary to run.")
            log?("wine binary missing in " + crossOver.path)
            return
        }
        guard let gameURL = bottle.gameURL else {
            stage = .failed("ForzaHorizon4.exe was not found in this bottle.")
            log?("ForzaHorizon4.exe not found in " + bottle.url.path)
            return
        }
        guard let gamePath = Self.windowsPath(of: gameURL, in: bottle) else {
            stage = .failed("The game sits outside drive_c; pick the bottle that contains it.")
            return
        }
        if let key = env.keys.first(where: { $0.hasPrefix("HB_TSSHIM") && env[$0] != "1" }) {
            log?("note: " + key + " is not 1")
        }

        generation += 1
        let token = generation

        var runEnv = ProcessInfo.processInfo.environment
        for (key, value) in env { runEnv[key] = value }
        runEnv["WINEPREFIX"] = bottle.url.path
        runEnv["WINEDEBUG"] = "-all"

        if let steamURL = Self.steamBinary(in: bottle),
           let steamPath = Self.steamWindowsPath(bottle) {
            stage = .steam
            log?("starting Steam from " + steamURL.path)
            let process = Process()
            process.executableURL = wine
            process.arguments = [steamPath, "-silent"]
            process.currentDirectoryURL = steamURL.deletingLastPathComponent()
            process.environment = runEnv
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            do {
                try process.run()
                steam = process
            } catch {
                log?("Steam did not start: " + error.localizedDescription)
            }
        } else {
            log?("Steam is not installed in this bottle; starting the game directly")
        }

        let seconds = max(0, Int(delay.rounded()))
        stage = .waiting(seconds)
        log?("game starts in " + String(seconds) + "s")

        let source = DispatchSource.makeTimerSource(queue: .main)
        var remaining = seconds
        source.schedule(deadline: .now() + 1, repeating: 1)
        source.setEventHandler { [weak self] in
            guard let self, self.generation == token else { return }
            remaining -= 1
            if remaining > 0 {
                self.stage = .waiting(remaining)
            } else {
                source.cancel()
                self.timer = nil
                self.launchGame(wine: wine,
                                gamePath: gamePath,
                                workingDirectory: gameURL.deletingLastPathComponent(),
                                environment: runEnv,
                                token: token)
            }
        }
        timer = source
        source.resume()
    }

    private func launchGame(wine: URL,
                            gamePath: String,
                            workingDirectory: URL,
                            environment: [String: String],
                            token: Int) {
        guard generation == token else { return }
        stage = .launching
        log?("launching " + gamePath)

        let process = Process()
        process.executableURL = wine
        process.arguments = [gamePath]
        process.currentDirectoryURL = workingDirectory
        process.environment = environment

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
            let lines = text.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            DispatchQueue.main.async {
                for line in lines where !line.isEmpty {
                    self?.log?("game: " + line)
                }
            }
        }

        process.terminationHandler = { [weak self] finished in
            pipe.fileHandleForReading.readabilityHandler = nil
            DispatchQueue.main.async {
                guard let self, self.generation == token else { return }
                self.log?("game exited with status " + String(finished.terminationStatus))
                self.stage = .stopped
                self.startedAt = nil
                self.game = nil
                self.steam?.terminate()
                self.steam = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                    guard let self, case .stopped = self.stage else { return }
                    self.stage = .idle
                }
            }
        }

        do {
            try process.run()
            game = process
            startedAt = Date()
            stage = .running
            log?("game process started")
        } catch {
            stage = .failed("Could not start the game: " + error.localizedDescription)
            log?("launch failed: " + error.localizedDescription)
        }
    }

    func stop() {
        generation += 1
        timer?.cancel()
        timer = nil
        game?.terminate()
        steam?.terminate()
        game = nil
        steam = nil
        startedAt = nil
        stage = .stopped
        log?("stopped")
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self, case .stopped = self.stage else { return }
            self.stage = .idle
        }
    }
}
