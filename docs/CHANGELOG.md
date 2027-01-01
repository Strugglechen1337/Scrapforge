# Änderungen

## 0.8.0 (in Arbeit)

- **Prototypen:** 20 seltene Fundstücke, die deinen Lauf umkrempeln, vom Splitterkern bis zum Zweiten Herz. Sie liegen in goldenen Kisten, und du wählst einen von dreien. Was du schon gefunden hast, zeigt das Archiv.
- **Anführer:** Fünf Elite-Gegner mit Namen und eigener Masche: Spalter, Schildherr, Einpeitscher, Flickwerk und Bebenläufer. Wer sie besiegt, bekommt eine goldene Kiste.
- **Glückstreffer:** Ab und zu ist eine Karte beim Aufstieg golden und gibt zwei Stufen auf einmal. Normale Kisten verbessern jetzt immer ein eingebautes Modul.
- **Bosse mit eigenen Angriffen:** Apocalypse schwenkt Dauerfeuer über das Feld. Titan-Goliath stürmt los und schickt beim Landen eine Druckwelle aus. Lockst du ihn in ein Haus, bleibt er stecken.
- **Kern offen:** Nach einem großen Angriff glüht der Boss und nimmt kurz doppelten Schaden.
- **Letzte Phase:** Unter 35 % bekommt jeder der fünf Bosse einen zusätzlichen Kniff. Kerben im Balken zeigen, wann es so weit ist.
- **Bosskampf:** Ein sehr starker Mech erledigt den Boss nicht mehr in wenigen Sekunden. Für schwächere ändert sich nichts.
- **Dein Mech im Gewühl:** Je dichter der Schwarm, desto deutlicher leuchten Umriss und Bodenring.
- **Flüssiger:** Die Berechnung des Schwarms braucht rund 30 % weniger Zeit. Kommt die Grafikkarte nicht mit, zeichnet das Spiel die 3D-Welt von selbst etwas kleiner. Schrift und Anzeigen bleiben scharf.
- **Englisch:** Das ganze Spiel gibt es jetzt auf Englisch, umschaltbar in den Einstellungen.
- **Behoben:** Raketenwerfer und Säge stehen auf den Karten als Waffe statt als Ausrüstung. Tipps für Einsteiger öffnen sich nicht mehr mitten im Bosskampf.

## 0.7.1 (30.12.2026)

- **Spitzname:** Oben rechts im Hauptmenü eintragen. Er steht im Endbericht und im geteilten Tageseinsatz.
- **Neues Logo** im Hauptmenü.

## 0.7.0 (28.12.2026)

- **Kampagne:** 14 Einsätze auf einer Weltkarte, mit zwei Wegen und zwei Nebeneinsätzen. Rex und Nova melden sich im Kampf über Funk, und am Ende wartet PROMETHEUS in drei Körpern. Jeder erste Sieg bringt Schrott, viele auch ein Bauteil, und öffnet die Karte für freie Einsätze. Die Härte steigt langsam an.
- **Mech-Baukasten:** 18 Bauteile für Beine, Reaktor, Schultern, Panzerung und Spezialplatz, drei davon legendär. Man sieht sie am Mech: Ketten, Spinnenbeine, Sprungdüsen, Raketenbatterie, Zeus-Spule und mehr. Es gibt sie nach Siegen oder gegen Schrott im neuen Hangar-Reiter TEILE.
- **Fünf neue Karten:** Militärbasis mit Luftangriffen, Mech-Friedhof mit erwachenden Wracks, Eiswüste mit Blizzard und rutschigem Boden, Atomkraftwerk mit Strahlungswolken, Untergrund-Fabrik mit Schneidelasern.
- **Neue Einsatzarten:** Festung, Bergung, Konvoi, Schrottplatz, Boss-Rush und Einsatz zu Fuß.
- **Waffenmeisterschaften:** Jede der 15 Waffen sammelt über alle Runden Schaden und steigt in fünf Rängen auf. Jeder Rang gibt 2 % mehr Schaden und eine Lackierung für diese Waffe. Zu sehen und zu wechseln im Archiv unter WAFFEN.
- **Wocheneinsatz:** Wie der Tageseinsatz, aber mit drei Regeln und einer Woche Zeit. Ein Sieg bringt 600 Schrott und ein Bauteil.
- **Piloten:** Rex wirft Sprengladungen, Nova tarnt sich. Zu Fuß lassen sich feindliche Maschinen übernehmen und Häuser durchsuchen.
- **Archiv:** Ziele, Statistik, Bestiarium und Waffen an einem Ort.
- **Behoben:** Die Reparatur durch eroberte Stützpunkte beachtet jetzt die Regel Ersatzteilmangel. Im Tageseinsatz bringt ein schnellerer Sieg mehr Punkte.

