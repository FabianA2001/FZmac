# Spec-Driven Development Prompt: Minimalistisches FancyZones für macOS

> **Spezifikationsstand:** Version 7 – Der Swift/AppKit-Prototyp zur Fensterpositionierung und -skalierung wurde vom Auftraggeber erfolgreich getestet. Swift/AppKit ist damit die bevorzugte technische Basis für den MVP.

## 1. Projektziel

Entwickle eine minimalistische macOS-Anwendung, die einen Teil der
Funktionalität von **Microsoft PowerToys FancyZones** bereitstellt.

Die Anwendung soll Fenster anhand konfigurierbarer Zonen auf einem oder
mehreren Bildschirmen positionieren und skalieren können. Der
Schwerpunkt liegt auf einer zuverlässigen Multi-Monitor-Unterstützung,
einer klaren Konfigurationsdatei und einem separaten Hilfsprogramm zum
Erstellen und Bearbeiten von Zonen.

Das Projekt soll nach dem Prinzip **Spec-Driven Development (SDD)**
umgesetzt werden: Anforderungen, Architekturentscheidungen,
Datenmodelle, Akzeptanzkriterien und Tests werden vor bzw. begleitend
zur Implementierung als überprüfbare Spezifikation dokumentiert.

### 1.1 Oberste Produktprioritäten

Die Prioritäten gelten für alle Komponenten und technischen Entscheidungen
und sind in dieser Reihenfolge zu berücksichtigen:

1. **Zuverlässigkeit hat höchste Priorität.** Korrekte Fenster- und
   Monitorzuordnung, reproduzierbares Verhalten und kontrollierte
   Fehlerbehandlung sind wichtiger als zusätzliche Funktionen, optische
   Effekte oder maximale Anpassbarkeit.
2. **Keine Animationen.** Die gesamte Anwendung muss ohne Animationen,
   animierte Übergänge, Fade-Effekte, Bewegungsinterpolation, Spring-Effekte
   oder sonstige dekorative Bewegung gestaltet werden. Das gilt insbesondere
   für das Erscheinen, Verschwinden, Hervorheben und Wechseln des Overlays
   sowie für normale App-Oberflächen. Zustandswechsel erfolgen unmittelbar.
3. **Direkte und vorhersehbare Interaktion.** Das Overlay muss ohne
   absichtliche Verzögerung erscheinen und beim Monitorwechsel unmittelbar
   aktualisiert werden. Fenster werden ausschließlich nach eindeutig
   erkanntem Mouse-Up positioniert.
4. **Minimaler Funktionsumfang.** Keine Zusatzfunktionen oder visuellen
   Effekte ergänzen, wenn sie nicht für den spezifizierten Kern-Workflow
   erforderlich sind.

Bei einem Konflikt ist zuverlässiges und sicheres Verhalten wichtiger als
optisch möglichst flüssiges Verhalten. Kann das Ziel-Fenster, der Zielmonitor,
die ausgewählte Zone oder das Loslassen der Maustaste nicht mit ausreichender
Sicherheit bestimmt werden, darf die Anwendung keine geratenen oder
mehrdeutigen Fensteränderungen ausführen. Sie soll in diesem Fall das Snapping
abbrechen, den Zustand kontrolliert zurücksetzen und das Fenster unverändert
lassen, soweit das technisch möglich ist.

## 2. Produktumfang

Das Produkt besteht konzeptionell aus zwei Teilen:

1.  **Zone Editor / Konfigurationswerkzeug**
    -   Dient dazu, Zonen visuell zu definieren.
    -   Ermöglicht das Ermitteln bzw. Festlegen der Koordinaten und
        Abmessungen einer Zone.
    -   Erstellt und bearbeitet eine zentrale Konfigurationsdatei.
    -   Kann Zonen einem bestimmten Bildschirm oder einem
        Bildschirmprofil zuordnen.
2.  **macOS-Fenstermanager**
    -   Liest die Konfigurationsdatei ein.
    -   Erkennt angeschlossene Bildschirme.
    -   Ordnet für jeden erkannten Bildschirm die passende
        Zonenkonfiguration zu.
    -   Ermöglicht es, ein Fenster einer Zone zuzuweisen und es passend
        zu positionieren und zu skalieren.

Die geplante Trennung besteht aus zwei eigenständigen Anwendungen:

- **Zone Editor:** eigenständiges Hilfsprogramm zum visuellen Erstellen und
  Bearbeiten von Bildschirm-Layouts und Zonen.
- **Window Manager:** eigenständige macOS-App, die die gespeicherte
  Konfiguration lädt und das Fenster-Snapping bereitstellt.

Beide Anwendungen verwenden dasselbe versionierte Konfigurationsformat.
Die interne technische Aufteilung bleibt Teil der Architekturphase.

## 3. Funktionale Anforderungen

### 3.1 Zonen definieren

-   Nutzer können beliebig viele Zonen definieren.
-   Eine Zone besitzt mindestens:
    -   eine eindeutige ID,
    -   einen Namen,
    -   eine Position,
    -   eine Breite und Höhe,
    -   eine Zuordnung zu einem Bildschirmprofil.
-   **Zonen werden relativ zur nutzbaren Bildschirmfläche gespeichert.**
    Die Geometrie soll unabhängig von der konkreten Auflösung sein.
-   Die Spezifikation muss ein eindeutiges normalisiertes Koordinatensystem
    definieren (zum Beispiel Werte von 0 bis 1 für Position, Breite und
    Höhe). Die Umrechnung in macOS-Bildschirmkoordinaten erfolgt erst beim
    Anwenden der Zone.
-   Der Zone Editor zeigt eine visuelle Vorschau des jeweiligen Monitors.
-   Nutzer können Zonen mit der Maus als Rechtecke aufziehen, verschieben
    und in ihrer Größe verändern.
-   Der Editor zeigt die erstellten Zonen direkt in der Bildschirmvorschau
    und speichert deren Geometrie in der Konfigurationsdatei.
-   Jede Zone besitzt eine eindeutige ID und kann einen Namen erhalten.
-   **Zwischen Zonen werden keine Gaps/Abstände automatisch eingefügt.**
    Die Geometrie jeder Zone wird exakt durch ihre relativen Koordinaten
    bestimmt. Ein zusätzlicher Gap- oder Spacing-Wert ist nicht Teil des
    Konfigurationsschemas.
-   **Zonen dürfen sich überlappen.** Die Konfiguration und der Editor
    müssen überlappende Geometrien unterstützen. Das Auswahlverhalten im
    Overlay, wenn sich mehrere Zonen unter dem Cursor befinden, muss in
    der UX-/Architekturphase eindeutig festgelegt und getestet werden.

