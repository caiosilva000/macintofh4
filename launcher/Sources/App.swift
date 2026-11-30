import SwiftUI
import AppKit
import Combine

final class AppModel: ObservableObject {
    @Published var bottles: [Bottle] = []
    @Published var selection: String = ""
    @Published var apiKey: String = ""
    @Published var installed = false
    @Published var busy = false
    @Published var crossOver: URL?
    @Published var optionsShown = false
    @Published var checks: [Check] = []
    @Published var requestedTab: Tab? = nil

    let log = LogStore()
    let auth = SteamAuth()
    let runner = GameRunner()
    let settings = Settings()

    private var bag = Set<AnyCancellable>()

    init() {
        if CommandLine.arguments.contains("--detect") { self.detect() }
        auth.log = { [weak self] text in self?.log.log(text) }
        runner.log = { [weak self] text in self?.log.log(text) }
        settings.objectWillChange
            .sink { [weak self] _ in DispatchQueue.main.async { self?.objectWillChange.send() } }
            .store(in: &bag)
        crossOver = Installer.locateCrossOver()
    }

    var selectedBottle: Bottle? { bottles.first { $0.id == selection } }
    var season: Season { settings.season }

    func setSeason(_ season: Season) {
        withAnimation(.easeInOut(duration: 0.45)) { settings.season = season }
    }

    func refresh() {
        guard let cx = crossOver else {
            log.log("CrossOver not found in /Applications")
            runDiagnostics()
            return
        }
        bottles = Installer.bottles(crossOver: cx)
        if !bottles.contains(where: { $0.id == selection }) {
            selection = (bottles.first(where: { $0.hasGame }) ?? bottles.first)?.id ?? ""
        }
        updateInstalled()
        log.log("found " + String(bottles.count) + " bottle(s)")
    }

    func updateInstalled() {
        guard let cx = crossOver, let patches = Installer.locatePatches(), let bottle = selectedBottle else {
            installed = false
            runDiagnostics()
            return
        }
        installed = Installer(crossOver: cx, patches: patches).installed(bottle)
        runDiagnostics()
    }

    func runDiagnostics() {
        checks = Diagnostics.run(bottle: selectedBottle, crossOver: crossOver, installed: installed, settings: settings)
    }

    var worstState: Check.State {
        if checks.contains(where: { $0.state == .fail }) { return .fail }
        if checks.contains(where: { $0.state == .warn }) { return .warn }
        return .ok
    }

    func install() {
        guard !busy, let cx = crossOver, let bottle = selectedBottle else { return }
        guard let patches = Installer.locatePatches() else {
            log.log("patch files not found next to the app")
            return
        }
        busy = true
        log.log("installing patches into " + bottle.name)
        let installer = Installer(crossOver: cx, patches: patches)
        let env = settings.environment
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try installer.install(into: bottle, env: env) { [weak self] text in self?.log.log(text) }
                DispatchQueue.main.async {
                    self.busy = false
                    self.updateInstalled()
                }
            } catch {
                DispatchQueue.main.async {
                    self.busy = false
                    self.log.log("install failed: " + error.localizedDescription)
                }
            }
        }
    }

    func applyEnvironment() {
        guard let cx = crossOver, let bottle = selectedBottle, let patches = Installer.locatePatches() else { return }
        let installer = Installer(crossOver: cx, patches: patches)
        let env = settings.environment
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try installer.writeEnvironment(bottle: bottle, env: env) { [weak self] text in self?.log.log(text) }
            } catch {
                DispatchQueue.main.async { self.log.log(error.localizedDescription) }
            }
        }
    }

    func uninstall() {
        guard !busy, let cx = crossOver, let bottle = selectedBottle, let patches = Installer.locatePatches() else { return }
        busy = true
        let installer = Installer(crossOver: cx, patches: patches)
        DispatchQueue.global(qos: .userInitiated).async {
            let n = installer.uninstall(from: bottle) { [weak self] text in self?.log.log(text) }
            DispatchQueue.main.async {
                self.busy = false
                self.updateInstalled()
                self.log.log("restored " + String(n) + " file(s)")
            }
        }
    }

    func chooseBottle() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.message = "Select a CrossOver bottle (the folder containing drive_c)"
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let bottle = try Installer.bottle(at: url)
                if !bottles.contains(where: { $0.id == bottle.id }) { bottles.append(bottle) }
                selection = bottle.id
                updateInstalled()
            } catch {
                log.log(error.localizedDescription)
            }
        }
    }

    func play() {
        guard let cx = crossOver, let bottle = selectedBottle else { return }
        runner.play(bottle: bottle, crossOver: cx, env: settings.environment, delay: settings.launchDelay)
    }

    func copyReport() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(Diagnostics.report(checks), forType: .string)
        log.log("compatibility report copied")
    }

    var installPath: String? {
        guard let cx = crossOver, let patches = Installer.locatePatches() else { return nil }
        return Installer(crossOver: cx, patches: patches).engineDir.path
    }

    private func detect() {
        if let cx = Installer.locateCrossOver() {
            print("crossover: " + cx.path)
            for b in Installer.bottles(crossOver: cx) {
                print("bottle: " + b.name + " game=" + String(b.hasGame))
            }
        } else {
            print("crossover: not found")
        }
        print("patches: " + (Installer.locatePatches()?.path ?? "not found"))
        if let p = Installer.locatePatches() {
            for f in Patch.allCases {
                let url = p.appendingPathComponent(f.rawValue)
                print(f.rawValue + ": " + ((try? Installer.sha256(url)) ?? "missing"))
            }
        }
        exit(0)
    }
}