## 0.6.0 (28.12.2026)

- **Überhitzen-Druckwelle & Schub-Turbo:** Bei voller Kombo-Hitze zündet der Mech eine feurige Stoßwelle gegen nahe Gegner, und der Schub lädt während der Überhitzung doppelt so schnell.
- **Perfektes Ausweichen:** Wer im Schub einem gegnerischen Treffer oder Schuss ausweicht, erhält einmal pro Schub die halbe Abklingzeit zurück und zusätzliche Kombo-Hitze.
- **3 neue Waffen-Kombos (jetzt 10):** *Überladung* (Plasma + Railgun), *Brennstrahl* (Flammenwerfer + Laser) und *Schrapnell-Sturm* (Autokanone + Scheibenwerfer).
- **Karten sperren:** Beim Aufstieg lassen sich zweimal pro Einsatz unerwünschte Module für den Rest der Runde aus dem Pool verbannen (`[X]` / `[LB]` / Touch).
- **HUD & Bedienung:** Boss-Countdown in den letzten 30 Sekunden vor jedem Boss, Anzeige aktiver Kombos, und erste DE/EN-Sprachumschaltung in den Einstellungen.
- **Deterministischer Tageseinsatz & Bugfixes:** Wellen, Zwischenaufträge und Arena-Gefahren folgen im Tageseinsatz demselben Seed; Sandsturm drückt Piloten zu Fuß nicht mehr in Häuser; Updater akzeptiert auch `HTTP 200`-Vollantworten.
- **Performance & deutlich kleinere Downloads:** Spatial Grid für Projektil- und Explosionsabfragen, ~180 MB ungenutzte Altlasten entfernt, optimierte Textur-Import-Limits für Sculpt-Assets, Android jetzt als Release-APK und automatischer Linux-x86-64-Build in CI.

## 0.5.3 (27.12.2026)

- **Linux:** Die Oberfläche bringt jetzt eine eigene schmale Schrift mit. Bisher waren Titel und Knöpfe dort zu breit, weil die Schriften von Windows und Android fehlen.

## 0.5.2 (27.12.2026)

- **Gegner:** Alle Gegner sind größer und besser zu erkennen, die kleinen um rund ein Drittel, die großen um rund ein Viertel, die Bosse um ein Siebtel. Trefferflächen und Abstände sind mitgewachsen.

## 0.5.1 (27.12.2026)

- **Spiel beenden:** Der Knopf steht jetzt im Hauptmenü, in der Pause und nach jeder Runde, unter Windows, Linux und Android. In der Pause fragt er einmal nach. Eine laufende Runde wird vorher abgerechnet wie beim Aufgeben: Schrott, Rekorde und Rang bleiben erhalten.
- **Gegner:** Alle acht Maschinen und die fünf Bosse sind neu gebaut: verrosteter Stahl mit abgeblättertem Lack in Rostrot, Oliv, Stahlblau und Rostorange, keine gezeichneten Umrisse mehr, rot glühende Augen. Der Jäger trägt lange Klingen, der Schildträger eine Tür aus Panzerplatten, der Flammenwerfer Kessel auf dem Rücken, der Rammbock vier Gelenkbeine, und die Drohne fliegt mit vier Rotoren.

## 0.5.0 (27.12.2026)