### 3.2 Bildschirme und Bildschirmprofile

Die Konfiguration muss mehrere Bildschirme unterstützen.

Es muss möglich sein:

-   mehrere benannte Bildschirmprofile zu erstellen und zu verwalten,
-   jedem erkannten physischen Monitor ein Profil zuzuordnen,
-   dasselbe Profil bei Bedarf mehreren Monitoren zuzuordnen,
-   genau ein vorhandenes Profil als globales **Standardprofil**
    festzulegen,
-   das Standardprofil automatisch für Monitore zu verwenden, denen
    kein eigenes Profil explizit zugeordnet ist (zum Beispiel für neu
    angeschlossene oder bisher unbekannte Monitore),
-   explizite Monitorzuordnungen gegenüber dem Standardprofil zu
    priorisieren,
-   Zuordnungen auch dann beizubehalten, wenn ein Monitor vorübergehend
    nicht angeschlossen ist,
-   das Verhalten bei nicht angeschlossenen oder nicht eindeutig
    identifizierbaren Bildschirmen nachvollziehbar zu behandeln.

Eine explizite Bildschirmkonfiguration ist an einen **bestimmten
physischen Monitor** gebunden, nicht an seine momentane Position oder
Reihenfolge.

Die Identifikation darf daher nicht ausschließlich auf einer wechselnden
Bezeichnung wie „Display 1" beruhen. Die Spezifikation muss untersuchen,
welche stabilen Hardware-Merkmale macOS bereitstellt (zum Beispiel
Hersteller, Modell und – sofern verfügbar – Seriennummer) und daraus eine
robuste Gerätekennung ableiten.

Nicht jeder Monitor stellt alle Merkmale zuverlässig bereit. Für fehlende
oder doppelte Identifikationsmerkmale ist deshalb ein expliziter
Fallback- und manueller Zuordnungsprozess zu definieren. Das Verhalten bei
nicht angeschlossenen oder unbekannten Monitoren muss nachvollziehbar sein.
Das Standardprofil ist ein reguläres, vom Nutzer bearbeitbares
Bildschirmprofil. Es wird global ausgewählt und dient als Fallback für
jeden physischen Monitor, dem kein explizites Profil zugeordnet wurde.
Eine explizite Monitor-Profil-Zuordnung hat immer Vorrang vor dem
Standardprofil.

### 3.3 Fenster einer Zone zuweisen

Die Anwendung soll Fenster einer Zone zuweisen und diese auf die
Geometrie der Zone setzen.

**Festgelegtes Bedienkonzept:** Sobald der Nutzer ein Fenster zieht,
zeigt die Anwendung auf dem betroffenen Bildschirm ein dezentes,
unaufdringliches Overlay mit den dort verfügbaren Zonen an. Das Overlay
soll visuell zurückhaltend und vorzugsweise halbtransparent gestaltet
sein, sodass der Bildschirminhalt weiterhin erkennbar bleibt. Die aktuell
getroffene Zone wird klar, aber ebenfalls dezent hervorgehoben.

Sobald das gezogene Fenster auf einen anderen Bildschirm bewegt wird,
wechselt das Overlay **direkt und ohne absichtliche Verzögerung** auf die
Zonenkonfiguration des Zielbildschirms. Der Nutzer kann das Fenster auf
einer Zone ablegen; **erst beim Loslassen der Maustaste** wird das Fenster
auf die Geometrie der ausgewählten Zone gesetzt. Während des Ziehens wird
das Fenster nicht laufend auf die jeweils berührte Zone umpositioniert. Die Anzeige des Overlays soll unmittelbar und ohne Animation reagieren.
Animationen, Fade-Effekte, Bewegungsinterpolation und sonstige animierte
Übergänge sind ausdrücklich ausgeschlossen. Ein Monitorwechsel aktualisiert
die Overlay-Inhalte direkt, ohne Überblendung oder Übergangseffekt.

Vor der Implementierung muss spezifiziert und technisch geprüft werden:

-   wie das Ziehen eines Fensters zuverlässig erkannt wird und wie das
    Overlay unmittelbar erscheint bzw. verschwindet,
-   wie die ausgewählte Zone während des Ziehens dezent, aber eindeutig
    hervorgehoben wird,
-   wie die Auswahl aufgelöst wird, wenn sich mehrere Zonen überlappen
    und der Cursor sich gleichzeitig in mehreren Zonen befindet,
-   wie der unmittelbare Wechsel des Overlays beim Übergang auf einen
    anderen Bildschirm technisch umgesetzt wird,
-   wie das Ablegen des Fensters beim Loslassen der Maustaste zuverlässig
    erkannt und die ausgewählte Zone angewendet wird,
-   wie das aktive bzw. gezogene Fenster eindeutig bestimmt wird,
-   wie Fenster zwischen Zonen und Bildschirmen verschoben werden,
-   wie mit nicht verschiebbaren oder nicht skalierbaren Fenstern
    umgegangen wird,
-   ob und wie die ursprüngliche Fenstergröße und -position
    wiederhergestellt werden können.

Das Overlay beim Ziehen ist Teil des MVP. Die eigentliche
Fensterpositionierung erfolgt ausschließlich beim Loslassen der
Maustaste. Zusätzliche Bedienwege wie Tastenkürzel sind nicht
vorausgesetzt und sollen nur nach einer separaten Produktentscheidung
ergänzt werden.

### 3.4 Multi-Monitor-Verhalten

-   Die Anwendung muss mehrere gleichzeitig angeschlossene Bildschirme
    unterstützen.
-   Jede Anzeige muss ihre eigene passende Zonenkonfiguration erhalten
    können.
-   Das Hinzufügen, Entfernen und Umordnen von Bildschirmen muss
    berücksichtigt werden.
-   Änderungen an Auflösung, Skalierung und Anordnung der Bildschirme
    müssen behandelt werden.
-   Wird ein gezogenes Fenster über eine Bildschirmgrenze bewegt, muss
    das Overlay unmittelbar auf die Zonenkonfiguration des Zielbildschirms
    wechseln. Der Wechsel darf nicht von einer zusätzlichen Aktion des
    Nutzers abhängen.
-   Die Zuordnung von Zonen muss auch dann nachvollziehbar bleiben, wenn
    sich die Reihenfolge der Bildschirme ändert.
-   Jeder physische Monitor verwendet das ihm explizit zugeordnete
    Bildschirmprofil oder – falls keine explizite Zuordnung existiert –
    das global festgelegte Standardprofil.
-   Die Profilzuordnung ist an den physischen Monitor gebunden und bleibt
    unabhängig von der momentanen Bildschirmposition, Reihenfolge und
    dem aktiven virtuellen Schreibtisch (Space) erhalten.
