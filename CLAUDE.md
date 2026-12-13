# Lume

App macOS per la barra dei menu (Swift/AppKit, macOS 14+): la luminosità della tastiera segue la posizione di un dito
sulla fascia bassa del trackpad (sinistra 0%, destra 100%). Volutamente minima: una sola funzione. Stesso schema di
GGuidotz/nod e GGuidotz/whats-going-on.

- Compilazione: `./build.sh` (swiftc diretto, niente progetto Xcode, `-swift-version 5`, universale arm64 + x86_64),
  `--install` per /Applications, `--dmg` per il DMG. Firma con l'identità locale di Nod (`~/.nod-signing`).
- Sorgenti in `Sources/App`: `Touch.swift` (MultitouchSupport, riconoscimento del gesto), `Backlight.swift`
  (KeyboardBrightnessClient di CoreBrightness), `Main.swift` (barra dei menu). Framework privati caricati con dlopen.
- Il cursore si blocca durante il gesto con `CGAssociateMouseAndMouseCursorPosition`: nessun permesso richiesto.
- Testi: chiave = frase italiana, `L("…")`, traduzione in `Localization/en.lproj/Localizable.strings`.
- Versione: `VERSION` + sezione `## <versione> · <data>` in cima a `CHANGELOG.md` e `CHANGELOG.en.md` (build.sh la
  richiede). Rilascio: `./release.sh` (DMG, release GitHub, cask in `packaging/homebrew/Casks/lume.rb` e nel tap).
- Repository pubblico: mai dati personali in codice, commenti, esempi o commit.
