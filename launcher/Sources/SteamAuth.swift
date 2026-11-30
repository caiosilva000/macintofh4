import Foundation
import Network
import AppKit

final class SteamAuth: ObservableObject {
    enum Phase: Equatable {
        case idle
        case waiting
        case verifying
        case signedIn
        case failed(String)
    }

    @Published var phase: Phase = .idle
    @Published var steamID: String = ""
    @Published var playerName: String = ""
    @Published var ownsGame: Bool? = nil
    @Published var hint: String = ""

    private var listener: NWListener?
    private var port: UInt16 = 0
    private var apiKey: String = ""
    var signedIn: Bool { phase == .signedIn }
    var log: ((String) -> Void)?

    func signIn(apiKey: String) {
        self.apiKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        phase = .waiting
        hint = ""
        do {
            let l = try NWListener(using: .tcp, on: .any)
            listener = l
            l.newConnectionHandler = { [weak self] conn in self?.handle(conn) }
            l.stateUpdateHandler = { [weak self] state in
                guard let self else { return }
                switch state {
                case .ready:
                    guard let raw = l.port?.rawValue else { return }
                    DispatchQueue.main.async {
                        self.port = raw
                        self.openBrowser()
                    }
                case .failed(let err):
                    DispatchQueue.main.async {
                        self.phase = .failed("Local callback failed: " + err.localizedDescription)
                    }
                default:
                    break
                }
            }
            l.start(queue: .global(qos: .userInitiated))
        } catch {
            phase = .failed("Could not listen on 127.0.0.1: " + error.localizedDescription)
        }
    }

    func signOut() {
        stopListener()
        phase = .idle
        steamID = ""
        playerName = ""
        ownsGame = nil
        hint = ""
    }

    // MARK: - Local callback

    private func openBrowser() {
        let realm = "http://127.0.0.1:" + String(port)
        var comps = URLComponents(string: "https://steamcommunity.com/openid/login")!
        comps.queryItems = [
            URLQueryItem(name: "openid.ns", value: "http://specs.openid.net/auth/2.0"),
            URLQueryItem(name: "openid.mode", value: "checkid_setup"),
            URLQueryItem(name: "openid.return_to", value: realm + "/openid/callback"),
            URLQueryItem(name: "openid.realm", value: realm),
            URLQueryItem(name: "openid.identity", value: "http://specs.openid.net/auth/2.0/identifier_select"),
            URLQueryItem(name: "openid.claimed_id", value: "http://specs.openid.net/auth/2.0/identifier_select")
        ]
        guard let url = comps.url else { return }
        log?("opening Steam sign-in in your browser")
        NSWorkspace.shared.open(url)
    }