-   Virtuelle Schreibtische/Spaces eines physischen Monitors verwenden
    immer dieselbe Zonenkonfiguration dieses Monitors. Es gibt keine
    separaten Zonenlayouts oder Profilzuordnungen pro Space.
-   Der Window Manager muss auf Space-Wechseln weiterhin das Profil des
    jeweiligen physischen Monitors verwenden. Einschränkungen der
    macOS-Space-Verwaltung sind in der Architekturphase zu untersuchen.

### 3.5 Konfigurationsdatei

Die Anwendung benötigt ein versioniertes, menschenlesbares
Konfigurationsformat.

Das verbindliche Format ist **JSON**. Die Spezifikation muss ein
versioniertes JSON-Schema bzw. eine klar definierte JSON-Struktur
festlegen. Die Konfiguration soll mindestens folgende Konzepte abbilden:

-   Schema-/Konfigurationsversion,
-   globale Einstellungen,
-   Bildschirmdefinitionen bzw. Bildschirmprofile,
-   mehrere Bildschirmprofile mit eindeutigen IDs und Namen,
-   explizite Zuordnung physischer Monitore zu Bildschirmprofilen,
-   die ID des globalen Standardprofils, das als Fallback für nicht
    explizit zugeordnete Monitore dient,
-   Zonen mit eindeutiger ID und relativer Geometrie,
-   Zuordnung von Zonen zu Bildschirmen oder Profilen,
-   Overlay-Einstellungen, soweit diese konfigurierbar sein sollen.
    Animations- oder Übergangseinstellungen sind nicht vorgesehen, da
    Animationen grundsätzlich ausgeschlossen sind.

Das JSON-Datenmodell enthält keine Gap-/Spacing-Eigenschaft für Zonen.
Es muss überlappende Zonen zulassen. Bildschirmprofile enthalten die
Zonenlayouts; physische Monitore verweisen auf ein Profil. Die globale
Konfiguration legt genau ein Standardprofil fest. Space-spezifische
Profil- oder Zonenüberschreibungen sind nicht vorgesehen.

Anforderungen an die Konfiguration:

-   Validierung beim Laden,
-   verständliche Fehlermeldungen,
-   sichere Behandlung ungültiger oder inkompatibler Konfigurationen,
-   definierte Standardwerte,
-   Migrationsstrategie bei späteren Schemaänderungen,
-   keine stillschweigende Zerstörung einer fehlerhaften
    Konfigurationsdatei.

## 4. Nichtfunktionale Anforderungen

-   **Minimalistisch:** Nur Funktionen implementieren, die für den
    definierten Kernumfang erforderlich sind.
-   **Zuverlässigkeit – höchste Priorität:** Fensterpositionierung,
    Bildschirm- und Profilzuordnung sowie Drag-/Mouse-Up-Erkennung müssen
    reproduzierbar und vorhersehbar funktionieren. Zuverlässigkeit hat
    Vorrang vor optischen Effekten, zusätzlichen Funktionen und nicht
    notwendigen Optimierungen. Bei nicht eindeutigem Zustand muss die App
    sicher abbrechen, statt eine falsche Zone oder ein falsches Fenster zu
    verändern.
-   **Keine Animationen:** Die Anwendung enthält keinerlei Animationen,
    animierte Übergänge, Fade-/Slide-Effekte, Spring-Effekte oder
    Bewegungsinterpolation. Zustandswechsel, Overlay-Anzeige,
    Overlay-Hervorhebung, Monitorwechsel sowie Ein- und Ausblenden erfolgen
    unmittelbar. Diese Vorgabe gilt für den Zone Editor und den Window
    Manager gleichermaßen.
-   **macOS-nativ:** Bedienung und technische Umsetzung sollen sich
    sinnvoll in macOS integrieren.
-   **Wartbar:** Konfiguration, Bildschirm-Erkennung, Zonenlogik und
    Fenstersteuerung sollen klar getrennte Verantwortlichkeiten
    besitzen.
-   **Testbar:** Kernlogik soll möglichst unabhängig von macOS-UI- und
    Fenster-APIs getestet werden können.
-   **Privater Einsatz:** Die Anwendung ist für den Eigengebrauch auf den
    eigenen Macs konzipiert. Öffentliche Veröffentlichung und breite
    Kompatibilität mit älteren macOS-Versionen sind keine Ziele.
-   **Datenschutz:** Keine Netzwerkverbindung, Cloud-Synchronisierung,
    Benutzerkonten oder Telemetrie, sofern dies nicht ausdrücklich später
    beschlossen wird. Konfigurationen bleiben lokal auf dem Gerät.
-   **Robust:** Fehlerhafte Konfigurationen, Bildschirmwechsel und nicht
    unterstützte Fenster sollen kontrolliert behandelt werden.

## 5. Technische Leitplanken und offene Entscheidungen

Die Anforderungen sind nach ihrem Entscheidungsstatus getrennt.
Die bereits entschiedenen Punkte sind verbindlich und sollen nicht ohne
Rücksprache geändert werden.

**Verbindlich entschieden:**

-   **macOS-Zielversion:** Ausschließlich die zum Beginn der Implementierung
    aktuelle stabile macOS-Version. Ältere Versionen müssen nicht unterstützt
    werden. Der Coding-Agent muss die dann aktuelle Version anhand offizieller
    Apple-Informationen verifizieren und Deployment Target sowie Testumgebung
    entsprechend festlegen.
-   **Nutzung und Verteilung:** Privater Einsatz auf den eigenen Macs.
    Keine öffentliche Veröffentlichung und keine Mac-App-Store-Verteilung
    als MVP-Ziel. Die lokale Installation soll möglichst unkompliziert sein;
    notwendige Signierungs-, Gatekeeper- und Berechtigungsanforderungen
    müssen dennoch geprüft und dokumentiert werden.
-   **Zielgeräte:** Privates MacBook und Arbeits-MacBook. Der Build erfolgt
    vorzugsweise auf dem Arbeits-MacBook und muss als übertragbares Release-
    Paket für beide Geräte bereitgestellt werden. Die Architektur und der
    Build-Prozess müssen die Prozessorarchitektur beider Macs berücksichtigen
    (Apple Silicon).
-   **Apple-Developer-Mitgliedschaft:** Es besteht keine kostenpflichtige
    Mitgliedschaft im Apple Developer Program und es ist keine solche
    Mitgliedschaft als Voraussetzung für das MVP vorgesehen. Xcode und der
    lokale macOS-Build sollen ohne kostenpflichtige Mitgliedschaft nutzbar
    sein. Ein Developer-ID-Zertifikat und Apple-Notarisierung werden daher
    nicht vorausgesetzt.