- **Tageseinsatz:** Jeden Tag eine Runde mit fester Arena, festem Mech, zwei Startwaffen, zwei Sonderregeln und festem Boss. Alle spielen dasselbe, Hangar-Upgrades zählen nicht. Das Ergebnis lässt sich kopieren und an Freunde schicken; beim ersten Versuch über eine Minute gibt es 150 Schrott.
- **Waffen-Kombos:** Sieben Paare können mehr als ihre Teile, etwa Kälte und Feuer für eine Dampfexplosion oder Blitzspule und Minen für ein Blitzgitter. Beim Aufstieg zeigt ein violettes Schild, was zusammenpasst, und die Pause listet die aktiven Kombos.
- **Arenen mit eigener Gefahr:** Güterzüge auf dem Verladehof, flüssiges Metall in der Schrott-Halle, Sandstürme in der Ruinenstadt. Alle werden angekündigt und treffen auch die Gegner.
- **Gegner:** Acht neu modellierte Maschinen mit Kratzern, Rost und Schweißnähten. Sie zerfallen je nach Waffe: verbrannt, zerfetzt, gefroren zersplittert, zersägt, überrollt oder von Plasma aufgelöst.
- **Tipps:** Kurze Hinweise in den ersten Runden, jeder nur einmal und erst dann, wenn er gebraucht wird.

## 0.4.2 (27.12.2026)

- **Hangar:** Nach einem Upgrade bleibt die Auswahl auf diesem Upgrade, statt nach links zur Lackierung zu springen. So lassen sich mehrere Stufen direkt nacheinander kaufen. Dasselbe gilt für Labor, Pilotentraining, Chassis, Arena, Outfits und den Ausbau der Basis.

## 0.4.1 (26.12.2026)

- **Updates im Spiel:** Neue Versionen lädt das Spiel jetzt selbst von GitHub, unter Windows, Linux und Android. Ein abgebrochener Download geht dort weiter, wo er aufgehört hat. Installiert wird nur, was zur Prüfsumme von GitHub passt, und wenn beim Austauschen etwas schiefgeht, bleibt die bisherige Version stehen.
- **Android:** Die Zurück-Geste schließt das Update-Fenster, statt das Spiel zu beenden.

## 0.4.0 (26.12.2026)

Alles aus den Phasen 14 bis 26: Ruinenstadt mit einstürzenden Häusern, fünf eigene Mechs, zwei Piloten, Panzer, 15 Waffen, fünf Bosse, sechs Zwischenaufträge, neue Musik und neue Effekte.

- **Behoben:** Auf dem PC blitzten im Kampf weiße Kugeln auf. Ein einzelner ungültiger Bildpunkt der neuen Funken wurde vom Leuchten aufgeblasen.
- **Android:** Die APK trägt ab jetzt immer dieselbe Signatur. Künftige Updates lassen sich einfach darüber installieren und behalten den Spielstand.

### Phase 26

![Pilot und Pilotin mit dem Helm unter dem Arm](screenshots/piloten.jpg)

| Befreite Soldaten kämpfen mit | Atompilz |
|---|---|
| ![Drei befreite Soldaten neben dem Mech](screenshots/auftrag.jpg) | ![Atompilz über der Ruinenstadt](screenshots/atompilz.jpg) |

- **Drei neue Zwischenaufträge:** Gefangene Soldaten befreien, die danach eine Weile mitkämpfen; feindliche Geschütztürme einnehmen, die dann auf den Schwarm schießen; einen Stützpunkt erobern, in dessen Kreis der Mech repariert wird.
- **Explosionen:** Feuerbälle, Druckwellen, Rauch und der Atompilz entstehen in einem eigenen Volumen-Renderer ([tools/effects/](../tools/effects/)). Dazu fliegen Trümmer und Funken, der Boden wird versengt, Mündungsfeuer und Einschläge passen zur Waffe.
- **Piloten:** Neue Gesichter mit Haut, Bart und einzelnen Haarsträhnen, Anzüge mit echtem Faltenwurf, Staub und Abrieb. Im Hangar stehen beide locker mit dem Helm unter dem Arm.
- **Längerer Weg:** Dauerhafte Verbesserungen kosten mehr, und die beiden letzten Stufen verlangen einen Sieg auf HART und auf ALBTRAUM. NORMAL allein reicht nicht mehr für alles.
- **Behoben:** Fiel der Mech mitten im Feuern, konnte derselbe Tastendruck auf dem Endbildschirm sofort einen neuen Einsatz starten. Menüs warten jetzt, bis die Tasten losgelassen sind.

