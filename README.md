# Lume

[English](README.en.md)

La luminosità della tastiera del Mac, regolata con un dito sul bordo basso del trackpad. Nient'altro.

Appoggia il dito sulla fascia bassa del trackpad e scorri: la posizione del dito è la luminosità. Nell'angolo a
sinistra la tastiera è spenta, in quello a destra è al massimo. Mentre regoli, il puntatore resta fermo; se il dito
parte più in alto, o usi due dita, il trackpad funziona come sempre.

Un'icona nella barra dei menu mostra la luminosità attuale e permette di sospendere Lume o aprirla al login.
Nessun permesso da concedere, nessuna finestra, circa lo 0,3% di CPU.

## Installazione

Serve un Mac con tastiera retroilluminata e macOS 14 o successivo.

```bash
brew trust gguidotz/tap
brew install --cask gguidotz/tap/lume
```

Oppure dai sorgenti:

```bash
git clone https://github.com/GGuidotz/lume.git && cd lume && ./build.sh --install
```

Aggiornare: `brew update && brew upgrade --cask lume`.

## Come funziona

Lume legge le dita sul trackpad con MultitouchSupport e imposta la luce con CoreBrightness, due framework privati di
macOS: non esistono API pubbliche per farlo. Un aggiornamento di macOS potrebbe quindi romperla. L'app non è
notarizzata da Apple: il cask toglie la quarantena all'installazione.

## Licenza

MIT