-   **Signierung für private Nutzung:** Der Coding-Agent muss einen
    reproduzierbaren lokalen Signierungsprozess ohne Developer-ID-Zertifikat
    untersuchen und dokumentieren. Bevorzugt wird eine stabile lokale
    Code-Signing-Identität (beispielsweise ein selbstsigniertes
    Code-Signing-Zertifikat), damit macOS die App-Identität über Updates
    möglichst zuverlässig wiedererkennt. Eine reine Ad-hoc-Signierung
    („Sign to Run Locally“) darf nicht ungeprüft als Update-Strategie
    vorausgesetzt werden, da ihre Code-Identität an einen konkreten Build
    gebunden sein kann.
-   **Gatekeeper:** Da kein Developer-ID-Zertifikat und keine Notarisierung
    vorausgesetzt werden, muss die Installationsanleitung den von macOS
    vorgesehenen einmaligen manuellen Freigabeweg für eine selbst erstellte
    App dokumentieren (Systemeinstellungen → Datenschutz & Sicherheit →
    „Dennoch öffnen“ / „Open Anyway“, sofern verfügbar). Gatekeeper oder
    Systemintegritätsschutz dürfen nicht global deaktiviert werden.
-   **Berechtigungen:** Fensterverwaltung benötigt voraussichtlich die
    Bedienungshilfen-Berechtigung (Accessibility); für die Erkennung globaler
    Zieh-/Mausereignisse kann abhängig von der gewählten Implementierung eine
    zusätzliche Berechtigung wie Eingabeüberwachung (Input Monitoring)
    erforderlich sein. Der Window Manager muss die benötigten Berechtigungen
    beim Start prüfen und den Nutzer je Berechtigung mit verständlichen
    Anweisungen zur manuellen Freigabe führen. Jede Berechtigung muss auf
    jedem Mac separat erteilt werden.
-   **Arbeits-MacBook:** Vor der Installation muss geprüft werden, ob das
    Gerät durch MDM- oder Unternehmensrichtlinien verwaltet wird und ob diese
    das Starten selbst erstellter Apps, Gatekeeper-Ausnahmen, Xcode-Builds
    oder das Erteilen der erforderlichen Datenschutzberechtigungen erlauben.
    Unternehmensrichtlinien dürfen nicht umgangen werden. Wenn eine
    Richtlinie eine erforderliche Berechtigung blockiert, muss die App dies
    klar anzeigen und eine Freigabe durch die zuständige IT als Voraussetzung
    benennen.
-   **Fester App-Pfad und Bundle-IDs:** Beide Anwendungen benötigen stabile,
    eindeutige Bundle-IDs. Für die lokale Installation ist ein fester Pfad
    (beispielsweise `~/Applications/`) vorzusehen. Der Build-/Update-Prozess
    soll App-Pfad, Bundle-ID und Signierungsidentität stabil halten, damit
    macOS-Datenschutzfreigaben bei Updates möglichst erhalten bleiben.
-   **Anwendungen:** Zwei eigenständige Anwendungen: Zone Editor und
    Window Manager.
-   **Koordinaten:** Relative, normalisierte Koordinaten bezogen auf die
    jeweilige Bildschirmfläche.
-   **Monitorbindung:** Physische Monitore werden über eine möglichst
    stabile Gerätekennung erkannt und einem Bildschirmprofil zugeordnet;
    die Zuordnung ist nicht an die momentane Position oder Reihenfolge
    gebunden.
-   **Zonenabstände:** Es gibt keine automatisch eingefügten Gaps oder
    Abstände zwischen Zonen. Zonengeometrien werden exakt so angewendet,
    wie sie im Editor definiert wurden.
-   **Zuverlässigkeit:** Sie ist die höchste Produktpriorität und hat
    Vorrang vor visueller Gestaltung, Animationen, Zusatzfunktionen und
    nicht notwendigen Optimierungen. Bei unklarer Fenster-/Monitor-/Zonen-
    Zuordnung wird nicht geraten; das Snapping wird kontrolliert abgebrochen.
-   **Animationen:** Die Anwendung enthält keine Animationen und keine
    animierten Übergänge. Das Overlay erscheint, verschwindet, wechselt
    zwischen Monitoren und hebt Zonen unmittelbar und ohne Fade-, Slide-,
    Spring- oder Interpolationseffekte hervor.
-   **Überlappende Zonen:** Zonen dürfen sich überlappen. Das Overlay
    muss eine eindeutige Auswahl ermöglichen, wenn mehrere Zonen zugleich
    unter dem Cursor liegen; die konkrete Interaktion ist in der
    UX-/Architekturphase festzulegen.
-   **Zuverlässigkeit:** Sie ist die oberste Qualitätsanforderung. Bei
    nicht eindeutigem Ziel-Fenster, Zielmonitor, Mouse-Up-Ereignis oder
    Zonen-Kandidat darf kein willkürliches Snapping erfolgen. Die App muss
    den Vorgang sicher abbrechen und das Fenster möglichst unverändert lassen.
-   **Keine Animationen:** Sämtliche Animationen und animierten Übergänge
    sind ausgeschlossen. Alle UI- und Overlay-Zustandswechsel erfolgen
    unmittelbar und ohne visuelle Bewegungseffekte.
-   **Bildschirmprofile:** Nutzer können mehrere Bildschirmprofile
    erstellen. Physische Monitore werden explizit einem Profil
    zugeordnet. Genau ein Profil kann global als Standardprofil markiert
    werden. Monitore ohne explizite Profilzuordnung verwenden dieses
    Standardprofil. Die Wiederverwendung desselben Profils für mehrere
    Monitore ist eine vorläufige Datenmodellannahme, die in der
    Architekturphase bestätigt werden soll.
-   **Virtuelle Schreibtische (Spaces):** Alle Spaces eines physischen
    Monitors verwenden immer dieselbe Zonenkonfiguration. Es gibt keine
    separaten Profile oder Zonenlayouts pro Space.
-   **Fensterablage:** Während des Ziehens zeigt das Overlay die
    auswählbaren Zonen. Das Fenster wird erst beim Loslassen der
    Maustaste in die zuletzt ausgewählte Zone positioniert; während des
    Ziehens findet kein laufendes Snapping statt.
-   **Interaktion:** Beim Ziehen eines Fensters wird ein dezentes,
    unaufdringliches Overlay mit den verfügbaren Zonen angezeigt. Das
    Overlay erscheint, aktualisiert sich und verschwindet ohne Animationen
    oder animierte Übergänge.
