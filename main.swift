// ScrollSplit — separate scroll direction for mouse and trackpad.
// A tiny menu bar app. Trackpad scrolls are "continuous" events,
// mouse wheel scrolls are not, so we can flip each kind on its own.

import Cocoa
import ApplicationServices

let defaults = UserDefaults.standard
let kMouseNatural = "mouseNatural"
let kTrackpadNatural = "trackpadNatural"

// The one "Natural scrolling" switch in System Settings. macOS applies it to
// every scroll before ScrollSplit sees the event. Natural is the macOS default.
func readSystemNatural() -> Bool {
    CFPreferencesAppSynchronize(kCFPreferencesAnyApplication)
    return CFPreferencesCopyAppValue("com.apple.swipescrolldirection" as CFString,
                                     kCFPreferencesAnyApplication) as? Bool ?? true
}
var systemNatural = readSystemNatural()

// Versions up to 1.1 stored "reverse" flags relative to the system switch,
// and saved a flag only after the user clicked it. If either flag exists,
// this is an upgrade: turn both into the direction the user actually got,
// using 1.1's defaults (mouse reversed, trackpad not) for a missing flag.
let legacy = [("reverseMouse", kMouseNatural, true), ("reverseTrackpad", kTrackpadNatural, false)]
if legacy.contains(where: { defaults.object(forKey: $0.0) != nil }) {
    for (old, new, oldDefault) in legacy where defaults.object(forKey: new) == nil {
        let reverse = defaults.object(forKey: old) as? Bool ?? oldDefault
        defaults.set(reverse != systemNatural, forKey: new)
    }
    legacy.forEach { defaults.removeObject(forKey: $0.0) }
}
defaults.register(defaults: [kMouseNatural: false, kTrackpadNatural: true])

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
    let wantNatural = defaults.bool(forKey: isTrackpad ? kTrackpadNatural : kMouseNatural)
    if wantNatural != systemNatural { flip(event) }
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

// One device: its settings key, its name and its SF Symbol.
struct Device {
    let key: String
    let name: String
    let symbol: String
}
let devices = [
    Device(key: kMouseNatural, name: "Mouse wheel", symbol: "computermouse"),
    Device(key: kTrackpadNatural, name: "Trackpad", symbol: "rectangle.and.hand.point.up.left"),
]

final class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var menuItems: [(device: Device, natural: NSMenuItem, standard: NSMenuItem)] = []

    func applicationDidFinishLaunching(_ n: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "computermouse",
                                           accessibilityDescription: "ScrollSplit")

        let menu = NSMenu()
        for (i, device) in devices.enumerated() {
            let header = NSMenuItem(title: device.name, action: nil, keyEquivalent: "")
            header.image = NSImage(systemSymbolName: device.symbol, accessibilityDescription: nil)
            header.isEnabled = false
            let natural = NSMenuItem(title: "Natural", action: #selector(pickFromMenu(_:)), keyEquivalent: "")
            let standard = NSMenuItem(title: "Standard", action: #selector(pickFromMenu(_:)), keyEquivalent: "")
            for item in [natural, standard] {
                item.target = self
                item.tag = i
                item.indentationLevel = 1
            }
            [header, natural, standard].forEach(menu.addItem)
            menu.addItem(.separator())
            menuItems.append((device, natural, standard))
        }
        menu.addItem(NSMenuItem(title: "Settings…", action: #selector(showWindow), keyEquivalent: ","))
        menu.items.last?.target = self
        menu.addItem(NSMenuItem(title: "Quit ScrollSplit", action: #selector(NSApp.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
        refresh()

        // Follow the System Settings switch. Settings posts this notification
        // when the user flips it; the slow timer covers any change it misses.
        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("SwipeScrollDirectionDidChangeNotification"),
            object: nil, queue: .main) { _ in systemNatural = readSystemNatural() }
        Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in systemNatural = readSystemNatural() }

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
    var pickers: [NSSegmentedControl] = []

    @objc func showWindow() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 360, height: 180),
                             styleMask: [.titled, .closable], backing: .buffered, defer: false)
            w.title = "ScrollSplit"
            w.isReleasedWhenClosed = false

            let rows: [NSView] = devices.enumerated().map { i, device in
                let icon = NSImageView(image: NSImage(systemSymbolName: device.symbol, accessibilityDescription: nil) ?? NSImage())
                icon.symbolConfiguration = .init(pointSize: 22, weight: .regular)
                icon.widthAnchor.constraint(equalToConstant: 32).isActive = true
                let label = NSTextField(labelWithString: device.name)
                label.font = .systemFont(ofSize: 13, weight: .medium)
                let picker = NSSegmentedControl(labels: ["Natural", "Standard"], trackingMode: .selectOne,
                                                target: self, action: #selector(pickFromWindow(_:)))
                picker.tag = i
                pickers.append(picker)
                let spacer = NSView()
                spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
                let row = NSStackView(views: [icon, label, spacer, picker])
                row.spacing = 10
                return row
            }
            let note = NSTextField(wrappingLabelWithString: "Close this window and ScrollSplit keeps running. Open the app again to see it.")
            note.font = .systemFont(ofSize: 11)
            note.textColor = .secondaryLabelColor
            let quit = NSButton(title: "Quit ScrollSplit", target: NSApp, action: #selector(NSApp.terminate(_:)))
            let stack = NSStackView(views: rows + [note, quit])
            stack.orientation = .vertical
            stack.alignment = .leading
            stack.spacing = 14
            stack.edgeInsets = NSEdgeInsets(top: 18, left: 20, bottom: 16, right: 20)
            rows.forEach { $0.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -40).isActive = true }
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
        for (i, entry) in menuItems.enumerated() {
            let natural = defaults.bool(forKey: entry.device.key)
            entry.natural.state = natural ? .on : .off
            entry.standard.state = natural ? .off : .on
            if i < pickers.count { pickers[i].selectedSegment = natural ? 0 : 1 }
        }
    }
    func set(_ i: Int, natural: Bool) { defaults.set(natural, forKey: devices[i].key); refresh() }
    @objc func pickFromMenu(_ item: NSMenuItem) { set(item.tag, natural: item.title == "Natural") }
    @objc func pickFromWindow(_ picker: NSSegmentedControl) { set(picker.tag, natural: picker.selectedSegment == 0) }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
