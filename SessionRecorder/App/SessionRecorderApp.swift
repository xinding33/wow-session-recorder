import SwiftUI

@main
struct SessionRecorderApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuBarContent()
                .environment(appDelegate.model)
        } label: {
            MenuBarLabel()
                .environment(appDelegate.model)
        }

        Window("WoW Session Recorder", id: WindowID.library) {
            LibraryView()
                .environment(appDelegate.model)
        }
        .defaultSize(width: 1280, height: 800)
        .defaultLaunchBehavior(.suppressed)

        Settings {
            SettingsView()
                .environment(appDelegate.model)
        }
        .commands {
            // ⌘Q only closes the windows, since recording carries on from the menu bar. Quitting
            // for real is still in the app menu and the menu bar menu.
            CommandGroup(replacing: .appTermination) {
                Button("Close All Windows") { NSApp.closeAllWindows() }
                    .keyboardShortcut("q")
                Button("Quit WoW Session Recorder") { NSApp.terminate(nil) }
            }
        }
    }
}

extension NSApplication {
    /// Quits from inside a task. `terminate` waits for `applicationShouldTerminate`'s reply in a
    /// run loop of its own, and when a main actor task starts that loop, no other main actor
    /// task runs in it: the shutdown never finishes and the app hangs. Starting from the run
    /// loop instead lets it through.
    func terminateFromTask() {
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }

    /// Closes the library, settings and any other titled window, minimized ones included, leaving
    /// the menu bar item.
    func closeAllWindows() {
        windows.filter { ($0.isVisible || $0.isMiniaturized) && $0.styleMask.contains(.titled) }
            .forEach { $0.close() }
    }
}

enum WindowID {
    static let library = "library"
    /// SwiftUI's own, for the `Settings` scene.
    static let settings = "com_apple_SwiftUI_Settings_window"
}

extension OpenWindowAction {
    /// Opens the library, or finds it if it's already open, and puts it in front of every
    /// other app.
    @MainActor
    func library() {
        // Only a regular app gets a Dock icon, and the library should have one from the start.
        NSApp.setActivationPolicy(.regular)
        self(id: WindowID.library)
        NSApp.bringForward(WindowID.library)
    }
}

extension OpenSettingsAction {
    /// Opens settings, or finds them if they're already open, in front of every other app.
    @MainActor
    func inFront() {
        self()
        NSApp.bringForward(WindowID.settings)
    }
}

extension NSApplication {
    /// Focuses a window that was just asked to open from the menu bar.
    ///
    /// A menu bar click doesn't make this the active app, and macOS turns down `activate()` from
    /// an app that isn't, so this uses the older call, which macOS 27 still honors. It waits for
    /// the next turn of the run loop, when the window exists.
    fileprivate func bringForward(_ windowID: String) {
        DispatchQueue.main.async {
            self.activate(ignoringOtherApps: true)
            // SwiftUI may add a suffix to a scene's ID.
            guard let window = self.windows.first(where: {
                $0.identifier?.rawValue.hasPrefix(windowID) == true
            }) else { return }
            if window.isMiniaturized { window.deminiaturize(nil) }
            window.makeKeyAndOrderFront(nil)
            // Raises it even if macOS stops honoring the activation.
            window.orderFrontRegardless()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model: AppModel

    override init() {
        LegacyInstall.migrate()
        model = AppModel()
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        model.launch()
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        // Finish writing the open segment before quitting.
        Task {
            await model.shutdown()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
