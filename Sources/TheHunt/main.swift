import Foundation

#if os(Windows)
if CommandLine.arguments.contains("--version") { print("Oh No! Wizards in Space 1.0"); exit(0) }
if let i = CommandLine.arguments.firstIndex(of: "--selftest") {
    let base = i + 1 < CommandLine.arguments.count ? CommandLine.arguments[i + 1] : "selftest"
    MainActor.assumeIsolated { WinApp.selftest(base) }
}
MainActor.assumeIsolated { WinApp.run() }
#else
if CommandLine.arguments.contains("--snapshot") {
    MainActor.assumeIsolated { Snapshot.run(CommandLine.arguments) }
    exit(0)
}

#if os(macOS)
DisplayCaps.zoom = true
#endif
TheHuntApp.main()
#endif
