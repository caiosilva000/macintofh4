import SwiftUI
import AppKit

// MARK: - Shared bits

struct PageHead: View {
    let title: String
    let subtitle: String
    var trailing: AnyView? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.system(size: 24, weight: .bold)).foregroundStyle(Theme.text)
                Text(subtitle).font(.system(size: 12)).foregroundStyle(Theme.subtext)
            }
            Spacer()
            if let trailing { trailing }
        }
    }
}

struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 9, weight: .bold))
            .tracking(1.5)
            .foregroundStyle(Theme.faint)
    }
}

struct StateDot: View {
    let state: Check.State
    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 6, height: 6)
            .shadow(color: color.opacity(0.7), radius: 4)
    }

    var color: Color {
        switch state {
        case .ok: return Theme.green
        case .warn: return Theme.amber
        case .fail: return Theme.accent2
        }
    }
}

struct PlayGlyph: View {
    var body: some View {
        Image(systemName: "triangles.fill")
            .font(.system(size: 11, weight: .black))
            .rotationEffect(.degrees(90))
    }
}

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject var model: AppModel
    @Local private var consoleOpen = true

    private enum Step {
        case crossover, bottle, account, patches, play, running
    }

    private var step: Step {
        if model.runner.running { return .running }
        if model.crossOver == nil { return .crossover }
        if model.selection.isEmpty { return .bottle }
        if !model.auth.signedIn { return .account }
        if !model.installed { return .patches }
        return .play
    }

    var body: some View {
        VStack(spacing: 0) {
            hero
            strip
            bottom
        }
    }

    private var hero: some View {
        ZStack(alignment: .bottom) {
            HorizonArt(season: model.season)
                .id(model.season)
                .transition(.opacity)

            VStack {
                HStack(spacing: 8) {
                    Spacer()
                    if model.crossOver != nil {
                        Chip(text: "CROSSOVER READY", color: Theme.green, icon: "checkmark")
                    } else {
                        Link(destination: URL(string: "https://www.codeweavers.com/crossover/download")!) {
                            Chip(text: "CROSSOVER MISSING", color: Theme.amber, icon: "exclamationmark")
                        }.buttonStyle(.plain)
                    }
                    Chip(text: model.season.title.uppercased(), color: Theme.accent, icon: model.season.icon)
                }
                .padding(.top, 26)
                .padding(.trailing, 22)
                Spacer()
            }

            HStack(alignment: .bottom, spacing: 18) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("THE FESTIVAL IS LIVE")
                        .font(.system(size: 9.5, weight: .heavy)).tracking(3.4)
                        .foregroundStyle(Theme.accent)
                    Text("MACINTOFH4")
                        .font(.system(size: 48, weight: .black, design: .rounded))
                        .tracking(0.2)
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.6), radius: 20, y: 6)
                    Text("Forza Horizon 4 · Apple Silicon · CrossOver + D3DMetal")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                }
                Spacer(minLength: 12)
                VStack(alignment: .trailing, spacing: 12) {
                    seasonPicker
                    playButton
                }
            }
            .padding(.horizontal, 26)
            .padding(.bottom, 22)
        }
        .frame(height: 380)
        .overlay(alignment: .bottom) {
            LinearGradient(colors: [.clear, Theme.bg], startPoint: .top, endPoint: .bottom)
                .frame(height: 46)
                .allowsHitTesting(false)
        }
    }

    private var seasonPicker: some View {
        HStack(spacing: 4) {
            ForEach(Season.allCases) { season in
                Button(action: { model.setSeason(season) }) {
                    Image(systemName: season.icon)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(model.season == season ? .white : .white.opacity(0.5))
                        .frame(width: 24, height: 24)
                        .background(
                            model.season == season
                            ? AnyShapeStyle(Theme.accent)
                            : AnyShapeStyle(Color.black.opacity(0.3)),
                            in: Circle()
                        )
                }
                .buttonStyle(.plain)
                .help(season.title)
            }
        }
        .padding(4)
        .background(Color.black.opacity(0.3), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.10)))
    }

    private var playLabel: String {
        switch step {
        case .crossover: return "GET CROSSOVER"
        case .bottle: return "CHOOSE BOTTLE"
        case .account: return "SIGN IN"
        case .patches: return "INSTALL PATCHES"
        case .play: return "PLAY"
        case .running: return "RUNNING"
        }
    }

    private var playCaption: String {
        switch step {
        case .crossover: return "CrossOver 26.3 · GPTK 4"
        case .bottle: return "Pick the folder with drive_c"
        case .account: return "Verify Steam ownership"
        case .patches: return "Copy the two libraries"
        case .play, .running: return "Forza Horizon 4"
        }
    }

    private var playButton: some View {
        Button(action: activate) {
            HStack(spacing: 12) {
                PlayGlyph()
                    .frame(width: 34, height: 34)
                    .background(Color.black.opacity(0.22), in: Circle())
                VStack(alignment: .leading, spacing: 0) {
                    Text(playLabel)
                        .font(.system(size: 14, weight: .heavy)).tracking(1.5)
                    Text(playCaption)
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.72))
                }
                Image(systemName: "arrow.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.75))
                    .padding(.leading, 4)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .frame(height: 54)
            .background(Theme.accentGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.26), lineWidth: 1)
            )
            .shadow(color: Theme.accent.opacity(0.42), radius: 22, y: 8)
        }
        .buttonStyle(.plain)
        .disabled(model.runner.stage != .idle)
        .opacity(model.runner.stage != .idle ? 0.5 : 1)
    }

    private func activate() {
        switch step {
        case .crossover:
            if let url = URL(string: "https://www.codeweavers.com/crossover/download") {
                NSWorkspace.shared.open(url)
            }
        case .bottle:
            model.chooseBottle()
        case .account:
            model.requestedTab = .account
        case .patches:
            model.requestedTab = .patches
        case .play, .running:
            model.play()
        }
    }

    private var strip: some View {
        HStack(spacing: 0) {
            stripItem(
                label: "STEAM",
                value: model.auth.signedIn ? (model.auth.playerName.isEmpty ? "Signed in" : model.auth.playerName) : "Not signed in",
                detail: model.auth.signedIn
                    ? (model.auth.ownsGame == true ? "Owns Forza Horizon 4" : (model.auth.ownsGame == false ? "Game not in library" : "Checking library"))
                    : "Sign in to verify ownership",
                state: model.auth.signedIn ? (model.auth.ownsGame == false ? .warn : .ok) : .warn,
                action: model.auth.signedIn ? "Sign out" : "Sign in"
            ) {
                if model.auth.signedIn { model.auth.signOut() } else { model.auth.signIn(apiKey: model.apiKey) }
            }

            divider

            stripItem(
                label: "PATCHES",
                value: model.installed ? "Installed" : "Not installed",
                detail: model.selectedBottle.map { $0.name } ?? "No bottle selected",
                state: model.installed ? .ok : .warn,
                action: model.installed ? "Remove" : "Install"
            ) {
                if model.installed { model.uninstall() } else { model.install() }
            }

            divider

            stripItem(
                label: "COMPATIBILITY",
                value: statusLabel,
                detail: firstIssue,
                state: model.worstState,
                action: "Copy"
            ) {
                model.copyReport()
            }
        }
        .frame(height: 86)
        .background(Color.black.opacity(0.18))
        .overlay(alignment: .top) { Rectangle().fill(Theme.stroke).frame(height: 1) }
    }

    private var divider: some View {
        Rectangle().fill(Theme.stroke).frame(width: 1).padding(.vertical, 18)
    }

    private func stripItem(label: String,
                           value: String,
                           detail: String,
                           state: Check.State,
                           action: String,
                           run: @escaping () -> Void) -> some View {
        HStack(alignment: .center, spacing: 12) {
            StateDot(state: state)
            VStack(alignment: .leading, spacing: 3) {
                SectionLabel(text: label)
                Text(value).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.text).lineLimit(1)
                Text(detail).font(.system(size: 10)).foregroundStyle(Theme.faint).lineLimit(1)
            }
            Spacer(minLength: 8)
            Button(action: run) {
                Text(action).font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(Theme.subtext)
                    .padding(.horizontal, 10)
                    .frame(height: 24)
                    .background(Color.white.opacity(0.05), in: Capsule())
                    .overlay(Capsule().strokeBorder(Theme.stroke))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity)
    }

    private var statusLabel: String {
        switch model.worstState {
        case .ok: return "Ready to play"
        case .warn: return "Needs attention"
        case .fail: return "Blocked"
        }
    }

    private var firstIssue: String {
        if let first = model.checks.first(where: { $0.state == .fail }) { return first.name }
        if let first = model.checks.first(where: { $0.state == .warn }) { return first.name }
        return "All checks passed"
    }

    private var bottom: some View {
        HStack(spacing: 0) {
            console
            Rectangle().fill(Theme.stroke).frame(width: 1)
            firstRun
        }
        .frame(maxHeight: .infinity)
    }

    private var console: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(Theme.faint)
                    .rotationEffect(.degrees(consoleOpen ? 90 : 0))
                Text("CONSOLE").font(.system(size: 9, weight: .bold)).tracking(1.5).foregroundStyle(Theme.faint)
                Text(String(model.log.lines.count) + " lines")
                    .font(.system(size: 9, design: .monospaced)).foregroundStyle(Theme.faint.opacity(0.55))
                Spacer()
                Button("Clear") { model.log.clear() }.buttonStyle(GhostButtonStyle())
            }
            .padding(.horizontal, 18)
            .frame(height: 42)
            .contentShape(Rectangle())
            .onTapGesture { withAnimation(.easeInOut(duration: 0.2)) { consoleOpen.toggle() } }

            if consoleOpen {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 2) {
                            ForEach(Array(model.log.lines.enumerated()), id: \.offset) { item in
                                Text(item.element)
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundStyle(Theme.faint)
                                    .textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            Color.clear.frame(height: 1).id("bottom")
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 12)
                    }
                    .onChange(of: model.log.lines.count) { _ in proxy.scrollTo("bottom", anchor: .bottom) }
                }
                .frame(maxHeight: .infinity)
            } else {
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.16))
    }

    private var firstRun: some View {
        VStack(alignment: .leading, spacing: 13) {
            SectionLabel(text: "First run")
            stepRow(1, "Sign in with Steam", done: model.auth.signedIn)
            stepRow(2, "Install the patches", done: model.installed)
            stepRow(3, "Press play", done: model.runner.running)

            Spacer(minLength: 6)

            VStack(alignment: .leading, spacing: 4) {
                SectionLabel(text: "Bottle")
                Text(model.selectedBottle.map { $0.name } ?? "None selected")
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(Theme.subtext)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            VStack(alignment: .leading, spacing: 4) {
                SectionLabel(text: "Engine")
                Text(model.installPath.map { ($0 as NSString).lastPathComponent } ?? "CrossOver not found")
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(Theme.subtext)
                    .lineLimit(1)
            }
        }
        .padding(18)
        .frame(width: 300, alignment: .leading)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func stepRow(_ number: Int, _ text: String, done: Bool) -> some View {
        HStack(spacing: 9) {
            ZStack {
                Circle()
                    .fill(done ? Theme.green.opacity(0.16) : Color.white.opacity(0.05))
                    .frame(width: 18, height: 18)
                if done {
                    Image(systemName: "checkmark").font(.system(size: 8, weight: .bold)).foregroundStyle(Theme.green)
                } else {
                    Text(String(number)).font(.system(size: 8.5, weight: .bold)).foregroundStyle(Theme.faint)
                }
            }
            Text(text).font(.system(size: 11)).foregroundStyle(done ? Theme.subtext : Theme.text)
            Spacer()
        }
    }
}
// MARK: - Account

struct AccountView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            PageHead(title: "Steam account",
                     subtitle: "Ownership is verified against your public Steam library.")
            card
            Spacer()
        }
        .padding(26)
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(Theme.accentGradient).frame(width: 52, height: 52)
                    Text(initials).font(.system(size: 19, weight: .bold)).foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(model.auth.signedIn ? (model.auth.playerName.isEmpty ? "Signed in" : model.auth.playerName) : "Not signed in")
                        .font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.text)
                    Text(model.auth.signedIn ? model.auth.steamID : "Steam OpenID · no password shared")
                        .font(.system(size: 10.5, design: .monospaced)).foregroundStyle(Theme.faint)
                }
                Spacer()
                if model.auth.signedIn, let owns = model.auth.ownsGame {
                    Chip(text: owns ? "OWNS FH4" : "NOT IN LIBRARY",
                         color: owns ? Theme.green : Theme.amber,
                         icon: owns ? "checkmark" : "exclamationmark")
                }
            }

            Divider().overlay(Theme.stroke)

            if model.auth.signedIn {
                VStack(alignment: .leading, spacing: 10) {
                    row("App ID", "1293830")
                    row("Ownership", model.auth.ownsGame.map { $0 ? "confirmed" : "not found" } ?? "checking")
                    row("Profile", "steamcommunity.com/profiles/" + model.auth.steamID)
                    if !model.auth.hint.isEmpty {
                        Text(model.auth.hint).font(.system(size: 11)).foregroundStyle(Theme.amber)
                    }
                }
                HStack {
                    Button("Sign out") { model.auth.signOut() }.buttonStyle(GhostButtonStyle())
                    Spacer()
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Sign in through Steam to confirm the account owns Forza Horizon 4. The launcher only stores your SteamID and display name locally.")
                        .font(.system(size: 12)).foregroundStyle(Theme.subtext)
                        .fixedSize(horizontal: false, vertical: true)
                    TextField("Steam Web API key (optional, for private libraries)", text: $model.apiKey)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11.5))
                        .padding(.horizontal, 10)
                        .frame(height: 32)
                        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.stroke))
                        .tint(Theme.accent)
                    HStack(spacing: 10) {
                        Button(action: { model.auth.signIn(apiKey: model.apiKey) }) {
                            Label("Sign in with Steam", systemImage: "arrow.up.right")
                        }
                        .buttonStyle(GradientButtonStyle(height: 36))
                        if model.auth.phase == .waiting || model.auth.phase == .verifying {
                            ProgressView().controlSize(.small)
                            Text(model.auth.phase == .waiting ? "Waiting for the browser…" : "Verifying…")
                                .font(.system(size: 11)).foregroundStyle(Theme.subtext)
                        }
                    }
                    if case .failed(let message) = model.auth.phase {
                        Text(message).font(.system(size: 11)).foregroundStyle(Theme.accent2)
                    }
                }
            }
        }
        .padding(22)
        .background(Color.white.opacity(0.025), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.stroke))
    }

    private func row(_ key: String, _ value: String) -> some View {
        HStack {
            Text(key).font(.system(size: 11.5)).foregroundStyle(Theme.faint).frame(width: 90, alignment: .leading)
            Text(value).font(.system(size: 11.5, design: .monospaced)).foregroundStyle(Theme.subtext)
                .textSelection(.enabled)
            Spacer()
        }
    }

    private var initials: String {
        let letters = model.auth.playerName.prefix(2)
        return letters.isEmpty ? "FH" : String(letters).uppercased()
    }
}

