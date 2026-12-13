import CoreGraphics
import Foundation

// Strutture di MultitouchSupport (privato). Coordinate normalizzate 0...1, y = 0 in basso.
struct MTPoint { var x: Float; var y: Float }
struct MTVector { var position: MTPoint; var velocity: MTPoint }
struct MTTouch {
    var frame: Int32
    var timestamp: Double
    var identifier: Int32
    var state: Int32
    var fingerID: Int32
    var handID: Int32
    var normalized: MTVector
    var size: Float
    var unknown1: Int32
    var angle: Float
    var majorAxis: Float
    var minorAxis: Float
    var absolute: MTVector
    var unknown2: Int32
    var unknown3: Int32
    var density: Float
}

private typealias MTCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int32, Double, Int32) -> Int32
private typealias CreateListF = @convention(c) () -> Unmanaged<CFArray>?
private typealias RegisterF = @convention(c) (UnsafeMutableRawPointer, MTCallback) -> Void
private typealias StartF = @convention(c) (UnsafeMutableRawPointer, Int32) -> Int32
private typealias StopF = @convention(c) (UnsafeMutableRawPointer) -> Void

private let frameCallback: MTCallback = { _, touches, count, _, _ in
    TouchWatcher.shared.handle(touches?.assumingMemoryBound(to: MTTouch.self), Int(count))
    return 0
}

/// Riconosce lo scorrimento orizzontale di un dito che parte dalla fascia bassa del trackpad.
final class TouchWatcher {
    static let shared = TouchWatcher()

    /// Altezza della fascia bassa (frazione del trackpad).
    var zone: Float = 0.15
    /// Margini laterali: oltre questi la luminosità è già a 0% (sinistra) o 100% (destra).
    var edge: Float = 0.06
    var enabled = true

    private var register: RegisterF?
    private var start: StartF?
    private var stop: StopF?
    private var createList: CreateListF?
    private var devices: [UnsafeMutableRawPointer] = []
    private var deviceList: CFArray?

    // Stato del gesto (solo sul thread del callback).
    private var currentID: Int32 = -1
    private var qualifies = false
    private var active = false
    private var startX: Float = 0, startY: Float = 0
    private var lastSent: Float = -1

    private init() {
        let path = "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport"
        guard let h = dlopen(path, RTLD_NOW) else { return }
        func sym<T>(_ name: String, _: T.Type) -> T? {
            dlsym(h, name).map { unsafeBitCast($0, to: T.self) }
        }
        createList = sym("MTDeviceCreateList", CreateListF.self)
        register = sym("MTRegisterContactFrameCallback", RegisterF.self)
        start = sym("MTDeviceStart", StartF.self)
        stop = sym("MTDeviceStop", StopF.self)
    }

    var isAvailable: Bool { createList != nil && register != nil && start != nil }

    func run() {
        guard let createList, let register, let start, let list = createList()?.takeRetainedValue() else { return }
        deviceList = list // tiene vivi i dispositivi
        devices = (0..<CFArrayGetCount(list)).compactMap { UnsafeMutableRawPointer(mutating: CFArrayGetValueAtIndex(list, $0)) }
        for d in devices {
            register(d, frameCallback)
            _ = start(d, 0)
        }
    }

    /// Dopo lo stop i dispositivi vanno ricreati (per esempio al risveglio).
    func restart() {
        if let stop { devices.forEach { stop($0) } }
        devices = []
        deviceList = nil
        run()
    }

    fileprivate func handle(_ touches: UnsafeMutablePointer<MTTouch>?, _ count: Int) {
        // Dita appoggiate: stati 3 (contatto) e 4 (tocco in corso).
        var down: [MTTouch] = []
        if let touches {
            for i in 0..<count where touches[i].state == 3 || touches[i].state == 4 { down.append(touches[i]) }
        }
        guard enabled, down.count == 1, let t = down.first else {
            finish()
            if down.isEmpty { currentID = -1 }
            else { currentID = -2 } // più dita: ignora finché non si alzano tutte
            return
        }
        let x = t.normalized.position.x, y = t.normalized.position.y

        if t.identifier != currentID {
            if currentID == -2 { return } // resto di un gesto a più dita
            currentID = t.identifier
            qualifies = y < zone
            active = false
            startX = x; startY = y
            return
        }
        guard qualifies else { return }

        if !active {
            let dx = x - startX, dy = y - startY
            if abs(dx) > 0.015 && abs(dx) > 2 * abs(dy) {
                active = true
                lastSent = -1
                setCursorFrozen(true)
            } else if abs(dy) > 0.06 {
                qualifies = false // è un movimento normale del puntatore
                return
            } else {
                return
            }
        }

        // La posizione del dito sulla fascia è la luminosità: sinistra 0%, destra 100%.
        let level = min(max((x - edge) / (1 - 2 * edge), 0), 1)
        if abs(level - lastSent) >= 0.01 || (level != lastSent && (level == 0 || level == 1)) {
            lastSent = level
            Backlight.shared.set(level)
        }
    }

    private func finish() {
        if active { setCursorFrozen(false) }
        active = false
        qualifies = false
    }

    private func setCursorFrozen(_ frozen: Bool) {
        DispatchQueue.main.async { CGAssociateMouseAndMouseCursorPosition(frozen ? 0 : 1) }
    }
}
