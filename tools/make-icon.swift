// Disegna Resources/Icon/AppIcon-1024.png: tasto scuro con fascia di luce da spenta a piena.
// swift tools/make-icon.swift
import AppKit
let s: CGFloat = 1024
let img = NSImage(size: NSSize(width: s, height: s))
img.lockFocus()
let ctx = NSGraphicsContext.current!.cgContext
let inset: CGFloat = 100
let body = NSBezierPath(roundedRect: NSRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset), xRadius: 185, yRadius: 185)
NSGradient(colors: [NSColor(calibratedWhite: 0.20, alpha: 1), NSColor(calibratedWhite: 0.07, alpha: 1)])!.draw(in: body, angle: -90)
// Lampadina (simbolo di sistema) in alto.
let cfg = NSImage.SymbolConfiguration(pointSize: 330, weight: .regular)
if let sym = NSImage(systemSymbolName: "light.max", accessibilityDescription: nil)?.withSymbolConfiguration(cfg) {
    let tinted = NSImage(size: sym.size, flipped: false) { r in
        sym.draw(in: r); NSColor(calibratedRed: 1, green: 0.86, blue: 0.55, alpha: 1).set(); r.fill(using: .sourceAtop); return true }
    let w = sym.size.width, h = sym.size.height
    tinted.draw(in: NSRect(x: (s - w) / 2, y: 430, width: w, height: h))
}
// Fascia: da spenta (sinistra) a piena (destra), con il "dito".
let bar = NSRect(x: 220, y: 235, width: s - 440, height: 90)
let barPath = NSBezierPath(roundedRect: bar, xRadius: 45, yRadius: 45)
NSGradient(colors: [NSColor(calibratedWhite: 0.28, alpha: 1), NSColor(calibratedRed: 1, green: 0.86, blue: 0.55, alpha: 1)])!.draw(in: barPath, angle: 0)
ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 20, color: NSColor.black.withAlphaComponent(0.5).cgColor)
NSColor.white.setFill()
NSBezierPath(ovalIn: NSRect(x: 560, y: 215, width: 130, height: 130)).fill()
img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "Resources/Icon/AppIcon-1024.png"))