    private func handle(_ conn: NWConnection) {
        conn.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            if case .ready = state {
                conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, _, _ in
                    guard let data, let text = String(data: data, encoding: .utf8) else {
                        conn.cancel()
                        return
                    }
                    self.respond(conn)
                    self.parseRequest(text)
                }
            } else if case .failed = state {
                conn.cancel()
            }
        }
        conn.start(queue: .global(qos: .userInitiated))
    }

    private func respond(_ conn: NWConnection) {
        let html = "<html><head><meta charset=\"utf-8\"><title>MacintoFH4</title></head>"
            + "<body style=\"font-family:-apple-system;background:#111;color:#eee;padding:48px\">"
            + "<h2>Signed in.</h2><p>You can close this tab and return to MacintoFH4.</p></body></html>"
        let body = html.data(using: .utf8) ?? Data()
        var head = "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\n"
        head += "Content-Length: " + String(body.count) + "\r\nConnection: close\r\n\r\n"
        var out = head.data(using: .utf8) ?? Data()
        out.append(body)
        conn.send(content: out, completion: .contentProcessed { _ in conn.cancel() })
    }

    private func parseRequest(_ text: String) {
        guard let line = text.components(separatedBy: "\r\n").first else { return }
        let parts = line.components(separatedBy: " ")
        guard parts.count >= 2 else { return }
        let target = parts[1]
        guard let qIndex = target.firstIndex(of: "?") else { return }
        let query = String(target[target.index(after: qIndex)...])
        var params: [String: String] = [:]
        for pair in query.components(separatedBy: "&") {
            let kv = pair.components(separatedBy: "=")
            if kv.count == 2,
               let k = kv[0].removingPercentEncoding,
               let v = kv[1].removingPercentEncoding {
                params[k] = v
            }
        }
        stopListener()
        DispatchQueue.main.async { self.phase = .verifying }
        verify(params)
    }

    private func stopListener() {
        listener?.cancel()
        listener = nil
    }

    // MARK: - OpenID verification

    private func verify(_ params: [String: String]) {
        guard params["openid.mode"] == "id_res" else {
            DispatchQueue.main.async { self.phase = .failed("Steam did not return a sign-in response.") }
            return
        }
        var items: [URLQueryItem] = []
        for (k, v) in params where k.hasPrefix("openid.") && k != "openid.mode" {
            items.append(URLQueryItem(name: k, value: v))
        }
        items.append(URLQueryItem(name: "openid.mode", value: "check_authentication"))

        var body = items.map { item -> String in
            let k = item.name.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? item.name
            let v = (item.value ?? "").addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
            return k + "=" + v
        }.joined(separator: "&")

        var req = URLRequest(url: URL(string: "https://steamcommunity.com/openid/login")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = body.data(using: .utf8)
        body = ""

        URLSession.shared.dataTask(with: req) { [weak self] data, _, error in
            guard let self else { return }
            if let error {
                DispatchQueue.main.async { self.phase = .failed("Verification failed: " + error.localizedDescription) }
                return
            }
            let text = String(data: data ?? Data(), encoding: .utf8) ?? ""
            guard text.contains("is_valid:true") else {
                DispatchQueue.main.async { self.phase = .failed("Steam rejected the sign-in response.") }
                return
            }
            let claimed = params["openid.claimed_id"] ?? ""
            let id = claimed.components(separatedBy: "/").last ?? ""
            guard id.count > 10 else {
                DispatchQueue.main.async { self.phase = .failed("Steam returned an unexpected account id.") }
                return
            }
            self.log?("Steam id " + id + " verified")
            DispatchQueue.main.async {
                self.steamID = id
                self.phase = .signedIn
            }
            self.checkOwnership(steamID: id)
        }.resume()
    }

    // MARK: - Ownership

    private func checkOwnership(steamID: String) {
        if !apiKey.isEmpty {
            let url = "https://api.steampowered.com/IPlayerService/GetOwnedGames/v1/?key="
                + apiKey + "&steamid=" + steamID + "&include_appinfo=0&include_played_free_games=1"
            URLSession.shared.dataTask(with: URL(string: url)!) { [weak self] data, _, _ in
                guard let self else { return }
                var owns: Bool? = nil
                if let data,
                   let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let response = obj["response"] as? [String: Any],
                   let games = response["games"] as? [[String: Any]] {
                    owns = games.contains { ($0["appid"] as? Int) == 1293830 }
                }
                DispatchQueue.main.async {
                    self.ownsGame = owns
                    self.hint = owns == false ? "This account does not own Forza Horizon 4 (1293830)." : ""
                    if owns == nil { self.hint = "Could not read your game list; check the API key." }
                }
            }.resume()
            return
        }

        let url = "https://steamcommunity.com/profiles/" + steamID + "/games?tab=all&xml=1"
        URLSession.shared.dataTask(with: URL(string: url)!) { [weak self] data, _, _ in
            guard let self else { return }
            let text = String(data: data ?? Data(), encoding: .utf8) ?? ""
            let owns = text.contains("<appID>1293830</appID>")
            let name = Self.name(from: text)
            DispatchQueue.main.async {
                self.ownsGame = owns
                if !name.isEmpty { self.playerName = name }
                if !owns {
                    self.hint = "Forza Horizon 4 was not found in your public library. Make your profile game details public, or paste a Steam Web API key."
                }
            }
        }.resume()
    }

    private static func name(from xml: String) -> String {
        guard let start = xml.range(of: "<steamID><![CDATA[") else { return "" }
        guard let end = xml.range(of: "]]></steamID>", range: start.upperBound..<xml.endIndex) else { return "" }
        return String(xml[start.upperBound..<end.lowerBound])
    }
}
