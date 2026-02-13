import SwiftUI
import SwiftData

@main
struct GovConAIApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .task {
                    try? await WorkspaceManager.shared.initialize()
                    await SolicitationMonitor.shared.startMonitoring()
                    await NotificationManager.shared.requestPermission()
                    // Pre-warm local AI if needed (e.g. Ollama health check)
                    // await MLXService.shared.prewarm() - Removed in favor of Ollama-only architecture
                }
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            SidebarCommands()
            CommandGroup(replacing: .newItem) { } // Standard removals
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Force the app to show in the Dock and have a Menu Bar
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
        
        // Set the Dock Icon programmatically
        if let icon = NSImage(named: "AppIcon") {
            NSApplication.shared.applicationIconImage = icon
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}
