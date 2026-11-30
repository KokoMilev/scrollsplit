// ScrollSplit — separate scroll direction for mouse and trackpad.
// A tiny menu bar app. Trackpad scrolls are "continuous" events,
// mouse wheel scrolls are not, so we can flip each kind on its own.

import Cocoa
import ApplicationServices

let defaults = UserDefaults.standard
let kReverseMouse = "reverseMouse"
let kReverseTrackpad = "reverseTrackpad"
defaults.register(defaults: [kReverseMouse: true, kReverseTrackpad: false])

var eventTap: CFMachPort?

func flip(_ event: CGEvent) {
    // Read every value first: writing one delta field makes macOS
    // recalculate the others, so read-then-write per field would undo the flip.
    let d1 = event.getIntegerValueField(.scrollWheelEventDeltaAxis1)
    let d2 = event.getIntegerValueField(.scrollWheelEventDeltaAxis2)
    let f1 = event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1)
    let f2 = event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2)
    let p1 = event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1)
    let p2 = event.getIntegerValueField(.scrollWheelEventPointDeltaAxis2)

    event.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: -d1)
    event.setIntegerValueField(.scrollWheelEventDeltaAxis2, value: -d2)
    event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: -f1)
    event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: -f2)
    event.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: -p1)
    event.setIntegerValueField(.scrollWheelEventPointDeltaAxis2, value: -p2)
}

let callback: CGEventTapCallBack = { _, type, event, _ in
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: true) }
        return Unmanaged.passUnretained(event)
    }
    guard type == .scrollWheel else { return Unmanaged.passUnretained(event) }

    let isTrackpad = event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0
    let shouldFlip = isTrackpad ? defaults.bool(forKey: kReverseTrackpad)
                                : defaults.bool(forKey: kReverseMouse)
    if shouldFlip { flip(event) }
    return Unmanaged.passUnretained(event)
}

func startTap() -> Bool {
    let mask = CGEventMask(1 << CGEventType.scrollWheel.rawValue)
    guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                      options: .defaultTap, eventsOfInterest: mask,
                                      callback: callback, userInfo: nil) else { return false }
    eventTap = tap
    let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
    CFRunLoopAddSource(CFRunLoopGetMain(), src, .commonModes)
    CGEvent.tapEnable(tap: tap, enable: true)
    return true
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var mouseItem: NSMenuItem!
    var trackpadItem: NSMenuItem!

    func applicationDidFinishLaunching(_ n: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "computermouse",
                                           accessibilityDescription: "ScrollSplit")

        let menu = NSMenu()
        mouseItem = NSMenuItem(title: "Reverse mouse wheel", action: #selector(toggleMouse), keyEquivalent: "")
        trackpadItem = NSMenuItem(title: "Reverse trackpad", action: #selector(toggleTrackpad), keyEquivalent: "")
        [mouseItem, trackpadItem].forEach { $0!.target = self; menu.addItem($0!) }
        menu.addItem(.separator())
        let info = NSMenuItem(title: "\"Reverse\" = opposite of the System Settings direction", action: nil, keyEquivalent: "")
        info.isEnabled = false
        menu.addItem(info)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit ScrollSplit", action: #selector(NSApp.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
        refresh()

        let trusted = AXIsProcessTrustedWithOptions(
            [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
        if trusted && startTap() { showWindow(); return }

        // No access yet: show a warning in the menu bar, open the right
        // Settings pane, and keep checking until access is granted.
        statusItem.button?.image = NSImage(systemSymbolName: "exclamationmark.triangle",
                                           accessibilityDescription: "ScrollSplit needs access")
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "ScrollSplit needs Accessibility access"
        alert.informativeText = "Turn on ScrollSplit in System Settings → Privacy & Security → Accessibility. ScrollSplit starts working by itself as soon as you do."
        alert.addButton(withTitle: "Open Settings")
        if alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
        }
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] timer in
            guard AXIsProcessTrusted(), startTap() else { return }
            timer.invalidate()
            self?.showWindow()
            self?.statusItem.button?.image = NSImage(systemSymbolName: "computermouse",
                                                     accessibilityDescription: "ScrollSplit")
        }
    }

    // A plain window, so the settings are reachable even when the
    // menu bar icon is hidden (for example behind the notch).
    var window: NSWindow?
    var mouseBox: NSButton!
    var trackpadBox: NSButton!

    func showWindow() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 340, height: 170),
                             styleMask: [.titled, .closable], backing: .buffered, defer: false)
            w.title = "ScrollSplit"
            w.isReleasedWhenClosed = false
            mouseBox = NSButton(checkboxWithTitle: "Reverse mouse wheel", target: self, action: #selector(toggleMouse))
            trackpadBox = NSButton(checkboxWithTitle: "Reverse trackpad", target: self, action: #selector(toggleTrackpad))
            let note = NSTextField(wrappingLabelWithString: "\"Reverse\" means the opposite of the Natural scrolling setting in System Settings. Close this window and ScrollSplit keeps running. Open the app again to see this window.")
            note.font = .systemFont(ofSize: 11)
            note.textColor = .secondaryLabelColor
            let quit = NSButton(title: "Quit ScrollSplit", target: NSApp, action: #selector(NSApp.terminate(_:)))
            let stack = NSStackView(views: [mouseBox, trackpadBox, note, quit])
            stack.orientation = .vertical
            stack.alignment = .leading
            stack.spacing = 10
            stack.edgeInsets = NSEdgeInsets(top: 16, left: 20, bottom: 16, right: 20)
            w.contentView = stack
            w.center()
            window = w
        }
        refresh()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }

    func refresh() {
        let m = defaults.bool(forKey: kReverseMouse), t = defaults.bool(forKey: kReverseTrackpad)
        mouseItem.state = m ? .on : .off
        trackpadItem.state = t ? .on : .off
        mouseBox?.state = m ? .on : .off
        trackpadBox?.state = t ? .on : .off
    }
    @objc func toggleMouse() { defaults.set(!defaults.bool(forKey: kReverseMouse), forKey: kReverseMouse); refresh() }
    @objc func toggleTrackpad() { defaults.set(!defaults.bool(forKey: kReverseTrackpad), forKey: kReverseTrackpad); refresh() }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
