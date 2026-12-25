# Scrapforge v0.2

Ein modularer Roguelike-Survivor: Der Mech stampft durch eine Ruinenstadt, reißt die letzten Häuser ein, feuert automatisch und sammelt Schrott für Aufstiege und Beutekisten. Wähle Waffen- und Support-Module, schalte **Waffen-Evolutionen** (wie Schwarm-Werfer, Vulcan, Prisma-Laser, Inferno, Singularität, Bastion-Schild oder Drohnen-Schwarm) frei und stelle dich Elitegegnern sowie dem Boss nach fünf Minuten Einsatzzeit.

Gebäude halten Schüsse auf, zeigen Treffer und brechen Stück für Stück zusammen. Elitegegner tragen ab und zu einen Sprengkopf: Wer ihn einsammelt, startet eine Atomrakete, die den ganzen Schwarm auslöscht.

Fällt der Mech aus, ist der Einsatz nicht vorbei: Mit einem schnellen Tastendruck springt der Pilot heraus und kämpft zu Fuß weiter. Auf der Karte findet er **Panzer** und Mechs zum Einsteigen, mit Glück einen legendären. Verloren ist erst, wenn der Pilot stirbt.

Im Hangar stehen zwei Piloten mit Training und Outfits, neun Lackierungen (vier davon freischaltbar), **dauerhafte Hangar-Upgrades** (Hüllen-Panzerung, Waffen-Kalibrierung, Servomotoren, Schrott-Recycler, Magnetfeld-Kern), Ziele & Freischaltungen sowie drei Arenen zur Auswahl: **Ruinenstadt**, Schrott-Halle und der freischaltbare **Verladehof** mit Nachtregen und dem Titan-Goliath. Das Ergebnis zeigt Statistiken und den fertigen Mech; ein Screenshot lässt sich im Godot-Benutzerordner speichern. Im Einstellungsmenü werden Grafikqualität, Lautstärke für Master, Musik und Effekte, Bildschirmwackeln und Vollbild gespeichert.

Mechs, Waffen, Gegner, Bosse, Stadt und Hangar sind eigene Modelle im gezeichneten Comic-Look. Sie entstehen per Skript in Blender, siehe [tools/blender/](tools/blender/README.md) und [tools/blender/sculpt/](tools/blender/sculpt/). Angaben zu verwendeten Fremdassets und ihren Lizenzen stehen in [CREDITS.md](CREDITS.md).

## Screenshots

| Schwarm in der Ruinenstadt | Boss: Apocalypse |
|---|---|
| ![Der Mech im Maschinenschwarm zwischen Hausruinen](docs/screenshots/schwarm.jpg) | ![Kampf gegen den Boss Apocalypse](docs/screenshots/boss.jpg) |
| **Der Mech reißt Häuser ein** | **Verladehof** |
| ![Der Mech bricht durch ein Haus](docs/screenshots/einsturz.jpg) | ![Verladehof bei Nacht](docs/screenshots/verladehof.jpg) |
| **Unterwegs im Panzer** | **Pilotin im Hangar** |
| ![Spähpanzer mit Kettenspuren im Gefecht](docs/screenshots/panzer.jpg) | ![Pilotin mit Training und Outfits](docs/screenshots/pilot.jpg) |
| **Hangar & dauerhafte Upgrades** | **Einsatzbericht** |
| ![Hangar mit Lackierungen und Upgrades](docs/screenshots/hangar.jpg) | ![Ergebnis mit Endkonfiguration des Mechs](docs/screenshots/ergebnis.jpg) |

## Neu in Phase 26

![Pilot und Pilotin mit dem Helm unter dem Arm](docs/screenshots/piloten.jpg)

| Befreite Soldaten kämpfen mit | Atompilz |
|---|---|
| ![Drei befreite Soldaten neben dem Mech](docs/screenshots/auftrag.jpg) | ![Atompilz über der Ruinenstadt](docs/screenshots/atompilz.jpg) |