-   **Monitorwechsel während des Ziehens:** Beim Übergang auf einen
    anderen Bildschirm wechselt das Overlay unmittelbar auf die Zonen
    dieses Zielbildschirms.
-   **Konfigurationsformat:** JSON.
-   **MVP-Umfang:** siehe Abschnitt 9.

**Noch offen und vor der Implementierung zu klären:**

-   Erforderliche macOS-Berechtigungen, insbesondere
    Bedienungshilfen/Accessibility und gegebenenfalls weitere Berechtigungen.
-   Verhalten bei Vollbildfenstern und minimierten Fenstern.
-   Unterstützung von Stage Manager.
-   Verhalten beim Verschieben eines Fensters zwischen Spaces. Unabhängig
    davon gilt verbindlich: Alle Spaces desselben physischen Monitors
    verwenden dasselbe Profil und Zonenlayout.
-   Verhalten bei Monitoren, deren Hardwarekennung nicht eindeutig
    ermittelt werden kann.
-   Auswahlverhalten im Overlay, wenn sich mehrere Zonen überlappen und
    der Cursor in mehr als einer Zone liegt.
-   Ob das Overlay weitere optionale Darstellungsparameter wie Deckkraft
    oder Hervorhebungsstil in der JSON-Konfiguration anbieten soll.
-   **Vorläufige Datenmodellannahme:** Ein Bildschirmprofil kann mehreren
    physischen Monitoren zugeordnet werden. Diese Wiederverwendbarkeit
    soll in der Architekturphase bestätigt werden.
-   **Technologie-Baseline:** Der manuelle Test des Swift/AppKit-Prototyps
    zum Erkennen sowie Ändern der Position und Größe fremder Fenster wurde
    vom Auftraggeber als erfolgreich bestätigt. Für den MVP ist deshalb
    Swift mit AppKit (und SwiftUI, wo es für reguläre Oberflächen sinnvoll
    ist) die bevorzugte Implementierungsbasis. Die konkrete Aufteilung
    zwischen AppKit und SwiftUI wird in der Architekturphase dokumentiert.


Vor einer technischen Festlegung sollen die relevanten macOS-APIs und
deren Einschränkungen geprüft und dokumentiert werden. Insbesondere darf
nicht angenommen werden, dass macOS beliebige Fenster ohne
Berechtigungen verschieben oder skalieren lässt.

## 6. Build, Signierung und Installation auf zwei Macs

Dieser Abschnitt ist eine verbindliche Produkt- und Betriebsanforderung.
Der Coding-Agent muss die konkreten Schritte für die zum Entwicklungsstart
aktuelle stabile macOS-Version verifizieren und als `BUILDING.md` sowie
`INSTALLATION.md` dokumentieren.

### 6.1 Ziel-Workflow

1. Quellcode und Xcode-Projekt werden auf dem Arbeits-MacBook entwickelt und
   gebaut, sofern die dortigen Unternehmensrichtlinien dies erlauben.
2. Der Build erzeugt die beiden Apps (Zone Editor und Window Manager) als
   klar versioniertes, übertragbares Release-Paket, beispielsweise eine
   ZIP-Datei mit den `.app`-Bundles.
3. Das Release-Paket kann auf das private MacBook übertragen und dort ohne
   erneuten Build installiert werden. Es muss ebenso auf dem Arbeits-MacBook
   installierbar sein.
4. Beide Macs installieren die Apps an einem dokumentierten, stabilen Ort
   (bevorzugt `~/Applications/`, sofern die Umgebung nichts anderes verlangt).
5. JSON-Konfigurationen können über Import/Export manuell zwischen den Macs
   übertragen werden. Es gibt keine automatische Cloud- oder Netzwerk-Sync.

### 6.2 Build ohne kostenpflichtige Developer-Mitgliedschaft

- Der Build darf keine kostenpflichtige Apple-Developer-Mitgliedschaft als
  Voraussetzung haben.
- Der Coding-Agent muss prüfen, ob die benötigten macOS-APIs und
  Berechtigungen ohne Apple-spezifische, provisioningpflichtige Entitlements
  umgesetzt werden können. Falls ein Entitlement eine Mitgliedschaft oder
  ein Apple-Ausstellerzertifikat erfordert, ist dies vor der Implementierung
  offenzulegen und eine Alternative vorzuschlagen.
- Der Release-Build muss lokal reproduzierbar sein; Build-Schritte und
  erforderliche Xcode-Versionen sind festzuhalten.
- Die CPU-Architektur beider Zielgeräte ist zu ermitteln. Es ist ein
  Universal-Build oder – falls technisch sinnvoller – je ein eigener Build
  für die tatsächlich vorhandenen Architekturen zu erzeugen.

### 6.3 Code-Signing und Datenschutzberechtigungen

- Die App muss eine stabile Bundle-ID und eine möglichst stabile
  Code-Signing-Identität über Updates hinweg behalten.
- Der Coding-Agent soll eine lokale, selbst verwaltete
  Code-Signing-Identität als bevorzugte Option für private Builds prüfen.
  Falls dieselbe Identität auf beiden Macs verwendet wird, muss der private
  Schlüssel sicher und bewusst auf beide Geräte übertragen werden; alternativ
  sind getrennte lokale Identitäten mit separater Berechtigungsfreigabe zu
  dokumentieren.
- Ad-hoc-Signierung darf für schnelle Debug-Builds genutzt werden, soll aber
  nicht ohne Tests für den dauerhaften Release-/Update-Prozess verwendet
  werden. Der Agent muss nachweisen, ob Accessibility- und Input-Monitoring-
  Freigaben nach einem App-Update erhalten bleiben.
- Datenschutzfreigaben werden auf jedem Mac durch den Nutzer selbst in den
  macOS-Systemeinstellungen erteilt. Die App darf keine Freigaben umgehen,
  automatisieren oder stillschweigend voraussetzen.
- Nach einem Update muss die App prüfen, ob die notwendigen Freigaben noch
  gültig sind, und andernfalls auf die korrekte Systemeinstellungsseite
  hinweisen.

### 6.4 Gatekeeper und Unternehmensverwaltung

- Ohne Developer-ID-Signierung und Notarisierung kann macOS beim ersten
  Start eine manuelle Bestätigung verlangen. Die Installationsanleitung muss
  diesen Ablauf erklären und ausdrücklich darauf hinweisen, dass der Nutzer
  nur selbst gebaute bzw. selbst verifizierte Artefakte freigeben soll.
- Sicherheitsfunktionen wie Gatekeeper und System Integrity Protection
  dürfen nicht global deaktiviert werden.
