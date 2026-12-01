// Caffeinate Toggle: a menu bar switch for /usr/bin/caffeinate.
// Copyright (c) 2026 Sovereign Edge Inc. MIT licence.
//
// Left click toggles. Right click opens the menu.

import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var caffeinate: Process?
    private let defaults = UserDefaults.standard

    private var isOn: Bool { caffeinate?.isRunning ?? false }

    private var keepDisplayAwake: Bool {
        get { defaults.object(forKey: "keepDisplayAwake") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "keepDisplayAwake") }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(clicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        // Come back in the state we were left in (e.g. after a reboot).
        if defaults.bool(forKey: "wasOn") { start() }
        refresh()
    }

    func applicationWillTerminate(_ notification: Notification) {
        caffeinate?.terminationHandler = nil
        caffeinate?.terminate()
    }

    // MARK: caffeinate process

    private func start() {
        guard !isOn else { return }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        // -i idle sleep, -m disk sleep, -s system sleep on AC, -d display sleep.
        // -w ties it to this app, so it can never outlive the toggle.
        let flags = keepDisplayAwake ? "-dims" : "-ims"
        p.arguments = [flags, "-w", String(ProcessInfo.processInfo.processIdentifier)]
        p.terminationHandler = { [weak self] _ in
            DispatchQueue.main.async { self?.refresh() }
        }
        do {
            try p.run()
            caffeinate = p
        } catch {
            NSSound.beep()
        }
    }

    private func stop() {
        caffeinate?.terminationHandler = nil
        caffeinate?.terminate()
        caffeinate = nil
    }

    private func toggle() {
        if isOn { stop() } else { start() }
        defaults.set(isOn, forKey: "wasOn")
        refresh()
    }

    // MARK: UI

    private func refresh() {
        guard let button = statusItem.button else { return }
        let name = isOn ? "cup.and.saucer.fill" : "cup.and.saucer"
        let label = isOn ? "Caffeinate on" : "Caffeinate off"
        if let image = NSImage(systemSymbolName: name, accessibilityDescription: label) {
            image.isTemplate = true
            button.image = image
            button.title = ""
        } else {
            button.image = nil
            button.title = isOn ? "☕︎ on" : "☕︎ off"
        }
        // Dim the icon when off so the state reads at a glance.
        button.appearsDisabled = !isOn
        button.toolTip = isOn
            ? "Caffeinate is on. Click to turn off."
            : "Caffeinate is off. Click to turn on."
    }

    @objc private func clicked() {
        if NSApp.currentEvent?.type == .rightMouseUp
            || NSApp.currentEvent?.modifierFlags.contains(.control) == true {
            showMenu()
        } else {
            toggle()
        }
    }

    private func showMenu() {
        let menu = NSMenu()

        let state = NSMenuItem(title: isOn ? "Turn Caffeinate Off" : "Turn Caffeinate On",
                               action: #selector(menuToggle), keyEquivalent: "")
        state.target = self
        menu.addItem(state)
        menu.addItem(.separator())

        let display = NSMenuItem(title: "Keep Display Awake",
                                 action: #selector(toggleDisplay), keyEquivalent: "")
        display.target = self
        display.state = keepDisplayAwake ? .on : .off
        menu.addItem(display)

        let login = NSMenuItem(title: "Launch at Login",
                               action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)),
                                keyEquivalent: "q"))

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func menuToggle() { toggle() }

    @objc private func toggleDisplay() {
        keepDisplayAwake.toggle()
        if isOn { stop(); start(); refresh() }
    }

    @objc private func toggleLogin() {
        do {
            switch SMAppService.mainApp.status {
            case .enabled:
                try SMAppService.mainApp.unregister()
            case .requiresApproval:
                // Switched off in System Settings: only the user can re-allow it there.
                SMAppService.openSystemSettingsLoginItems()
            default:
                try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert(error: error)
            alert.runModal()
        }
    }
}

// `CaffeinateToggle --login-item on|off|status` manages launch at login from a
// shell, then exits without showing the menu bar item.
if let i = CommandLine.arguments.firstIndex(of: "--login-item") {
    let action = CommandLine.arguments.dropFirst(i + 1).first ?? "status"
    do {
        switch action {
        case "on": try SMAppService.mainApp.register()
        case "off": try SMAppService.mainApp.unregister()
        default: break
        }
    } catch {
        FileHandle.standardError.write("login item: \(error.localizedDescription)\n".data(using: .utf8)!)
    }
    let names: [SMAppService.Status: String] = [
        .enabled: "enabled", .notRegistered: "not registered",
        .requiresApproval: "requires approval in System Settings", .notFound: "not found",
    ]
    print("launch at login: \(names[SMAppService.mainApp.status] ?? "unknown")")
    exit(SMAppService.mainApp.status == .enabled || action != "on" ? 0 : 1)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