// MARK: - Patches

struct PatchesView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            PageHead(title: "Patches",
                     subtitle: "Two libraries carry the launch fix. Install copies them into the engine and the bottle.",
                     trailing: AnyView(
                        Chip(text: model.installed ? "INSTALLED" : "NOT INSTALLED",
                             color: model.installed ? Theme.green : Theme.faint,
                             icon: model.installed ? "checkmark" : nil)
                     ))

            bottleCard
            filesCard
            envCard
            Spacer(minLength: 0)
        }
        .padding(26)
    }

    private var bottleCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(text: "Bottle")
            HStack(spacing: 10) {
                if model.bottles.isEmpty {
                    Text(model.crossOver == nil ? "CrossOver was not found in /Applications." : "No bottles found in CrossOver.")
                        .font(.system(size: 12)).foregroundStyle(Theme.faint)
                } else {
                    Picker("", selection: $model.selection) {
                        ForEach(model.bottles) { bottle in
                            Text(bottle.name + (bottle.hasGame ? "  ·  Forza Horizon 4" : "")).tag(bottle.id)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(width: 300)
                    .onChange(of: model.selection) { _ in model.updateInstalled() }
                }
                Spacer()
                Button("Choose folder…") { model.chooseBottle() }.buttonStyle(GhostButtonStyle())
            }
        }
    }

    private var filesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: "Files")
            row("kernelbase.dll", "engine", "launch fix for the UWP runtime check")
            row("d3d12.dll", "engine", "shim that speaks to D3DMetal")
            row("kernelbase.dll", "bottle", "same library inside drive_c")
            row("d3d12.dll", "bottle", "same library inside drive_c")
            Divider().overlay(Theme.stroke).padding(.vertical, 2)
            HStack(spacing: 10) {
                Button(action: { model.install() }) {
                    Text(model.busy ? "Working…" : (model.installed ? "Reinstall" : "Install"))
                }
                .buttonStyle(GradientButtonStyle(height: 36))
                .disabled(model.busy || model.selection.isEmpty || model.crossOver == nil)

                Button("Remove") { model.uninstall() }
                    .buttonStyle(GhostButtonStyle())
                    .disabled(!model.installed || model.busy)

                Spacer()

                if model.busy { ProgressView().controlSize(.small) }
                Button("Apply environment") { model.applyEnvironment() }.buttonStyle(GhostButtonStyle())
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.025), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.stroke))
    }

    private func row(_ name: String, _ target: String, _ note: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: model.installed ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 10))
                .foregroundStyle(model.installed ? Theme.green : Theme.faint.opacity(0.6))
            Text(name).font(.system(size: 11.5, design: .monospaced)).foregroundStyle(Theme.text)
                .frame(width: 110, alignment: .leading)
            Text(target).font(.system(size: 9.5, weight: .semibold)).tracking(0.8)
                .foregroundStyle(Theme.faint).frame(width: 52, alignment: .leading)
            Text(note).font(.system(size: 10.5)).foregroundStyle(Theme.faint)
            Spacer()
        }
    }

    private var envCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionLabel(text: "Environment")
                Spacer()
                Text(model.settings.backend.title)
                    .font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.faint)
            }
            ForEach(model.settings.environment.sorted(by: { $0.key < $1.key }), id: \.key) { pair in
                HStack(spacing: 10) {
                    Text(pair.key)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Theme.subtext)
                        .frame(width: 300, alignment: .leading)
                    Text(pair.value)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Theme.accent)
                    Spacer()
                }
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.025), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.stroke))
    }
}