- Die App darf keine Unternehmensrichtlinien oder MDM-Einschränkungen
  umgehen. Ist der Arbeits-Mac verwaltet und blockiert die Richtlinie eine
  Installation oder eine erforderliche Datenschutzberechtigung, muss dies
  als externe Voraussetzung dokumentiert werden.
- Der Agent muss einen manuellen Vorab-Check bereitstellen, mit dem der
  Nutzer feststellen kann, ob Xcode, lokale Builds, das Starten der App und
  die erforderlichen Berechtigungen auf dem Arbeits-Mac möglich sind.

### 6.5 Abnahmekriterien für den Zwei-Mac-Betrieb

- Beide Apps können auf dem Arbeits-MacBook ohne kostenpflichtige
  Developer-Mitgliedschaft gebaut werden.
- Das erzeugte Release-Paket kann auf beiden Macs installiert und gestartet
  werden, soweit die jeweilige macOS-/Unternehmensrichtlinie es zulässt.
- Die erforderlichen Berechtigungen können auf beiden Macs separat erteilt
  und vom Window Manager korrekt erkannt werden.
- Ein normales App-Update führt nicht unnötig zum Verlust der bereits
  erteilten Berechtigungen; verbleibende Einschränkungen sind dokumentiert.
- Ein JSON-Profil kann manuell von einem Mac exportiert und auf dem anderen
  importiert werden. Monitorzuordnungen werden auf dem Zielgerät anhand der
  dort erkannten physischen Monitore überprüft und können angepasst werden.
- Wenn eine Unternehmensrichtlinie die Ausführung oder notwendige
  Berechtigungen verhindert, zeigt die Dokumentation den konkreten Blocker
  und die erforderliche IT-Freigabe an, statt eine Umgehung vorzuschlagen.

### 6.6 Ergebnis des ersten technischen Machbarkeitstests (Swift / AppKit)

Ein minimaler Testprototyp `WindowMoveTest` wurde als native macOS-App in
Swift und AppKit erstellt und vom Auftraggeber auf dem Arbeits-MacBook
manuell getestet. Der Auftraggeber hat bestätigt, dass das Programm läuft.
Der Prototyp wurde gezielt dafür erstellt, fremde Anwendungsfenster über
die macOS Accessibility API zu finden, deren Geometrie auszulesen und
Position sowie Größe zu verändern.

**Als erfolgreich bestätigt:**

- Der Swift-Prototyp lässt sich auf dem Arbeits-MacBook bauen und starten.
- Der grundlegende Test-Workflow zum Ändern der Position und Größe eines
  fremden Fensters funktioniert im getesteten Umfeld.
- Die macOS Accessibility API ist für die grundlegende Fenstersteuerung
  im Projektkontext praktisch nutzbar

**Noch nicht durch diesen Test nachgewiesen:**

- zuverlässige Erkennung und dauerhafte Identifikation mehrerer physischer
  Monitore,
- Anzeige und Aktualisierung eines globalen Overlays während des Ziehens,
- sofortiger Overlay-Wechsel zwischen Monitoren,
- zuverlässige Erkennung von Mouse-Down, Drag und Mouse-Up über alle
  relevanten Anwendungen hinweg,
- Verhalten mit Spaces, Vollbildfenstern, Stage Manager und nicht
  unterstützten Fenstern,
- Erhalt der Privacy-Berechtigungen über mehrere Updates hinweg,
- Ausführung unter den konkreten MDM- und Sicherheitsrichtlinien des
  Arbeitsgeräts nach weiteren Builds.

Die erfolgreiche Ausführung des Testprogramms darf daher nicht als Beleg
für die bereits gelöste Multi-Monitor- oder Overlay-Funktion interpretiert
werden. Diese Aspekte benötigen eigene Prototypen und Akzeptanztests.

**Technische Entscheidung für den nächsten Entwicklungsschritt:**

1. Die weitere Entwicklung des MVP erfolgt bevorzugt mit **Swift und
   AppKit**. AppKit wird insbesondere für Fensterverwaltung, Overlay-
   Fenster, Event-Verarbeitung und die Integration der Accessibility API
   eingesetzt.
2. **SwiftUI** kann für gewöhnliche Einstellungs- und Editor-Oberflächen
   verwendet werden, sofern sich die benötigte Interaktion damit ohne
   unnötige Komplexität umsetzen lässt.
3. Zonen-Geometrie, Profilzuordnung und JSON-Verarbeitung können zunächst ebenfalls in
   Swift implementiert werden. Eine spätere Auslagerung ist nur bei einem
   konkreten technischen Nutzen vorzusehen.
4. Kein Sprachwechsel darf als Möglichkeit dargestellt oder verwendet
   werden, Gatekeeper, Code-Signing, Accessibility-/Input-Monitoring-
   Freigaben oder Unternehmensverwaltung (MDM) zu umgehen. Diese Regeln
   gelten unabhängig von der Programmiersprache.

**Nachweis und Dokumentation:** Der Coding-Agent soll den bestehenden
`WindowMoveTest`-Prototyp und dessen Erkenntnisse als technischen
Ausgangspunkt dokumentieren. Vorhandene Quellcode- und Build-Anweisungen
sollen im Repository abgelegt werden. Für den manuellen Test ist ein
Testprotokoll mit folgenden Angaben zu ergänzen, soweit beim ursprünglichen
Test bekannt: macOS-Version, Mac-Modell/Architektur, getestete Ziel-App,
welche Fensteroperationen erfolgreich waren und welche Berechtigungen
erteilt wurden. Unbekannte Angaben sind als „nicht dokumentiert“ zu
kennzeichnen und dürfen nicht erfunden werden.

**Nächster technischer Nachweis:** Als nächstes ist ein separater
Multi-Monitor-/Overlay-Prototyp zu erstellen. Er soll aktive Displays
auflisten, deren globale Koordinaten darstellen, beim Ziehen eines
Fensters das passende Overlay auf dem Zielmonitor zeigen und beim
Mouse-Up die Zone über Accessibility anwenden. Erst wenn diese Risiken
getestet sind, soll der vollständige Window Manager umgesetzt werden.

## 7. Vorgeschlagener Spec-Driven-Development-Prozess

Arbeite in klar getrennten Phasen. Beginne nicht direkt mit der
vollständigen Implementierung.

### Phase 1: Discovery und Anforderungsklärung

-   Offene Produktentscheidungen mit dem Auftraggeber klären.
-   Begriffe wie physischer Monitor, Bildschirmprofil, Standardprofil,
    Zone und Fensterzuweisung eindeutig definieren.
-   MVP-Umfang und explizite Nicht-Ziele festlegen.
-   Technische Risiken und macOS-Einschränkungen identifizieren.

