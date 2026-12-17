# Window Move Test (macOS)

**Version 0.2** – Compiler-Kompatibilitätskorrekturen für den Einstiegspunkt und AXValue-Typprüfungen.

Eine kleine native macOS-Test-App, mit der du ein Fenster einer anderen laufenden App über die macOS Accessibility API auswählen und dessen Position sowie Größe ändern kannst.

## Voraussetzungen

- macOS
- Xcode oder die Xcode Command Line Tools
- Ein normales Fenster einer anderen App, z. B. Finder, Safari oder Notizen

Du brauchst keinen kostenpflichtigen Apple Developer Account.

## 1. Command Line Tools installieren

Öffne Terminal und führe aus:

```bash
xcode-select --install
```

Falls Xcode bereits installiert ist, ist dieser Schritt normalerweise nicht nötig.

## 2. App bauen

Entpacke den Ordner `WindowMoveTest` an einen lokalen Ort, öffne Terminal und wechsle in diesen Ordner. Beispiel:

```bash
cd ~/Downloads/WindowMoveTest
chmod +x build.sh
./build.sh
```

Das Ergebnis liegt anschließend hier:

```text
build/WindowMoveTest.app
```

Starte die App mit:

```bash
open build/WindowMoveTest.app
```

Alternativ kannst du die App im Finder unter `build` doppelklicken.

## 3. Accessibility-Berechtigung erteilen

Die App benötigt die macOS-Bedienungshilfen-Berechtigung, weil sie Fenster anderer Apps steuert.

1. Starte `WindowMoveTest.app`.
2. Klicke auf **Bedienungshilfen prüfen**.
3. Öffne bei Bedarf **Einstellungen öffnen**.
4. Gehe zu **Systemeinstellungen → Datenschutz & Sicherheit → Bedienungshilfen**.
5. Füge `WindowMoveTest.app` hinzu, falls sie nicht angezeigt wird, und aktiviere den Schalter.
6. Beende Window Move Test vollständig und starte die App erneut.

Falls dein Arbeits-Mac von der IT verwaltet wird, kann diese Berechtigung durch Unternehmensrichtlinien gesperrt sein. In diesem Fall nicht versuchen, die Richtlinie zu umgehen.

## 4. Fenster testen

1. Öffne z. B. Finder, Safari oder Notizen und lasse ein normales Fenster geöffnet. Verwende für den ersten Test kein Vollbildfenster.
2. Klicke in Window Move Test auf **Fensterliste aktualisieren**.
3. Wähle das gewünschte Fenster in der Liste aus.
4. Klicke auf **Aktuelle Geometrie laden**, um Position und Größe des Fensters auszulesen.
5. Ändere die Werte, beispielsweise auf:
   - X: `100`
   - Y: `100`
   - Breite: `900`
   - Höhe: `600`
6. Klicke auf **Position und Größe anwenden**.

Die Koordinaten und Abmessungen sind macOS-Punkte (Points), nicht physische Pixel. X/Y sind globale Bildschirmkoordinaten. Auf zusätzlichen Monitoren können Koordinaten je nach Anordnung auch negativ sein.

## Was dieser Prototyp testet

- Fremde Apps und deren Accessibility-Fenster auflisten
- Fenstertitel lesen
- Aktuelle Position und Größe lesen
- `kAXPositionAttribute` setzen
- `kAXSizeAttribute` setzen

## Grenzen des Prototyps

- Noch keine Zonen, Profile oder JSON-Konfiguration
- Noch keine Drag-Erkennung und kein Overlay
- Keine Verwaltung virtueller Desktops / Spaces
- Manche Apps stellen Position oder Größe nicht bereit oder verweigern Änderungen
- Fenster, die minimiert, im Vollbild oder auf einem anderen Space sind, können sich anders verhalten
- Der Prototyp testet nur die Fenstersteuerung; er implementiert nicht das spätere FancyZones-Verhalten

## Hinweis zu Signierung und Berechtigungen

Das Build-Skript verwendet eine lokale Ad-hoc-Signatur (`codesign --sign -`). Das erfordert keinen Developer Account und reicht für einen ersten lokalen Test. Apple weist allerdings darauf hin, dass die Identität von Ad-hoc-signiertem Code an die konkrete Code-Version gebunden ist. Nach einem erneuten Build kann macOS die Accessibility-Freigabe deshalb erneut verlangen.

Für wiederholte Entwicklung ist eine dauerhaft verwendete lokale Code-Signing-Identität (z. B. ein eigenes selbstsigniertes Code-Signing-Zertifikat im Schlüsselbund) besser. Das ist weiterhin kein kostenpflichtiger Apple Developer Account.

## Fehlerdiagnose

- **`'main' attribute cannot be used in a module that contains top-level code`:** Das aktuelle Build-Skript verwendet bereits `-parse-as-library`, damit der `@main`-Einstiegspunkt korrekt kompiliert wird. Bitte das aktualisierte `build.sh` verwenden.
- **`conditional downcast to CoreFoundation type 'AXValue' will always succeed`:** Die aktuelle Version prüft den Core-Foundation-Laufzeittyp mit `CFGetTypeID` und `AXValueGetTypeID`, bevor sie den Wert als `AXValue` verwendet.

- **Keine Fenster gefunden:** Prüfe die Bedienungshilfen-Berechtigung, starte die App neu und öffne ein normales Fenster in einer anderen App.
- **Fenster wird gelistet, aber nicht bewegt:** Die Ziel-App unterstützt möglicherweise das Setzen eines der Accessibility-Attribute nicht. Teste mit einem Finder-Fenster oder einem Safari-Fenster.
- **Permission ist aktiviert, aber es funktioniert nicht:** Beende Window Move Test komplett, starte es erneut und prüfe, ob die Berechtigung für genau `WindowMoveTest.app` aktiviert ist.
- **Arbeits-Mac blockiert die Freigabe:** Kontaktiere gegebenenfalls die IT. Der Prototyp bietet keinen legitimen Weg, MDM-Vorgaben zu umgehen.
