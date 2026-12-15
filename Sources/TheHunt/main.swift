import Foundation

if CommandLine.arguments.contains("--snapshot") {
    MainActor.assumeIsolated { Snapshot.run(CommandLine.arguments) }
    exit(0)
}

TheHuntApp.main()