**Ergebnis:** `spec/requirements.md`

### Phase 2: Architektur und Datenmodell

-   Komponenten und Verantwortlichkeiten definieren.
-   Datenmodell für Bildschirme, Profile, Zonen und Konfiguration
    entwerfen.
-   Konfigurationsformat und Schema festlegen.
-   Bildschirmidentifikation und Fallback-Regeln spezifizieren.
-   Technische Entscheidungen in Architecture Decision Records (ADRs)
    dokumentieren.

**Ergebnisse:** - `spec/architecture.md` -
`spec/configuration-schema.md` - `spec/decisions/`

### Phase 3: Verhalten und Akzeptanzkriterien

Für jede Funktion müssen überprüfbare Akzeptanzkriterien erstellt
werden.

Mindestens abzudeckende Szenarien:

-   Ein einzelner Bildschirm mit mehreren Zonen.
-   Zwei oder mehr physische Bildschirme mit unterschiedlichen
    Zonenkonfigurationen.
-   Dieselben Bildschirme werden nach einem Neustart oder nach einer
    Änderung ihrer Anordnung wiedererkannt, auch wenn sich ihre
    Bildschirmposition oder Reihenfolge ändert.
-   Mehrere Bildschirmprofile, von denen eines als globales
    Standardprofil festgelegt ist.
-   Ein physischer Monitor mit expliziter Profilzuordnung verwendet
    dieses Profil.
-   Ein Monitor ohne explizite Zuordnung verwendet das globale
    Standardprofil.
-   Ein Profil kann mehreren physischen Monitoren zugeordnet werden.
-   Eine explizite Profilzuordnung hat Vorrang vor dem Standardprofil.
-   Ein konfigurierter Bildschirm ist nicht angeschlossen.
-   Ein Bildschirm wird entfernt oder hinzugefügt.
-   Ein gezogenes Fenster wechselt von einem Monitor auf einen anderen
    und das Overlay zeigt unmittelbar die Zonen des Zielmonitors bzw.
    seines zugeordneten Profils.
-   Ein Fenster wird während des Ziehens über eine Zone bewegt, aber
    erst beim Loslassen der Maustaste positioniert.
-   Überlappende Zonen werden im Editor und in der JSON-Konfiguration
    korrekt unterstützt.
-   Befindet sich der Cursor beim Ziehen über mehreren überlappenden
    Zonen, kann der Nutzer die Zielzone eindeutig auswählen.
-   Der Wechsel zwischen Spaces desselben physischen Monitors ändert
    das verwendete Bildschirmprofil und Zonenlayout nicht.
-   Auflösung oder Skalierung eines Bildschirms ändert sich.
-   Benachbarte Zonen ohne Gaps werden pixel-/pointgenau gemäß ihrer
    relativen Koordinaten angewendet.
-   Die Konfigurationsdatei ist ungültig oder stammt aus einer
    inkompatiblen Version.
-   Ein Fenster kann nicht wie gewünscht verschoben oder skaliert
    werden.

**Ergebnis:** `spec/acceptance-criteria.md`

### Phase 4: Implementierungsplanung

-   Anforderungen in kleine, unabhängig überprüfbare Arbeitspakete
    aufteilen.
-   Abhängigkeiten und Reihenfolge festlegen.
-   Für jedes Arbeitspaket Definition of Done und Tests festlegen.
-   Erst nach Freigabe der Spezifikation mit der Umsetzung beginnen.

**Ergebnis:** `spec/implementation-plan.md`

### Phase 5: Iterative Umsetzung

Für jedes Arbeitspaket:

1.  Zugehörige Spezifikation lesen.
2.  Implementierung auf die Anforderungen begrenzen.
3.  Tests ergänzen bzw. ausführen.
4.  Akzeptanzkriterien überprüfen.
5.  Dokumentation und Spezifikation aktualisieren, falls eine begründete
    Änderung nötig ist.
6.  Abweichungen und offene Fragen dokumentieren.

Keine nicht spezifizierten Funktionen hinzufügen. Bei widersprüchlichen
oder unklaren Anforderungen zuerst nachfragen, statt eigenständig
weitreichende Produktentscheidungen zu treffen.

## 8. Qualitäts- und Teststrategie

Die Spezifikation soll mindestens folgende Testebenen vorsehen:

-   Unit-Tests für Geometrie- und Zonenberechnung.
-   Unit-Tests für Konfigurationsvalidierung und Bildschirm-Matching.
-   Integrationstests für das Laden und Anwenden von Konfigurationen.
-   Manuelle Tests auf macOS mit unterschiedlichen
    Bildschirmkonfigurationen.
-   Tests für Fehlerfälle und Berechtigungen.
-   Zuverlässigkeitstests für wiederholtes Ziehen, Monitorwechsel,
    Mouse-Up-Erkennung, überlappende Zonen, nicht verfügbare Fenster und
    wechselnde Display-Konfigurationen.
-   Tests, die sicherstellen, dass bei unklaren oder fehlenden Ereignissen
    kein falsches Fenster-Snapping erfolgt.
-   Visuelle Prüfung bzw. automatisierte UI-Prüfung, dass keine Animationen
    oder animierten Übergänge vorhanden sind.

Geometrie-Tests sollen unter anderem Randbedingungen, Skalierung,
unterschiedliche Auflösungen und Koordinatenursprünge berücksichtigen.

## 9. Vorläufige Projektstruktur

Die folgende Struktur ist ein Vorschlag und darf nach der
Architekturentscheidung angepasst werden:

``` text
project/
├── README.md
├── spec/
│   ├── requirements.md
│   ├── architecture.md
│   ├── configuration-schema.md
│   ├── acceptance-criteria.md
│   ├── implementation-plan.md
│   └── decisions/
├── config/
│   └── example-config.json
├── apps/
│   ├── zone-editor/
│   └── window-manager/
└── tests/
```

## 10. Vereinbarter MVP-Umfang

Die folgenden Funktionen sind für das MVP vorgesehen:

| Funktion | Umfang im MVP |
|---|---|
| Zonen visuell erstellen und bearbeiten | Ja |
| Mehrere physische Monitore | Ja |
| Mehrere Bildschirmprofile | Ja |
| Profilzuordnung pro physischem Monitor | Ja |
| Globales Standardprofil als Fallback | Ja |
| Überlappende Zonen | Ja |
| Einheitliches Zonenlayout über alle Spaces eines Monitors | Ja |
| Fenster per Overlay einer Zone zuweisen (Snapping beim Loslassen) | Ja |
| Layouts exportieren und importieren | Ja |
| Automatisches Snapping ohne Overlay | Nein, nicht Bestandteil des MVP |
| Cloud-Synchronisierung | Nein |
| Telemetrie | Nein |

