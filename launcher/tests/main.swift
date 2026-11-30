import Foundation

var failures = 0
var checks = 0

func check(_ condition: Bool, _ label: String) {
    checks += 1
    if condition {
        FileHandle.standardOutput.write(Data("ok   ".utf8))
    } else {
        failures += 1
        FileHandle.standardOutput.write(Data("FAIL ".utf8))
    }
    FileHandle.standardOutput.write(Data((label + "\n").utf8))
}

func expectThrow<T>(_ label: String, _ body: () throws -> T, matches: (Error) -> Bool) {
    do {
        _ = try body()
        check(false, label + " (did not throw)")
    } catch {
        check(matches(error), label)
    }
}

func makeFixture() throws -> (root: URL, installer: Installer, bottle: Bottle) {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent("macintofh4-tests-" + UUID().uuidString)
    try fm.createDirectory(at: root, withIntermediateDirectories: true)

    let patches = root.appendingPathComponent("patches")
    let engine = root.appendingPathComponent("engine")
    let bottleURL = root.appendingPathComponent("bottle")
    let engineDir = engine.appendingPathComponent("lib/wine/x86_64-windows")
    let system32 = bottleURL.appendingPathComponent("drive_c/windows/system32")
    for dir in [patches, engineDir, system32] {
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    // Fake PE files larger than 64 KiB.
    func pe(_ seed: UInt8) -> Data {
        var data = Data([0x4D, 0x5A])
        data.append(contentsOf: repeatElement(seed, count: 96 * 1024))
        return data
    }
    let newKernel = pe(0x11)
    let newD3D12 = pe(0x22)
    let oldKernel = Data("original kernelbase".utf8)
    let oldD3D12 = Data("original d3d12".utf8)

    try newKernel.write(to: patches.appendingPathComponent("kernelbase.dll"))
    try newD3D12.write(to: patches.appendingPathComponent("d3d12.dll"))
    try Data("engine kernelbase".utf8).write(to: engineDir.appendingPathComponent("kernelbase.dll"))
    try Data("engine d3d12".utf8).write(to: engineDir.appendingPathComponent("d3d12.dll"))
    try oldKernel.write(to: system32.appendingPathComponent("kernelbase.dll"))
    try oldD3D12.write(to: system32.appendingPathComponent("d3d12.dll"))
    try Data([0x4D, 0x5A, 0x00]).write(to: system32.appendingPathComponent("apd12.dll"))

    let conf = "[EnvironmentVariables]\r\n\"Keep\" = \"1\"\r\n\"CX_GRAPHICS_BACKEND\" = \"wined3d\"\r\n\r\n[Other]\r\nValue = 1\r\n"
    try conf.write(to: bottleURL.appendingPathComponent("cxbottle.conf"), atomically: true, encoding: .utf8)

    let bottle = Bottle(id: bottleURL.path, url: bottleURL, name: "Games", hasGame: true)
    return (root, Installer(crossOver: engine, patches: patches), bottle)
}

let env = [
    "CX_GRAPHICS_BACKEND": "d3dmetal",
    "HB_D3D12_REAL": "apd12.dll",
    "HB_TSSHIM_EXPLICIT_INPUT_OFFSETS": "1",
    "HB_TSSHIM_FIX_WORLD_ENTRY": "1",
    "HB_TSSHIM_FIX_ALIGNED_HEAP": "1",
    "HB_TSSHIM_FIX_DRIFT_ZONE": "1"
]

do {
    let fixture = try makeFixture()
    let fm = FileManager.default
    let installer = fixture.installer
    let bottle = fixture.bottle
    defer { try? fm.removeItem(at: fixture.root) }

    let system32 = bottle.url.appendingPathComponent("drive_c/windows/system32")
    let engineDir = installer.engineDir
    let originalBottleKernel = try Data(contentsOf: system32.appendingPathComponent("kernelbase.dll"))
    let originalEngineKernel = try Data(contentsOf: engineDir.appendingPathComponent("kernelbase.dll"))

    check(installer.status(bottle).allSatisfy { $0.state == .original }, "fresh files report original")
    check(!installer.installed(bottle), "fresh bottle is not installed")
    check(!installer.hasBackups(bottle), "fresh bottle has no backups")
    check(installer.missingProvider(bottle) == false, "apd12.dll detected")

    let hashes = try installer.validatePatchSources()
    check(hashes.count == 2, "two patch sources validated")
    check(try installer.expectedHashes().count == 2, "expected hashes resolve")

    var progress: [String] = []
    let report = try installer.install(into: bottle, env: env) { progress.append($0) }
    check(report.installed.count == 4, "install copies four targets")
    check(report.environmentWritten, "environment written")
    check(installer.installed(bottle), "install reports patched")
    check(installer.hasBackups(bottle), "manifest and backups exist")
    check(fm.fileExists(atPath: installer.manifestURL(bottle).path), "manifest written")
    check(progress.last == "Done", "progress finishes")

    let enginePatched = try Data(contentsOf: engineDir.appendingPathComponent("kernelbase.dll"))
    check(enginePatched.count > 64 * 1024, "engine file replaced")
    let bottlePatched = try Data(contentsOf: system32.appendingPathComponent("d3d12.dll"))
    check(bottlePatched == (try Data(contentsOf: fixture.root.appendingPathComponent("patches/d3d12.dll"))), "bottle file matches patch")

    let confText = try String(contentsOf: bottle.url.appendingPathComponent("cxbottle.conf"), encoding: .utf8)
    check(confText.contains("\r\n"), "CRLF line endings preserved")
    check(confText.contains("\"Keep\" = \"1\""), "unmanaged variable kept")
    check(confText.contains("\"CX_GRAPHICS_BACKEND\" = \"d3dmetal\""), "backend overwritten")
    check(confText.contains("\"HB_TSSHIM_FIX_DRIFT_ZONE\" = \"1\""), "fix variable added")
    check(!confText.contains("\"CX_GRAPHICS_BACKEND\" = \"wined3d\""), "old backend removed")
    check(confText.contains("[Other]"), "other sections kept")

    let second = try installer.install(into: bottle, env: env) { _ in }
    check(second.skipped.count == 4, "second install skips patched files")
    check(second.installed.isEmpty, "second install copies nothing")

    do {
        let lock = try InstallLock(bottle: bottle)
        expectThrow("concurrent install refused", { try installer.install(into: bottle, env: env) { _ in } },
                    matches: { if case LauncherError.locked = $0 { return true }; return false })
        _ = lock
    }

    let restore = try installer.uninstall(from: bottle) { _ in }
    check(restore.restored.count == 4, "restore reports four files")
    check(restore.environmentReverted, "environment reverted")
    check(try Data(contentsOf: system32.appendingPathComponent("kernelbase.dll")) == originalBottleKernel, "bottle kernelbase is byte-for-byte original")
    check(try Data(contentsOf: engineDir.appendingPathComponent("kernelbase.dll")) == originalEngineKernel, "engine kernelbase is byte-for-byte original")
    check(!fm.fileExists(atPath: system32.appendingPathComponent("kernelbase.dll.bak_macintofh4").path), "backup removed after verify")
    check(!fm.fileExists(atPath: installer.manifestURL(bottle).path), "manifest removed after restore")
    check(!installer.hasBackups(bottle), "no backups remain")
    check(!installer.installed(bottle), "restored bottle is clean")

    let confAfter = try String(contentsOf: bottle.url.appendingPathComponent("cxbottle.conf"), encoding: .utf8)
    check(confAfter.contains("\"Keep\" = \"1\""), "unmanaged variable survives restore")
    check(!confAfter.contains("HB_TSSHIM_"), "managed variables removed")

    // Missing backup must abort with a restore error rather than deleting anything.
    _ = try installer.install(into: bottle, env: env) { _ in }
    try fm.removeItem(at: system32.appendingPathComponent("kernelbase.dll.bak_macintofh4"))
    expectThrow("restore without backup throws", { try installer.uninstall(from: bottle) { _ in } },
                matches: { if case LauncherError.restoreIncomplete = $0 { return true }; return false })
    check(fm.fileExists(atPath: system32.appendingPathComponent("kernelbase.dll").path), "patched file kept when backup missing")

    // Corrupt patch source is rejected before any file is touched.
    let corruptFixture = try makeFixture()
    try Data("not a PE".utf8).write(to: corruptFixture.root.appendingPathComponent("patches/kernelbase.dll"))
    expectThrow("corrupt patch rejected", { try corruptFixture.installer.validatePatchSources() },
                matches: { if case LauncherError.corruptPatch = $0 { return true }; return false })
    try? fm.removeItem(at: corruptFixture.root)

    // A directory without drive_c is not a bottle.
    let plain = fixture.root.appendingPathComponent("plain")
    try fm.createDirectory(at: plain, withIntermediateDirectories: true)
    expectThrow("non-bottle rejected", { try Installer.bottle(at: plain) },
                matches: { if case LauncherError.notABottle = $0 { return true }; return false })

    FileHandle.standardOutput.write(Data(("\n" + String(checks - failures) + "/" + String(checks) + " checks passed\n").utf8))
    exit(failures == 0 ? 0 : 1)
} catch {
    FileHandle.standardOutput.write(Data(("FAIL fixture error: " + String(describing: error) + "\n").utf8))
    exit(1)
}