// MARK: - Status

struct StatusView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            PageHead(title: "Status",
                     subtitle: "What this Mac and bottle provide right now.",
                     trailing: AnyView(Button("Copy report") { model.copyReport() }.buttonStyle(GhostButtonStyle())))
            VStack(spacing: 0) {
                ForEach(Array(model.checks.enumerated()), id: \.element.id) { index, check in
                    HStack(alignment: .top, spacing: 12) {
                        StateDot(state: check.state).padding(.top, 6)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(check.name).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Theme.text)
                            Text(check.detail).font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(Theme.faint)
                                .textSelection(.enabled)
                        }
                        Spacer()
                        Text(check.state.rawValue.uppercased())
                            .font(.system(size: 9, weight: .bold)).tracking(1)
                            .foregroundStyle(color(check.state))
                    }
                    .padding(.vertical, 12)
                    if index < model.checks.count - 1 {
                        Rectangle().fill(Theme.stroke).frame(height: 1)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 4)
            .background(Color.white.opacity(0.025), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.stroke))

            Text("Known limits: Forza Horizon 4 needs an Apple Silicon Mac, macOS 13 or newer, CrossOver 26.3 with GPTK 4, and a bottle that already ran the game once so D3DMetal is registered. Intel Macs and CrossOver 25 are untested.")
                .font(.system(size: 11)).foregroundStyle(Theme.faint)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(26)
    }

    private func color(_ state: Check.State) -> Color {
        switch state {
        case .ok: return Theme.green
        case .warn: return Theme.amber
        case .fail: return Theme.accent2
        }
    }
}