Die Funktionen sollen bewusst auf den Kern-Workflow begrenzt bleiben.
Zuverlässigkeit hat Vorrang vor zusätzlichem Umfang oder visuellen Effekten;
Animationen sind vollständig ausgeschlossen. Der Kern-Workflow besteht aus:
Bildschirmprofile erstellen, diese physischen Monitoren zuordnen, ein
globales Standardprofil festlegen, Zonen visuell definieren (einschließlich
overlappender Zonen), die Konfiguration speichern, beim Ziehen eines
Fensters das passende Overlay anzeigen und das Fenster erst beim Loslassen
in der gewählten Zone positionieren. Alle Spaces desselben Monitors
verwenden dabei dasselbe Profil und Zonenlayout.

## 11. Definition of Done für das MVP

Das MVP gilt erst dann als abgeschlossen, wenn:

-   Zonen über das vorgesehene Hilfsprogramm definiert werden können.
-   Das Hilfsprogramm eine gültige JSON-Konfigurationsdatei erzeugt.
-   Die macOS-Anwendung die Konfiguration validiert und lädt.
-   Mehrere Bildschirme zuverlässig erkannt und zugeordnet werden.
-   Mehrere Bildschirmprofile können erstellt und physischen Monitoren
    zugeordnet werden.
-   Das globale Standardprofil wird für Monitore ohne explizite
    Profilzuordnung verwendet; explizite Zuordnungen haben Vorrang.
-   Alle Spaces desselben physischen Monitors verwenden dasselbe
    Bildschirmprofil und Zonenlayout.
-   Beim Ziehen eines Fensters ein dezentes, unaufdringliches
    Zonen-Overlay unmittelbar und ohne Animation erscheint.
-   Das Overlay beim Wechsel eines gezogenen Fensters auf einen anderen
    Monitor unmittelbar die Zonen des Zielmonitors anzeigt.
-   Eine ausgewählte Zone das Fenster erst beim Loslassen der Maustaste
    korrekt positioniert und skaliert; es werden keine zusätzlichen Gaps
    eingefügt.
-   Überlappende Zonen im Editor, in der Konfiguration und im Overlay
    unterstützt werden und die Auswahl bei Überlappungen eindeutig ist.
-   Bildschirmwechsel und ungültige Konfigurationen kontrolliert
    behandelt werden.
-   Bei nicht eindeutiger Fenster-, Monitor- oder Zonenerkennung kein
    falsches Snapping ausgeführt wird.
-   Alle UI- und Overlay-Zustandswechsel ohne Animationen oder animierte
    Übergänge erfolgen.
-   Die wesentlichen Akzeptanzkriterien durch Tests oder dokumentierte
    manuelle Tests nachgewiesen sind.

## 12. Noch offene Fragen vor der finalen Spezifikation

Die wesentlichen Produktentscheidungen sind getroffen. Für die
Architektur- und UX-Spezifikation bleiben insbesondere folgende Details
zu klären. Der Coding-Agent soll begründete Vorschläge mit Alternativen
vorlegen, statt Annahmen als Anforderungen auszugeben.

1. **Monitor ohne stabile Hardwarekennung:** Wie soll der Nutzer einen
   Monitor manuell zuordnen können, wenn macOS keine eindeutige
   Seriennummer oder stabile Hardwarekennung bereitstellt? Welche
   Fallback-Kennung und welcher manuelle Auswahlprozess sind robust?
2. **Überlappende Zonen im Overlay:** Wie soll die Zielzone ausgewählt
   werden, wenn der Cursor gleichzeitig innerhalb mehrerer überlappender
   Zonen liegt (zum Beispiel durch Auswahlpriorität, Zyklus/Wechsel oder
   eine kleine Auswahlhilfe)? Überlappungen selbst sind ausdrücklich
   erlaubt und dürfen nicht durch Validierung verhindert werden.
3. **macOS-Sonderfälle:** Welches Verhalten ist für Vollbildfenster und
   Stage Manager vorgesehen? Die Space-Regel ist bereits festgelegt:
   Alle Spaces desselben physischen Monitors verwenden dasselbe Profil
   und Zonenlayout.
4. **Overlay-Konfiguration:** Reicht ein fest definierter dezenter Stil
   oder soll der Nutzer Deckkraft und Hervorhebungsstil in der App bzw.
   JSON-Datei anpassen können?
5. **Profilverwaltung:** Soll die Zuordnung eines physischen Monitors zu
   einem Profil ausschließlich im Zone Editor erfolgen, oder soll der
   Window Manager ebenfalls einen schnellen Wechsel ermöglichen?

Bereits entschiedene Punkte – insbesondere relative Koordinaten,
Monitorbindung an physische Geräte, mehrere Profile mit einem globalen
Standardprofil, erlaubte Überlappungen, keine Gaps, einheitliche
Zonenkonfiguration über alle Spaces eines Monitors, dezentes Overlay,
unmittelbarer Overlay-Wechsel beim Monitorübergang, Snapping erst beim
Loslassen der Maustaste und JSON – dürfen nicht erneut als offene Fragen
gestellt werden.

## 13. Arbeitsanweisung an den Coding-Agent

Du bist ein erfahrener macOS- und Softwarearchitektur-Engineer. Setze
dieses Projekt strikt spezifikationsgetrieben um.

Beginne mit Phase 1. Die in diesem Dokument als entschieden markierten
Punkte sind verbindliche Produktanforderungen und sollen nicht erneut
abgefragt werden. Stelle gezielte Rückfragen nur zu den noch offenen
Produktentscheidungen. Fasse Antworten als Anforderungen zusammen und
kennzeichne Annahmen ausdrücklich. Erstelle keine vollständige
Implementierung, bevor MVP-Umfang, Datenmodell, Bildschirmzuordnung,
Koordinatensystem und Overlay-Verhalten spezifiziert und bestätigt wurden.

Der bereits erfolgreich getestete Swift/AppKit-Fenstersteuerungs-Prototyp
ist als vorhandener Machbarkeitsnachweis zu berücksichtigen. 
Setze die weitere technische Vorprüfung mit Swift und AppKit fort und
konzentriere sie auf die noch unbewiesenen Risiken (insbesondere globales
Drag-Tracking, Multi-Monitor-Overlay und Mouse-Up-Snapping).

Wenn technische Einschränkungen von macOS eine gewünschte Funktion
verhindern oder einschränken, erkläre das konkret und schlage
praktikable Alternativen vor. Triff keine stillen Annahmen. Halte
Spezifikation, Architektur, Tests und Implementierung konsistent.
