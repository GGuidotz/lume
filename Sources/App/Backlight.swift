import Foundation

/// Luminosità della tastiera tramite KeyboardBrightnessClient (CoreBrightness, privato).
/// Le chiamate passano per XPC a corebrightnessd: si fanno su una coda seriale e si accorpano.
final class Backlight {
    static let shared = Backlight()

    private typealias GetF = @convention(c) (AnyObject, Selector, UInt64) -> Float
    private typealias SetF = @convention(c) (AnyObject, Selector, Float, UInt64) -> Bool
    private typealias BuiltInF = @convention(c) (AnyObject, Selector, UInt64) -> Bool

    private let client: NSObject?
    private let keyboardID: UInt64?
    private let queue = DispatchQueue(label: "lume.backlight", qos: .userInteractive)
    private let lock = NSLock()
    private var pending: Float?
    private var scheduled = false

    var isAvailable: Bool { client != nil && keyboardID != nil }

    private init() {
        dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness", RTLD_NOW)
        guard let cls = NSClassFromString("KeyboardBrightnessClient") as? NSObject.Type else {
            client = nil; keyboardID = nil; return
        }
        let c = cls.init()
        client = c
        let ids = (c.perform(NSSelectorFromString("copyKeyboardBacklightIDs"))?
            .takeRetainedValue() as? [NSNumber]) ?? []
        // Preferisci la tastiera integrata.
        let sel = NSSelectorFromString("isKeyboardBuiltIn:")
        if c.responds(to: sel) {
            let f = unsafeBitCast(c.method(for: sel), to: BuiltInF.self)
            keyboardID = ids.first(where: { f(c, sel, $0.uint64Value) })?.uint64Value ?? ids.first?.uint64Value
        } else {
            keyboardID = ids.first?.uint64Value
        }
    }

    /// Livello attuale, 0...1 (chiamata sincrona).
    func level() -> Float {
        guard let c = client, let id = keyboardID else { return 0 }
        let sel = NSSelectorFromString("brightnessForKeyboard:")
        let f = unsafeBitCast(c.method(for: sel), to: GetF.self)
        return min(max(f(c, sel, id), 0), 1)
    }

    /// Imposta il livello; le richieste ravvicinate si accorpano nell'ultima.
    func set(_ value: Float) {
        lock.lock()
        pending = min(max(value, 0), 1)
        let needsSchedule = !scheduled
        scheduled = true
        lock.unlock()
        guard needsSchedule else { return }
        queue.async { [weak self] in self?.flush() }
    }

    private func flush() {
        lock.lock()
        let value = pending
        pending = nil
        scheduled = false
        lock.unlock()
        guard let value, let c = client, let id = keyboardID else { return }
        let sel = NSSelectorFromString("setBrightness:forKeyboard:")
        let f = unsafeBitCast(c.method(for: sel), to: SetF.self)
        _ = f(c, sel, value, id)
    }
}