// MARK: - Splash

struct SplashView: View {
    let season: Season
    @Local private var progress: CGFloat = 0
    @Local private var shown = false

    var body: some View {
        ZStack {
            Theme.bg
            HorizonArt(season: season)
                .opacity(0.42)
                .scaleEffect(1.04)
                .blur(radius: 1)
            LinearGradient(colors: [Theme.bg.opacity(0.55), Theme.bg.opacity(0.96)],
                           startPoint: .top, endPoint: .bottom)

            VStack(spacing: 18) {
                Text("MACINTOFH4")
                    .font(.system(size: 44, weight: .black, design: .rounded))
                    .tracking(2.4)
                    .foregroundStyle(LinearGradient(colors: [.white, Theme.accent], startPoint: .top, endPoint: .bottom))
                    .shadow(color: Theme.accent.opacity(0.5), radius: 26, y: 8)
                    .opacity(shown ? 1 : 0)
                    .scaleEffect(shown ? 1 : 0.96)
                    .blur(radius: shown ? 0 : 8)

                Text("FORZA HORIZON 4   ·   APPLE SILICON")
                    .font(.system(size: 9.5, weight: .semibold)).tracking(3.4)
                    .foregroundStyle(.white.opacity(0.5))
                    .opacity(shown ? 1 : 0)

                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.07)).frame(width: 220, height: 2)
                    Capsule().fill(Theme.accentGradient).frame(width: 220 * progress, height: 2)
                }
                .padding(.top, 12)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.7)) { shown = true }
            withAnimation(.easeInOut(duration: 1.4)) { progress = 1 }
        }
    }
}