- **Drei neue Zwischenaufträge:** Gefangene Soldaten befreien, die danach eine Weile mitkämpfen; feindliche Geschütztürme einnehmen, die dann auf den Schwarm schießen; einen Stützpunkt erobern, in dessen Kreis der Mech repariert wird.
- **Explosionen:** Feuerbälle, Druckwellen, Rauch und der Atompilz entstehen in einem eigenen Volumen-Renderer ([tools/effects/](tools/effects/)). Dazu fliegen Trümmer und Funken, der Boden wird versengt, Mündungsfeuer und Einschläge passen zur Waffe.
- **Piloten:** Neue Gesichter mit Haut, Bart und einzelnen Haarsträhnen, Anzüge mit echtem Faltenwurf, Staub und Abrieb. Im Hangar stehen beide locker mit dem Helm unter dem Arm.
- **Längerer Weg:** Dauerhafte Verbesserungen kosten mehr, und die beiden letzten Stufen verlangen einen Sieg auf HART und auf ALBTRAUM. NORMAL allein reicht nicht mehr für alles.
- **Behoben:** Fiel der Mech mitten im Feuern, konnte derselbe Tastendruck auf dem Endbildschirm sofort einen neuen Einsatz starten. Menüs warten jetzt, bis die Tasten losgelassen sind.

## Neu in Phase 25

![Einsatz planen mit Vorschau von Mech, Pilot und Arena](docs/screenshots/auswahl.jpg)

- **Einsatz planen:** Vor dem Start stehen drei Vorschauen nebeneinander: der gewählte Mech mit Hülle, Tempo und Schutz, der Pilot und ein Bild der Arena.
- **Echtes Feuer:** Flammen, Rauch und der Strahl des Flammenwerfers stammen aus einer Strömungssimulation in Blender, dazu kommen sechs Arten von Explosionen. Alles entsteht per Skript in [tools/effects/](tools/effects/).
- **Sichtbare Schäden:** Mechs und Panzer gehen in vier Stufen kaputt, vom Einschussloch bis zum brennenden Wrack. Getroffene Häuser, Autos und Container brennen, Piloten tragen Verbände und zerrissene Anzüge.
- **Schrott bleibt:** Wer fällt oder aufgibt, behält den ganzen Schrott, ein Sieg bringt 50 % mehr. Auch beim Schließen mitten im Einsatz geht nichts verloren.
- **Ruhigerer Klang:** Effekte liegen jetzt unter der Musik und wiederholen sich weniger aufdringlich.

## Neu in Phase 24

- **Lesbarer Kampf:** Explosionen öffnen sich vor dem Mech, Treffer blitzen kurz auf statt Gegner weiß zu färben, Schadenszahlen sind kleiner und lassen sich abschalten. Liegende Erfahrung sammelt sich zu größeren Stücken.
- **Schwarmwellen:** Ab 1:16 Minuten kommt alle 46 Sekunden ein dichter Schub von einer Seite, danach ist kurz Luft. Wellen, Bosse und Funde werden groß angesagt.
- **Magnet:** Liegt viel Erfahrung herum, erscheint ab und zu ein Magnet, der alles auf einmal heranzieht.
- **Einsatzbericht:** Am Ende steht, welche Waffe wie viel Schaden gemacht hat. Die Pause zeigt den Aufbau und was zur nächsten Evolution fehlt.
- **Bedienung:** Laufen folgt genau der Richtung auf dem Bildschirm. Alle Tastenhinweise passen sich an Tastatur, Controller oder Touch an. Mech, Pilot und Arena lassen sich direkt vor dem Start wechseln.

## Neu in Phase 23