### Phase 25

![Einsatz planen mit Vorschau von Mech, Pilot und Arena](screenshots/auswahl.jpg)

- **Einsatz planen:** Vor dem Start stehen drei Vorschauen nebeneinander: der gewählte Mech mit Hülle, Tempo und Schutz, der Pilot und ein Bild der Arena.
- **Echtes Feuer:** Flammen, Rauch und der Strahl des Flammenwerfers stammen aus einer Strömungssimulation in Blender, dazu kommen sechs Arten von Explosionen. Alles entsteht per Skript in [tools/effects/](../tools/effects/).
- **Sichtbare Schäden:** Mechs und Panzer gehen in vier Stufen kaputt, vom Einschussloch bis zum brennenden Wrack. Getroffene Häuser, Autos und Container brennen, Piloten tragen Verbände und zerrissene Anzüge.
- **Schrott bleibt:** Wer fällt oder aufgibt, behält den ganzen Schrott, ein Sieg bringt 50 % mehr. Auch beim Schließen mitten im Einsatz geht nichts verloren.
- **Ruhigerer Klang:** Effekte liegen jetzt unter der Musik und wiederholen sich weniger aufdringlich.

### Phase 24

- **Lesbarer Kampf:** Explosionen öffnen sich vor dem Mech, Treffer blitzen kurz auf statt Gegner weiß zu färben, Schadenszahlen sind kleiner und lassen sich abschalten. Liegende Erfahrung sammelt sich zu größeren Stücken.
- **Schwarmwellen:** Ab 1:16 Minuten kommt alle 46 Sekunden ein dichter Schub von einer Seite, danach ist kurz Luft. Wellen, Bosse und Funde werden groß angesagt.
- **Magnet:** Liegt viel Erfahrung herum, erscheint ab und zu ein Magnet, der alles auf einmal heranzieht.
- **Einsatzbericht:** Am Ende steht, welche Waffe wie viel Schaden gemacht hat. Die Pause zeigt den Aufbau und was zur nächsten Evolution fehlt.
- **Bedienung:** Laufen folgt genau der Richtung auf dem Bildschirm. Alle Tastenhinweise passen sich an Tastatur, Controller oder Touch an. Mech, Pilot und Arena lassen sich direkt vor dem Start wechseln.

### Phase 23

- **Zielen von Hand:** In den Einstellungen lässt sich `SELBST ZIELEN` einschalten. Dann bestimmt der rechte Stick (oder die Maus, am Handy ein zweiter Stick rechts), wohin geschossen wird; ausgeschaltet zielt der Mech von selbst. Ein Druck auf den rechten Stick wechselt mitten im Einsatz.
- **Schwierigkeit:** Vor dem Einsatz stehen NORMAL, HART (+50 % Schrott) und ALBTRAUM (+100 % Schrott) zur Wahl. Bosse halten deutlich mehr aus und rufen Helfer, Panzer sind selten geworden.
- **Neue Waffen:** Blitzspule, Kältewerfer, Minenleger und Scheibenwerfer, jede mit eigener Evolution, dazu die Module Energiezelle, Nanowerkstatt, Panzerbrecher und Stachelpanzer.
- **Labor:** Der dritte Reiter im Hangar bietet fünf weitere dauerhafte Verbesserungen.
- **Klang:** Alle Effekte und die Musik sind neu. Die Kampfmusik hat zwei Schichten, die zweite setzt ein, wenn es eng wird. Beides entsteht per Skript in [tools/audio/](../tools/audio/).

## Ältere Versionen

Siehe [Releases](https://github.com/Strugglechen1337/Scrapforge/releases).