// MARK: - Launch overlay

struct LaunchOverlay: View {
    @EnvironmentObject var model: AppModel
    @Local private var spin = false

    private var steps: [(String, Bool)] {
        let stage = model.runner.stage
        let steamDone = stage == .waiting || stage == .game
        let gameDone = stage == .game
        return [("Starting Steam", steamDone),
                ("Waiting for the Steam client", steamDone),
                ("Launching Forza Horizon 4", gameDone)]
    }

    private var title: String {
        switch model.runner.stage {
        case .steam: return "Starting Steam"
        case .waiting: return "Waiting for Steam"
        case .game: return "Game is running"
        case .failed(let message): return message
        default: return "Preparing"
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().stroke(Color.white.opacity(0.08), lineWidth: 2).frame(width: 44, height: 44)
                        Circle().trim(from: 0, to: 0.3)
                            .stroke(Theme.accentGradient, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            .frame(width: 44, height: 44)
                            .rotationEffect(.degrees(spin ? 360 : 0))
                        Image(systemName: "flag.checkered")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.accent)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.text)
                        Text(model.selectedBottle?.name ?? "")
                            .font(.system(size: 10, design: .monospaced)).foregroundStyle(Theme.faint)
                    }
                    Spacer()
                }

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { _, step in
                        HStack(spacing: 8) {
                            Image(systemName: step.1 ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 9))
                                .foregroundStyle(step.1 ? Theme.green : Theme.faint.opacity(0.6))
                            Text(step.0).font(.system(size: 11))
                                .foregroundStyle(step.1 ? Theme.subtext : Theme.faint)
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.03), in: RoundedRectangle(cornerRadius: 10))

                HStack {
                    Text("Steam warm-up · " + String(Int(model.settings.launchDelay)) + "s")
                        .font(.system(size: 10)).foregroundStyle(Theme.faint)
                    Spacer()
                    Button("Cancel") { model.runner.stop() }.buttonStyle(GhostButtonStyle())
                }
            }
            .padding(22)
            .frame(width: 380)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.panel)
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.stroke))
            )
            .shadow(color: .black.opacity(0.55), radius: 46, y: 22)
        }
        .transition(.opacity)
        .onAppear {
            withAnimation(.linear(duration: 1.1).repeatForever(autoreverses: false)) { spin = true }
        }
    }
}