- **Zielen von Hand:** In den Einstellungen lässt sich `SELBST ZIELEN` einschalten. Dann bestimmt der rechte Stick (oder die Maus, am Handy ein zweiter Stick rechts), wohin geschossen wird; ausgeschaltet zielt der Mech von selbst. Ein Druck auf den rechten Stick wechselt mitten im Einsatz.
- **Schwierigkeit:** Vor dem Einsatz stehen NORMAL, HART (+50 % Schrott) und ALBTRAUM (+100 % Schrott) zur Wahl. Bosse halten deutlich mehr aus und rufen Helfer, Panzer sind selten geworden.
- **Neue Waffen:** Blitzspule, Kältewerfer, Minenleger und Scheibenwerfer, jede mit eigener Evolution, dazu die Module Energiezelle, Nanowerkstatt, Panzerbrecher und Stachelpanzer.
- **Labor:** Der dritte Reiter im Hangar bietet fünf weitere dauerhafte Verbesserungen.
- **Klang:** Alle Effekte und die Musik sind neu. Die Kampfmusik hat zwei Schichten, die zweite setzt ein, wenn es eng wird. Beides entsteht per Skript in [tools/audio/](tools/audio/).

## Steuerung

- Tastatur: WASD oder Pfeiltasten bewegen den Mech, Umschalt löst den Schub aus, Escape pausiert oder geht zurück; Pfeiltasten und Enter bedienen Menüs. Beim Aufstieg würfelt R die Karten neu, zweimal je Lauf.
- Controller: linker Stick bewegt den Mech, X oder RB löst den Schub aus, Steuerkreuz navigiert, A bestätigt, B geht zurück und Start pausiert. Y würfelt die Aufstiegskarten neu.
- Der Schub ist ein kurzer Ausfallschritt mit 2,5 Sekunden Abklingzeit. Währenddessen nimmt der Mech keinen Schaden und drängt Gegner zur Seite.
- Notausstieg: Leertaste, E oder Enter, am Controller A, X, Y oder RB, auf dem Handy irgendwo tippen. Zum Einsteigen stellt sich der Pilot eine Sekunde neben ein Fundstück.
- Panzer lenkt man wie den Mech. Er dreht über die Ketten und fährt rückwärts, wenn man hinter ihn steuert; der Turm zielt selbst.
- Touch: links den Stick ziehen, rechts unten SCHUB antippen (die Tasten verschwinden, sobald ein Controller benutzt wird); Menüs, Aufstiegskarten und Pause-Schaltfläche antippen. Android verwendet das Querformat.

## Entwicklung und Plattformen

Das Projekt verwendet Godot 4.7.2 und enthält Exportvorgaben für Windows x86-64, Linux x86-64 und Android arm64. Projekt importieren und Tests ausführen:

```sh
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/test_ui.gd
godot --headless --path . --script res://tests/test_audio.gd
# Ebenso alle weiteren tests/test_*.gd ausführen.
```

Unter Windows und Linux gehören die exportierte ausführbare Datei und die gleichnamige `.pck` zusammen. Ein Android-Debug-Export benötigt das Android SDK, JDK und einen Debug-Keystore in den lokalen Godot-Editor-Einstellungen.

## Updates und Releases

Beim Start prüft das Spiel anonym das neueste GitHub-Release; im Hauptmenü kann die Suche manuell gestartet werden. Eine verfügbare Version zeigt Release-Notizen und öffnet auf Wunsch die Release-Seite beziehungsweise auf Android den APK-Download im Browser. Die Installation erfolgt anschließend durch den Benutzer; ein automatischer In-App-Download oder Installer ist nicht implementiert.

Ein gepushtes Tag wie `v0.2.0` startet den Release-Workflow für Windows, Linux und eine debug-signierte Android-APK. Der Workflow verwendet einen temporären Debug-Schlüssel: Für Store-Releases ist ein eigener dauerhaft gesicherter Release-Schlüssel und eine entsprechend konfigurierte Signierung erforderlich.

Quellen und Lizenzen der verwendeten Fremdassets stehen in [CREDITS.md](CREDITS.md).
