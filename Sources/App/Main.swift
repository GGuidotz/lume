import AppKit
import ServiceManagement

func L(_ key: String) -> String { Bundle.main.localizedString(forKey: key, value: key, table: nil) }

@main
enum Main {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var item: NSStatusItem!
    private let levelItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let enabledItem = NSMenuItem(title: L("Attivo"), action: #selector(toggleEnabled), keyEquivalent: "")
    private let loginItem = NSMenuItem(title: L("Apri al login"), action: #selector(toggleLogin), keyEquivalent: "")
    private let defaults = UserDefaults.standard

    func applicationDidFinishLaunching(_ notification: Notification) {
        defaults.register(defaults: ["enabled": true])
        TouchWatcher.shared.enabled = defaults.bool(forKey: "enabled")

        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        updateIcon()

        let menu = NSMenu()
        menu.delegate = self
        levelItem.isEnabled = false
        menu.addItem(levelItem)
        let hint = NSMenuItem(title: L("Bordo basso del trackpad: a sinistra spenta, a destra al massimo"), action: nil, keyEquivalent: "")
        hint.isEnabled = false
        menu.addItem(hint)
        menu.addItem(.separator())
        enabledItem.target = self
        loginItem.target = self
        menu.addItem(enabledItem)
        menu.addItem(loginItem)
        menu.addItem(.separator())
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let about = NSMenuItem(title: "Lume \(version)", action: nil, keyEquivalent: "")
        about.isEnabled = false
        menu.addItem(about)
        menu.addItem(NSMenuItem(title: L("Esci da Lume"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu

        if !Backlight.shared.isAvailable || !TouchWatcher.shared.isAvailable {
            levelItem.title = L("Tastiera retroilluminata o trackpad non trovati")
        }
        TouchWatcher.shared.run()

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { TouchWatcher.shared.restart() }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        CGAssociateMouseAndMouseCursorPosition(1)
    }

    func menuWillOpen(_ menu: NSMenu) {
        if Backlight.shared.isAvailable {
            let pct = Int((Backlight.shared.level() * 100).rounded())
            levelItem.title = String(format: L("Luminosità tastiera: %d%%"), pct)
        }
        enabledItem.state = TouchWatcher.shared.enabled ? .on : .off
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    @objc private func toggleEnabled() {
        TouchWatcher.shared.enabled.toggle()
        defaults.set(TouchWatcher.shared.enabled, forKey: "enabled")
        updateIcon()
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
        } catch {
            let alert = NSAlert()
            alert.messageText = L("Non riesco a cambiare l'apertura al login")
            alert.informativeText = L("Sposta Lume nella cartella Applicazioni e riprova.")
            alert.runModal()
        }
    }

    private func updateIcon() {
        let name = TouchWatcher.shared.enabled ? "light.max" : "light.min"
        let image = NSImage(systemSymbolName: name, accessibilityDescription: "Lume")
        image?.isTemplate = true
        item.button?.image = image
        item.button?.appearsDisabled = !TouchWatcher.shared.enabled
    }
}