// MARK: - Options

struct OptionsView: View {
    @ObservedObject var settings: Settings
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Setup").font(.system(size: 20, weight: .bold)).foregroundStyle(Theme.text)
                    Text("Season, graphics and the launch fixes.")
                        .font(.system(size: 11)).foregroundStyle(Theme.subtext)
                }
                Spacer()
                Button("Done") { dismiss() }.buttonStyle(GhostButtonStyle())
            }

            section("Festival season") {
                HStack(spacing: 8) {
                    ForEach(Season.allCases) { season in
                        Button(action: { settings.season = season }) {
                            VStack(spacing: 6) {
                                Image(systemName: season.icon).font(.system(size: 13, weight: .semibold))
                                Text(season.title).font(.system(size: 10, weight: .semibold))
                            }
                            .frame(width: 76, height: 52)
                            .background(
                                settings.season == season
                                ? AnyShapeStyle(Theme.accent.opacity(0.16))
                                : AnyShapeStyle(Color.white.opacity(0.04)),
                                in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .strokeBorder(settings.season == season ? Theme.accent.opacity(0.55) : Theme.stroke)
                            )
                            .foregroundStyle(settings.season == season ? Theme.text : Theme.subtext)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            section("Graphics") {
                Picker("", selection: $settings.backend) {
                    ForEach(Settings.Backend.allCases) { backend in
                        Text(backend.title).tag(backend)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .frame(width: 340)
            }

            section("Launch") {
                HStack(spacing: 12) {
                    Text("Steam warm-up").font(.system(size: 11.5)).foregroundStyle(Theme.subtext)
                    Slider(value: $settings.launchDelay, in: 5...60, step: 1).frame(width: 200)
                    Text(String(Int(settings.launchDelay)) + "s")
                        .font(.system(size: 10.5, design: .monospaced)).foregroundStyle(Theme.faint)
                }
            }

            section("Fixes") {
                VStack(alignment: .leading, spacing: 9) {
                    toggle("Input stride fix", $settings.fixStride)
                    toggle("World entry bypass", $settings.fixWorldEntry)
                    toggle("Aligned heap repair", $settings.fixHeap)
                    toggle("Drift zone bypass", $settings.fixDrift)
                }
            }

            HStack(spacing: 10) {
                Button("Apply to bottle") { model.applyEnvironment() }.buttonStyle(GhostButtonStyle())
                Spacer()
                Button("Reset defaults") { settings.reset() }.buttonStyle(GhostButtonStyle())
            }
        }
        .padding(24)
        .frame(width: 500)
        .background(Theme.bg)
        .preferredColorScheme(.dark)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .bold)).tracking(1.5)
                .foregroundStyle(Theme.faint)
            content()
        }
    }

    private func toggle(_ title: String, _ value: Binding<Bool>) -> some View {
        Toggle(title, isOn: value)
            .toggleStyle(.switch)
            .font(.system(size: 11.5))
            .foregroundStyle(Theme.subtext)
            .tint(Theme.accent)
    }
}