enum Tab: String, CaseIterable, Identifiable {
    case home, account, patches, check
    var id: String { rawValue }

    var icon: String {
        switch self {
        case .home: return "flag.checkered"
        case .account: return "person.fill"
        case .patches: return "wrench.and.screwdriver.fill"
        case .check: return "checkmark.shield.fill"
        }
    }

    var title: String {
        switch self {
        case .home: return "Drive"
        case .account: return "Account"
        case .patches: return "Patches"
        case .check: return "Status"
        }
    }
}

struct RailButton: View {
    let icon: String
    let label: String
    let selected: Bool
    let action: () -> Void
    @Local private var hover = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(selected ? Theme.text : (hover ? Theme.subtext : Theme.faint))
                Text(label).font(.system(size: 8.5, weight: .semibold)).tracking(0.4)
                    .foregroundStyle(selected ? Theme.accent : Theme.faint.opacity(hover ? 1 : 0.75))
            }
            .frame(width: 58, height: 46)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? Color.white.opacity(0.07) : (hover ? Color.white.opacity(0.035) : .clear))
            )
            .overlay(alignment: .leading) {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(selected ? Theme.accent : .clear)
                    .frame(width: 2.5, height: 20)
                    .offset(x: -7)
            }
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}

struct Rail: View {
    @EnvironmentObject var model: AppModel
    @Binding var tab: Tab

    var body: some View {
        VStack(spacing: 8) {
            Mark()
                .frame(width: 34, height: 34)
                .padding(.top, 26)
                .padding(.bottom, 14)

            ForEach(Tab.allCases) { item in
                RailButton(icon: item.icon, label: item.title, selected: tab == item) {
                    withAnimation(.easeInOut(duration: 0.18)) { tab = item }
                }
            }

            Spacer()

            RailButton(icon: "gearshape.fill", label: "Setup", selected: false) {
                model.optionsShown = true
            }
            Text("1.1").font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .foregroundStyle(Theme.faint.opacity(0.6))
                .padding(.bottom, 14)
        }
        .frame(width: 74)
        .frame(maxHeight: .infinity)
        .background(Color.black.opacity(0.22))
    }
}

struct Mark: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.16, green: 0.10, blue: 0.20), Color(red: 0.08, green: 0.05, blue: 0.09)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10))
            Circle()
                .fill(Theme.accentGradient)
                .frame(width: 15, height: 15)
                .blur(radius: 5)
                .offset(y: 2)
            Text("4")
                .font(.system(size: 17, weight: .black, design: .rounded))
                .italic()
                .foregroundStyle(.white)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var model: AppModel
    @Local private var tab: Tab = .home
    @Local private var booting = true

    var body: some View {
        ZStack {
            HStack(spacing: 0) {
                Rail(tab: $tab)
                Rectangle().fill(Theme.stroke).frame(width: 1)
                Group {
                    switch tab {
                    case .home: HomeView()
                    case .account: AccountView()
                    case .patches: PatchesView()
                    case .check: StatusView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if booting {
                SplashView(season: model.season)
                    .transition(.opacity)
                    .zIndex(2)
            }

            if model.runner.stage != .idle {
                LaunchOverlay().zIndex(3)
            }
        }
        .frame(width: 1060, height: 720)
        .background(Theme.bg)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $model.optionsShown) {
            OptionsView(settings: model.settings, model: model)
        }
        .onChange(of: model.requestedTab) { newValue in
            guard let newValue else { return }
            withAnimation(.easeInOut(duration: 0.18)) { tab = newValue }
            model.requestedTab = nil
        }
        .onAppear {
            model.refresh()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                withAnimation(.easeInOut(duration: 0.5)) { booting = false }
            }
        }
    }
}

@main
struct MacintoFH4App: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(model)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .commands { CommandGroup(replacing: .newItem) {} }
    }
}
