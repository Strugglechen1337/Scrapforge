# Scrapforge – Fahrplan

Ziel: Das Spiel sieht aus wie eine gezeichnete Graphic Novel und fühlt sich
wuchtig an.
Hauptplattform ist der PC (Windows/Linux, Forward+). Android muss weiter
starten und laufen, bekommt aber keine neuen Grafikeffekte.

Die Art Direction steht in [ART_DIRECTION.md](ART_DIRECTION.md) und ist für
alle Phasen verbindlich.

## Zielbild

- **Optik:** Comic-Look mit Tuschekonturen, zerstörbare Ruinenstadt, staubig und
  rostig, Orange und Cyan als Akzente (seit Phase 17). Stimmungsreferenz für Kamera,
  Lesbarkeit und Effektdichte: *The Riftbreaker*.
- **Mechanik:** klassische Survivors-Formel, wie sie aktuell *Warhammer
  Survivors* umsetzt.
- Referenz heißt Struktur und Niveau. Keine Namen, Figuren, Waffen, Stages,
  Texte, Assets oder Optik aus anderen Spielen übernehmen.
- Hauptplattform ist der PC (Forward+). Android bleibt lauffähig, bekommt aber
  keine neuen Grafikeffekte.

## Alleinstellungsmerkmale

Diese beiden Punkte gehen in keiner Phase verloren:

1. **Sichtbar modularer Mech.** Jedes Bauteil sitzt am Modell, der Build ist am
   Mech ablesbar, der Abschluss ist ein Screenshot im Ergebnisbildschirm.
2. **Gezeichneter 3D-Look** und eine Stadt, die unter dem Mech zerbricht.

## Arbeitsweise

- Immer genau eine Phase bearbeiten, danach stoppen und Screenshots zeigen.
- Die Reihenfolge ist Absicht: Erst Licht, dann Welt, dann Effekte, dann
  Modelle. Neue Modelle sehen ohne Licht-Pass genauso flach aus wie die alten.
- Jede Phase endet mit der Abnahme unten.

## Abnahme (gilt für jede Phase)

1. Alle `tests/test_*.gd` laufen grün, CI bleibt grün. Geänderte Logik bekommt
   angepasste oder neue Tests.
2. Autoplay-FPS-Report vor und nach der Phase ausführen und beide Werte nennen
   (Durchschnitt, 1 % Low). Auf Qualitätsstufe "Hoch" liegt das 1 % Low im
   vollen Schwarm bei mindestens 60 FPS und kein einzelner Frame dauert länger
   als 25 ms. Das Einzelframe-Minimum allein ist kein Kriterium, es schwankt
   auch im Ausgangsstand zwischen etwa 52 und 70 FPS.
3. Vorher/Nachher-Screenshots aus der Spielkamera: Schwarm, Boss, Hangar,
   Ergebnis. Die Bilder in `docs/screenshots/` erst nach Freigabe ersetzen.
4. Checkliste aus `ART_DIRECTION.md` Abschnitt 12 abgehakt.
5. Neue Fremdassets stehen in `CREDITS.md`.
6. Android-Pfad (`OS.has_feature("mobile")`) unverändert lauffähig.

## Stand der Phasen

| Phase | Inhalt | Status |
|---|---|---|
| 1 | Licht und Rendering | fertig |
| 2 | Arena und Boden | fertig |
| 3 | Effekte und Trefferfeedback | fertig |
| 4 | Module und Säge: Primitive ersetzen | umgesetzt, Abnahme offen |
| 5 | Gegner und Boss vereinheitlichen | fertig |
| 6 | Skins als Lack | fertig |
| 7 | Audio | umgesetzt, Abnahme offen |
| 8 | Code-Aufräumen (`main.gd`) | fertig |
| 9a | Evolutionen, Elitegegner und Kisten | fertig |
| 9b | Dauerhafter Fortschritt (Hangar-Upgrades) | fertig |
| 9c | Chassis & Startwaffen | umgesetzt, Abnahme offen |
| 9d | Arenen & Gegnertypen | fertig |
| 9e | Bosse & Freischalt-Ziele | fertig |
| 13 | Spielgefühl: Rückstoß, Schwarmabstand, Schub, Schrott-Sog | umgesetzt, Abnahme offen |
| 14 | Optik und Oberfläche: Kanten, Material, Boden, Hangar, UI | umgesetzt, Abnahme offen |
| 15 | Balance: echte Kartenwerte, Bauteile, Schwierigkeitskurve | umgesetzt, Abnahme offen |
| 16 | Ereignisse und neue Gegner: Sprengläufer, Rammer, Schildträger | umgesetzt, Abnahme offen |
| 17 | Ruinenstadt im Comic-Look, zerstörbare Häuser, neue Modelle | umgesetzt, Abnahme offen |
| 18 | Konzeptbilder umgesetzt | umgesetzt, Abnahme offen |
| 19 | Langzeitmotivation | umgesetzt, Abnahme offen |
| 20 | Mechs und Basis | umgesetzt, Abnahme offen |
| 21 | Wucht, echter Gang, Schadensmodell, neue Geschosse | fertig |
| 22 | Piloten, Panzer und versteckte Mechs, Outfits | fertig |
| 23 | Rückmeldung vom Handheld: schwerer, klarer, lauter | fertig |
| 24 | Feinschliff über das ganze Spiel | fertig |
| 25 | Einsatz planen, echtes Feuer, sichtbare Schäden | fertig |
| 26 | Neue Zwischenaufträge, Volumen-Explosionen, Piloten-Feinschliff | fertig |
| 27 | In-Game-Updater (Windows, Linux, Android) | fertig |
| 28 | Tageseinsatz, Waffen-Kombos, Arena-Gefahren, Tipps (`v0.5.0`) | fertig |
| 29 | Kampagne, Mech-Baukasten, fünf Karten, sechs Einsatzarten, Meisterschaften, Wocheneinsatz (`v0.7.0`) | umgesetzt, Abnahme offen |
| 30 | Prototypen, Anführer, Glückstreffer, Umriss im Gewühl, Auflösungsautomatik, Englisch (`v0.8.0`) | umgesetzt, Abnahme offen |

---

## Phase 1 – Licht und Rendering

Problem: `scripts/world_3d.gd` (ab ca. Zeile 109) nutzt eine feste
Hintergrund- und Ambient-Farbe. Ohne Himmel und Reflexionen wirken die
PBR-Metallmodelle flach, die Szene ist fast schwarz, Gegner sind kaum lesbar.

```text
Lies docs/ART_DIRECTION.md und docs/ROADMAP.md. Bearbeite NUR Phase 1.

1. HDRI-Himmel (Industrie/Hangar, Poly Haven, CC0, 2K) als Sky einbinden.
   Ambient- und Reflexionsquelle auf Sky stellen. Der sichtbare Hintergrund
   bleibt dunkel (Energie getrennt regeln), aber Metall muss sichtbar spiegeln.
2. SSAO und SSIL aktivieren und dezent einstellen.
3. Glow abstimmen: nur emissive Flächen und Effekte leuchten.
4. Lichtaufbau: kühles Hauptlicht mit Schatten, warmes Gegenlicht ohne
   Schatten, damit sich Silhouetten vom Boden lösen. Schattenqualität und
   -reichweite prüfen.
5. Leichter volumetrischer Nebel. Tonemapping, Belichtung und Color Grading
   (Kontrast, Sättigung) neu einstellen. Der Boden ist nirgends reines Schwarz.
6. Lesbarkeit: Spieler-Mech im Schwarm sofort erkennbar, Gegner heben sich
   klar vom Boden ab. Keine Gameplay-Änderungen.
7. Qualitätsstufe Hoch/Mittel/Niedrig im Einstellungsmenü. Sie schaltet SSAO,
   SSIL, volumetrischen Nebel und Schattenqualität und wird wie die anderen
   Einstellungen gespeichert.

Nicht in dieser Phase: neue Modelle, Umbau von main.gd.
Abnahme laut docs/ROADMAP.md. Danach stoppen und Screenshots zeigen.
```

## Phase 2 – Arena und Boden

Problem: Eine einzelne 1K-Textur (`MetalPlates001`) wird sichtbar gekachelt.
Props sind leuchtend orange und gelb. Die Arena-Grenze ist eine Leuchtlinie.

```text
Lies docs/ART_DIRECTION.md und docs/ROADMAP.md. Bearbeite NUR Phase 2.

1. Boden: Industrieboden in 2K (ambientCG oder Poly Haven, CC0) mit
   Variation, damit im Bildausschnitt keine Kachel erkennbar ist (zweite
   Textur per Maske mischen, Detail-Normalmap oder Stochastic Tiling).
2. Decals auf dem Boden: Ölflecken, Markierungen, Warnstreifen, Kratzer,
   Brandspuren, einzelne Pfützen mit Spiegelung.
3. Props (scripts/arena_props.gd): entsättigen und verschmutzen oder durch
   passende Modelle ersetzen. Farbe nur als Warnstreifen. Zusätzlich Schrott,
   Wracks, Rohre.
4. Arena-Grenze als Teil der Welt: Wände, Zäune oder Schrottberge statt
   Leuchtlinie. Die Kollisionsgrenze bleibt unverändert.
5. Lichtquellen in der Welt mit sichtbarer Ursache: Hallenstrahler,
   Warnleuchten, brennende Fässer.
6. Hintergrund außerhalb der Arena: angedeutete Halle, im Nebel verschwindend.

Abnahme laut docs/ROADMAP.md. Danach stoppen und Screenshots zeigen.
```

## Phase 3 – Effekte und Trefferfeedback

Problem: Projektile sind unbeleuchtete Kugeln, Treffer und Explosionen sind
sehr einfach (`scripts/combat_effects_3d.gd`, `scripts/weapons_3d.gd`).
Schadenszahlen sind zu klein.

```text
Lies docs/ART_DIRECTION.md und docs/ROADMAP.md. Bearbeite NUR Phase 3.

1. Projektile: gestreckte Leuchtspuren oder Modelle statt Kugeln. Eigene
   Schüsse orange, Gegnerschüsse rot und heller als alles andere im Bild.
2. Mündungsblitz mit kurzem Licht pro Waffe, Hülsen und Rauch bei der Minigun,
   Rauchspur bei Raketen, durchgehender Strahl mit Einschlagglühen beim Laser.
3. Treffer: kurzer heller Flash am Gegner plus Funken.
4. Tod: Explosion, Trümmerteile, Brandfleck als Decal, das ausblendet.
5. Schadenszahlen größer und lesbar: Orange normal, Weiß-Gelb kritisch.
6. Kamera: dezentes Wackeln nur bei schweren Ereignissen, bestehende
   Einstellung "Bildschirmwackeln" beachten. Kurzer Hit-Stop beim Boss-Treffer
   und beim Tod großer Gegner.
7. GPU-Partikel verwenden und Obergrenzen setzen, damit der Schwarm die
   Framerate nicht kippt. Auf Mobile bleibt der bisherige einfache Pfad.

Abnahme laut docs/ROADMAP.md. Danach stoppen und ein kurzes Video oder eine
Bildfolge zeigen.
```

## Phase 4 – Module und Säge

Problem: `scripts/module_visual_3d.gd` baut viele Teile aus Würfeln,
Zylindern und flachen Scheiben. Neben dem Colossus-Modell wirkt das angeklebt.
Die Säge hängt als flache Scheiben am Arm, obwohl sie spielmechanisch den Mech
umkreist (`scripts/main.gd`, Säge-Schaden mit Radius 78).

```text
Lies docs/ART_DIRECTION.md und docs/ROADMAP.md. Bearbeite NUR Phase 4.

1. Säge: Die flachen Scheiben am Arm (module_visual_3d.gd, Fall "saw")
   entfernen. Pro Stufe ein echtes 3D-Sägeblatt-Mesh mit Metallmaterial, das
   im Spiel an der Position der bestehenden Schadenslogik um den Mech kreist
   und um die eigene Achse rotiert. Funken bei Treffern. In Hangar und
   Ergebnisbildschirm kreisen die Blätter ebenfalls.
2. Die Säge belegt keinen Arm-Sockel mehr (upgrade_state.gd ARM_WEAPONS und
   data/saw.tres anpassen). Tests aktualisieren.
3. Alle übrigen Module durchgehen (Liste IDS in main.gd). Jedes Teil, das noch
   aus Primitiven besteht, durch ein passendes Modell ersetzen: Flammenwerfer,
   Plasma, Schubdüsen, Panzerung, Magnet, Kühlung, Radar, Sensor, Schwarm.
4. Stufen-Anzeige: Höhere Stufe zeigt sich am Modell selbst (mehr Läufe,
   zusätzliche Panzerplatten, größere Düse), nicht durch aufgesetzte
   Leuchtwürfel.
5. Jedes Modul sitzt sichtbar befestigt am Sockel. Aufbereitung über
   tools/blender/.

Abnahme laut docs/ROADMAP.md. Zusätzlich ein Hangar-Screenshot mit allen
Modulen auf höchster Stufe. Danach stoppen.
```

Hinweis: Punkt 2 ändert das Balancing, weil die Säge dann zusätzlich zu einer
Armwaffe wählbar ist. Wenn das nicht gewünscht ist, Punkt 2 streichen.

## Phase 5 – Gegner und Boss

Problem: Der Boss ist hell und rostig, der Schwarm dunkelgrau. Die
Gegnertypen unterscheiden sich in der Draufsicht kaum.

```text
Lies docs/ART_DIRECTION.md und docs/ROADMAP.md. Bearbeite NUR Phase 5.

1. Alle Gegner auf eine Materialsprache bringen (gleiches Metall, gleiche
   Abnutzung, rote Emission an Augen und Waffen).
2. Jeder Typ ist an der Silhouette erkennbar: Schwarm klein und flach, Brute
   breit und gepanzert, Fernkämpfer mit deutlich sichtbarer Waffe, Boss mit
   eigener Form und klaren Schwachstellen.
3. Fernkämpfer kündigen den Schuss sichtbar an (Aufladen, rotes Leuchten).
4. Boss: Auftritt mit kurzer Inszenierung, sichtbare Schadenszustände
   (Funken, Rauch, abfallende Teile).
5. Instanzierung und VAT-Animation des Schwarms beibehalten.

Abnahme laut docs/ROADMAP.md. Danach stoppen und Screenshots zeigen.
```

## Phase 6 – Skins als Lack

Problem: Die Skins färben das ganze Modell ein und wirken wie ein Farbfilter
(`scripts/colossus_paint.gdshader`, `data/skins/`).

```text
Lies docs/ART_DIRECTION.md und docs/ROADMAP.md. Bearbeite NUR Phase 6.

1. Lackmaske für den Colossus erzeugen (tools/blender/): Nur Panzerflächen
   sind lackierbar. Metall, Gelenke, Kabel bleiben unverändert.
2. Shader: Lackfarbe nur in der Maske, eigene Rauheit für Lack, Abnutzung an
   Kanten und Kratzer liegen über dem Lack.
3. Skins sind mehr als eine Farbe: Zweitfarbe, Streifen oder Nummern als
   Decal. Mindestens ein Skin mit Tarnmuster, einer mit Warnstreifen.
4. Bestehende fünf Skins bleiben wählbar und gespeichert.

Abnahme laut docs/ROADMAP.md. Hangar-Screenshot aller Skins. Danach stoppen.
```

## Phase 7 – Audio

Problem: Die Kampfmusik ist ein Chiptune-Stück und passt nicht zum
realistischen Stil. Waffen klingen dünn.

```text
Lies docs/ART_DIRECTION.md und docs/ROADMAP.md. Bearbeite NUR Phase 7.

1. Menü- und Kampfmusik durch düstere Industrial-/Synth-Stücke ersetzen
   (CC0 oder CC BY). Eigenes Stück für den Boss.
2. Eigener, tiefer Schuss-Sound pro Waffe. Leichte Tonhöhen-Variation gegen
   Wiederholung.
3. Schritte des Mechs, Einschläge, Explosionen, Aufstieg, Boss-Auftritt.
4. Begrenzung gleichzeitiger Stimmen pro Soundtyp, damit der Schwarm nicht
   übersteuert.
5. tests/test_audio.gd anpassen.

Abnahme laut docs/ROADMAP.md (ohne Screenshots). Danach stoppen.
```

## Phase 8 – Code-Aufräumen

Problem: `scripts/main.gd` hat rund 1460 Zeilen und mischt Spiellogik, UI,
Menüs und Zustände. Teile des Codes sind mit Leerzeichen, andere mit Tabs
eingerückt.

```text
Lies docs/ROADMAP.md. Bearbeite NUR Phase 8. Keine sichtbaren Änderungen.

1. main.gd in getrennte Skripte aufteilen: Spielzustand/Run, Waffenlogik,
   HUD, Menüs (Hauptmenü, Hangar, Einstellungen, Ergebnis), Aufstiegsauswahl.
2. Verhalten bleibt identisch. Bestehende Tests müssen ohne inhaltliche
   Änderung grün bleiben; nur Pfade und Zugriffe anpassen.
3. Einrückung im ganzen Projekt auf Tabs vereinheitlichen.
4. Platzhaltertexte in CREDITS.md bereinigen ("nur falls tatsächlich
   bearbeitet" durch die tatsächliche Bearbeitung ersetzen).

Abnahme: Tests und CI grün, FPS-Report unverändert, Screenshots identisch.
```

## Phase 13 – Spielgefühl

Problem: Gegner reagieren nur mit einem Aufblitzen auf Treffer und laufen
ineinander. Der Spieler kann nur laufen.

1. Rückstoß je Waffe und Gegnertyp (`scripts/swarm_physics.gd`). Bosse bleiben
   stehen, Brutes und Elitegegner bewegen sich weniger.
2. Gegner halten Abstand zueinander.
3. Schub mit Abklingzeit und Unverwundbarkeit (`scripts/player_dash.gd`), für
   Tastatur, Controller und Touch.
4. Schrott fliegt beschleunigt heran, die Tonhöhe steigt innerhalb einer Serie.

## Phase 14 – Optik und Oberfläche

Problem: Flimmernde Kanten, übermalte Texturen, schwebende Gegner und die
Standardschrift der Engine lassen das Spiel unfertig wirken.

1. Kantenglättung, Randlicht und Schatten für Gegner; Boss und Fernkämpfer
   zeigen ihre eigenen Texturen.
2. Boden aus einem Shader (Platten, Schmutz, Pfützen) mit Bodenlampen und
   Kleinschrott (`scripts/arena_dressing.gd`), Hangar als Werkhalle
   (`scripts/hangar_set.gd`).
3. Neue Oberfläche: `scripts/ui/forge_style.gd`, `forge_bar.gd`, Bauteilbilder
   aus den echten 3D-Modellen (`module_render.gd`).
4. Der Schwarm zeichnet nur noch vorhandene Gegner. Wellen pausieren bei
   `MAX_WAVE_ENEMIES`, damit nie ein unsichtbarer Gegner Schaden macht.
5. Umgebungsverdeckung (SSAO/SSIL) läuft nur im Hangar. Im Schwarm ist sie nicht
   zu sehen und kostet etwa 2,7 ms.

FPS-Messungen nur mit kühlem Gerät werten: Auf dem Testlaptop taktet die
Grafikkarte bei Hitze von 1670 auf bis zu 139 MHz herunter
(`nvidia-smi --query-gpu=clocks.gr,clocks_throttle_reasons.active --format=csv`).

## Phase 15 – Balance

Problem: Die Karten zeigten Zahlen, die nicht zur Rechnung im Spiel passten,
Radar half allein gar nicht, Kühlung nur zwei Waffen. Ab 180 Sekunden
verdoppelte sich die Gegnermenge schlagartig, und Evolutionen kamen vor dem Boss
fast nie zustande.

1. `scripts/module_stats.gd` ist die einzige Quelle für Wirkung und
   Kartenanzeige. Schaden je Treffer steht in `data/*.tres`. Neue Werte immer
   dort eintragen, nie in der Waffenlogik.
2. Jedes Bauteil wirkt allein: Kühlung beschleunigt alle zeitgesteuerten Waffen,
   Radar gibt kritische Treffer, der Sensor vergrößert Reichweite und
   Explosionen, Panzerung schützt vor jedem Schaden, der Schild blockt einen
   Moment lang alles, Schubdüsen laden den Schub schneller.
3. Eine Evolution braucht die Waffe auf Stufe 5 und den Partner auf Stufe 3. Die
   Karte zeigt Ziel und Fortschritt. Begonnene Bauteile und passende Partner
   werden öfter angeboten (`UpgradeScreen.draw_weight`).
4. `RunSimulation.spawn_rate` steigt ohne Sprung bis zum Boss und halbiert sich
   während des Bosskampfs.

Richtwert aus simulierten Runden eines mittelmäßigen Bots ohne Hangar-Käufe:
Gezieltes Bauen gewinnt etwa jede zweite Runde, wahlloses Bauen selten. Vorher
waren es 1 von 6 und 0 von 2. Ein Bot ersetzt kein Spielgefühl, die Abnahme
erfolgt durch Spielen.

## Phase 16 – Ereignisse und neue Gegner

Problem: Jede Runde lief gleich ab. Die Gegner wurden mehr, dann kam der Boss.

1. `scripts/enemy_traits.gd`: Sprengläufer (ab 40 s, zündet neben dem Spieler,
   früh zerstört reißt er den Schwarm mit), Rammer (ab 75 s, kündigt seine Bahn
   an) und Schildträger (ab 110 s, vorn gepanzert, gegen Explosionen, Seite und
   Rücken offen).
2. `scripts/run_events.gd`: etwa alle 46 s ein Ereignis, nie während des
   Bosskampfs. Schrott-Transporter jagen, aus einem Ring ausbrechen, eine Zone
   halten. Erfolg gibt immer eine Kiste.
3. `scripts/floor_markers_3d.gd`: Jeder starke Angriff steht vorher am Boden. Rot
   heißt Gefahr, Cyan heißt Belohnung. Ein Pfeil am Bildrand zeigt Ziele
   außerhalb der Sicht (`scripts/ui/event_pointer.gd`).
4. Die Modelle entstehen aus vorhandenen Teilen, ohne neue Fremdassets.

Richtwert aus simulierten Runden ohne Hangar-Käufe: Gezieltes Bauen gewinnt
weiterhin knapp die Hälfte (13 von 28).

## Phase 17 – Ruinenstadt im Comic-Look

Neue Stilvorgabe nach fünf Konzeptbildern: gezeichneter Look statt PBR, eine
zerstörbare Stadt statt der Halle. Ältere Phasen, die vom realistischen Stil
sprechen, sind damit überholt.

1. `scripts/city_blocks.gd`: Straßenraster mit Häusern und Autos, bei jedem Lauf
   anders. Der Mech walzt sie nieder (zwei Kristalle, Schaden an Gegnern daneben,
   kurz langsamer). Bosse und stürmende Rammer auch, der Schwarm läuft herum.
2. `scripts/city_ruins_3d.gd` und `scripts/ruin.gdshader`: Einsturz in Brocken,
   Staub, liegen bleibender Schutt, Hochhausruinen am Rand.
3. `tools/blender/concept/`: alle Mechs, Waffen, Gegner, Bosse, Häuser und der
   Hangar als eigene Modelle ohne Fremdassets und ohne Texturen.
4. `scripts/comic*.gdshader`, `scripts/ink_outline.gdshader`: Tarnung, Rost, harte
   Lichtstufen, Tuschekonturen.
5. Spielstände von vorher starten einmalig in der Ruinenstadt. Halle und
   Verladehof bleiben wählbar.

Messwerte (GTX 1060, „Hoch“): im Schnitt 143 FPS, 1 % Low 66, längster Frame
16,7 ms. Bot-Runden ohne Hangar-Käufe: 9 von 14 gewonnen.

## Phase 18 – Konzeptbilder umgesetzt

Waffen, Bosse, Bauteile, Arenen, Mech und Oberfläche nach den Bildern des Auftraggebers.

1. **Inhalt:** Autokanone, Railgun und Mörser, die Bosse Iron Swarm, Hellbringer
   und Void Reaper, neue Modelle für alle Bauteile, Kisten und Transporter.
2. **Arenen:** Verladehof und Halle als eigene Schauplätze
   (`scripts/site_layouts.gd`, `tools/blender/concept/grounds.py`).
3. **Atomrakete** (`scripts/nuke.gd`): Sprengkopf als Fundstück von Elite-Gegnern,
   Start aus dem Mech, Druckwelle, Pilz.
4. **Erfahrungskugeln** (`scripts/xp_motes.gd`): Gegner lassen Punkte fallen, die
   man einsammelt.
5. **Mech:** breite Schultern, schmale Taille, kleiner Helm tief in der Haube
   (`tools/blender/concept/mechs.py`, `helmets.py`). Minigun mit Lochmänteln,
   Trommel und Gurt, Doppelwerfer mit 32 Rohren.
6. **Oberfläche:** Hauptmenü, Kampfanzeige und Aufstiegskarten aus vernieteten
   Metallplatten (`scripts/ui/forge_draw.gd`, `hud_parts.gd`, `menu_plate.gd`,
   `upgrade_card_frame.gd`). Karten lassen sich zweimal je Lauf neu würfeln.
7. **Einschläge:** Schüsse durchschlagen Wände, wenn dahinter ein Gegner steht,
   sonst enden sie in Wand oder Boden. Gebäude verlieren in fünf sichtbaren
   Stufen Teile und fallen dann (`CityBlocks.hurt`, `blast`, `ruin.gdshader`).
   Staub, Splitter, Löcher und Krater zeichnet `scripts/impacts_3d.gd`. Häuser
   halten feindliche Schüsse auf. Die Atomrakete reißt nahe Gebäude ein und
   beschädigt fernere.

Messwerte (GTX 1060, „Hoch“, voller Schwarm):

| Arena | Schnitt | 1 % Low | längster Frame |
|---|---|---|---|
| Ruinenstadt | 137,5 | 96,7 | 10,5 ms |
| Verladehof | 132,0 | 89,7 | 11,5 ms |
| Halle | 142,4 | 65,1 | 17,3 ms |

Bot-Runden ohne Hangar-Käufe: 6 von 16 gewonnen.

Offen: Abnahme durch den Auftraggeber, Test auf einem echten Android-Gerät (Emulator: siehe Phase 20).

## Phase 19 – Langzeitmotivation

1. **Kombo** (`scripts/combo_meter.gd`): Abschüsse in Folge heizen die Waffen auf.
   Bei voller Anzeige überhitzen sie und feuern kurz schneller. Das Zeitfenster
   schrumpft mit der Kombo.
2. **Stampfen** (`scripts/stomp.gd`): Der Schub endet mit einem Aufprall.
3. **Mutationen** (`scripts/mutations.gd`): bis zu drei Erschwernisse vor dem
   Einsatz, dafür mehr Schrott.
4. **Boss-Wrack und Endloskampf** (`scripts/wreck_ride.gd`): Nach dem Sieg lässt sich
   weiterkämpfen und das Wrack des Bosses für kurze Zeit steuern.
5. **Mech-Rang** (`scripts/progress_state.gd`): Jeder Einsatz hebt den Rang des
   gespielten Mechs dauerhaft (+2 Hülle, +1 % Schaden je Rang, höchstens 40).
6. **Ziele** (`scripts/unlock_catalog.gd`): Jedes der zehn Ziele gibt ein
   dauerhaftes Upgrade.

Bot-Runden ohne Hangar-Käufe: 7 von 16 gewonnen.

Offen: Abnahme durch den Auftraggeber, Test auf einem echten Android-Gerät (Emulator: siehe Phase 20).

## Phase 20 – Mechs und Basis

Nach zwei Bildern des Auftraggebers.

1. **Vier Mechs** (`tools/blender/concept/squad.py`, `scripts/chassis_catalog.gd`):
   Scout, Assault, Juggernaut und Artillery mit eigener Statur, Startwaffe und
   Stärke. Der Colossus bleibt der erste Mech. Die Kennungen `vanguard` (Scout) und
   `bastion_mech` (Juggernaut) sind älter als die Namen und stehen in Spielständen.
2. **Nach und nach:** Scout ab 50 Abschüssen, Juggernaut ab der ersten
   Waffen-Evolution, Assault mit Basis Stufe 2, Artillery mit Basis Stufe 3.
3. **Basis in drei Stufen** (`scripts/hangar_set.gd`, `tools/blender/concept/base.py`):
   Feldstützpunkt, Industrie-Hangar (400 Schrott), Festungsbasis (1500 Schrott und
   ein besiegter Boss). Jede Stufe gibt ein dauerhaftes Upgrade.
4. **Sichtbare Upgrades:** Jedes der fünf Hangar-Upgrades hat eine Station, die
   sich mit jeder Stufe füllt. Freigeschaltete Mechs stehen geparkt in der Basis.
   Auf dem Handy bleibt die schlichte Halle, die Stationen stehen auch dort.

5. **Bildschirm-Tasten** (`scripts/touch_controls.gd`): sichtbarer Stick links,
   beschrifteter Schub-Knopf rechts, größere Pause. Controller oder Tastatur blenden
   sie aus, die nächste Berührung holt sie zurück. Die Touch-Fläche war vorher 0×0
   groß, der Stick griff auf Handys nie.

Android im Emulator (Android 15, Vulkan, 2340×1080): Menü, Hangar, Mutationen, Ziele,
Kampf mit Stick und Schub, Pause und Ende geprüft. Der Emulator zeigt Vulkan-Bilder
nicht an, auch nicht die einer leeren Godot-App. Die Bilder stammen deshalb aus dem
Spiel selbst. Bildrate und Bedienung mit dem Daumen sind auf einem echten Gerät offen.
Ohne Vulkan (OpenGL-Notbehelf) sind Gebäude und Gegner schwarz.

Bot-Runden ohne Hangar-Käufe: Assault 5 von 8, Artillery 2 von 4 gewonnen.
Bildrate in der Basis (GTX 1060, „Hoch“, 1600×900): 103, 80 und 87 FPS für Stufe 1 bis 3.
Im Kampf mit 200 Gegnern 88 bis 100 FPS (1 % Low 39 bis 63), gleichauf mit Phase 19.

Offen: Abnahme durch den Auftraggeber, Test auf einem echten Android-Gerät.

## Phase 21 – Wucht und Bewegung

Aus dem ersten Test auf einem echten Handy.

1. **Nahkampf:** Schüsse beginnen am Mech und nicht erst an der Mündung, das Ziel
   wechselt nicht mehr ständig, Gegner stehen nicht mehr im Mech. Im Gedränge
   steigt der Schaden begrenzt an (`RunSimulation.crowd`).
2. **Waffen** (`robot_3d.gd`): Jede Waffe schwenkt in ihrer Halterung auf das Ziel
   und schlägt beim Schuss zurück. Geschosse verlassen genau die Mündung. Der
   Mündungsdruck schiebt nahe Gegner weg, der Rückstoß bewegt den Mech.
3. **Acht Geschosse nach Konzeptbild** (`rounds_3d.gd`, `tools/blender/concept/rounds.py`):
   Granate, Leuchtspur, Rakete, Plasma, Railgun, Flammen, Mörser, Kugelblitz.
4. **Gang:** Der Standfuß bleibt am Boden stehen, während der Körper darüber geht
   (Fersenauftritt, Abrollen, Knie und Hüfte per Zwei-Knochen-Rechnung). Die Füße
   sind eigene Teile. Kamera, Beschleunigung und Gegner laufen gefedert.
5. **Schadensmodell nach Konzeptbild:** heil, beschädigt (Rost, Einschüsse, Rauch,
   Funken), schwer beschädigt (Feuer, Kabel, oranges Visier, Hinken), zerstört
   (kniet brennend). Unter 50 % Hülle läuft der Mech bis zu 10 % langsamer.
6. **Handy:** volle Kampfeffekte mit Vulkan, Vibration bei Treffern.

Alle sechs geprüften Waffen treffen mit allen fünf Mechs auf jede Entfernung.
Bot-Runden ohne Hangar-Käufe: Assault 3 von 8 gewonnen. Bildrate (GTX 1060, „Hoch“,
1600×900): 90 bis 93 FPS, 1 % Low 47 bis 53.

## Phase 22 – Piloten, Panzer und versteckte Mechs

Nach Bildern des Auftraggebers. Ein Einsatz endet nur noch, wenn der Pilot stirbt oder der
Boss fällt. Ein Zeitlimit gibt es nicht mehr; nach zehn Minuten wird der Schwarm zäher.

1. **Notausstieg** (`pilot_run.gd`): Fällt Mech oder Panzer aus, bleiben 3,2 Sekunden in
   Zeitlupe für eine Taste (Leertaste, E, Enter, Pad A/X/Y/RB, Tippen). Der Pilot springt
   heraus, die Explosion räumt den Platz, das Wrack bleibt brennend stehen.
2. **Zu Fuß** (`pilot_3d.gd`, `pilot_weapons.gd`): eigene Stufe, sechs Waffen (höchstens
   drei zugleich), Glutklinge, Granate, Weste, Stiefel. Häuser sind für Piloten feste Wände.
3. **Fundstücke** nur auf der Karte, nie im Hangar: drei Panzer, ein geborgener Mech und
   selten einer von zwei legendären Mechs mit eigenen Waffen. Ein Pfeil am Bildrand zeigt hin,
   über Legenden steht ein goldener Lichtstrahl. Die Module des alten Mechs kommen mit.
4. **Panzer** (`tank_drive.gd`, `tank_3d.gd`, `track_marks_3d.gd`): Der Spieler fährt selbst,
   nur der Turm zielt von allein. Masse, Wendekreis, Rückwärtsgang, laufende Ketten,
   Rückstoß, Kettenspuren, eigene Aufstiegskarten.
5. **Hangar** mit zwei Seiten: Mech und Pilot. Rex und Nova, vier Trainings, fünf Outfits.
   Vier neue Lackierungen und die passenden Outfits schaltet man über Ziele frei.
6. **Modelle** (`tools/blender/sculpt/`): Mechs, Piloten, Panzer und Handwaffen sind
   neu aus Volumen modelliert und mit gebackenen Texturen näher an den Vorlagen.

Bot-Runden mit früh zerstörtem Mech: 7 von 8 gewonnen, zu Fuß, im Panzer und im Fund-Mech.
Bildrate mit 200 Gegnern (GTX 1060, „Hoch“, 1600×900): 86 bis 101 FPS in allen drei Rollen,
einzelne Bilder beim Ausstieg bis 68 ms.

## Phase 9 – Inhalt und Tiefe

Erst angehen, wenn Phase 1 bis 5 abgenommen sind. Hier entscheidet sich der
Wiederspielwert. Dieser Abschnitt beschreibt das Mechanik-Zielbild. Er ist
noch keine Aufgabe: Vor dem Start wird daraus eine Phasenplanung mit
Abnahmekriterien gemacht.

### Mechanik-Zielbild

- **Evolutionen:** Jede Basiswaffe hat eine Evolution. Sie entsteht aus der
  Waffe auf Maximalstufe, einem passenden Zusatzmodul und einer Kiste (bisher
  nur Raketenwerfer + Radar = Schwarm-Werfer).
- **Elitegegner und Kisten:** Elitegegner lassen Kisten fallen. Die Kiste
  löst die Evolution aus, wenn die Bedingungen erfüllt sind.
- **Dauerhafter Fortschritt:** Schrott aus Runs kauft im Hangar Chassis und
  dauerhafte Werte.
- **Chassis:** Mehrere Chassis, jedes mit eigener Startwaffe und eigenem
  Spielstil.
- **Arenen:** Mehrere Arenen mit eigenen Gegnertypen und eigenem Licht (z. B.
  Außengelände bei Regen).
- **Bosse:** Mehrere Bosse. Einzelne haben eine Bedingung, etwa dass eine
  bestimmte Evolution nötig ist.
- **Freischalt-Ziele** für Chassis, Arenen, Waffen und Skins.

### Bewusst besser machen als die Vorlage

- Jede Waffenstufe ist spürbar: mehr Schaden, mehr Fläche oder neues
  Verhalten, nicht nur eine kleine Zahl.
- Dauerhafter Fortschritt ist Bonus und nie Pflicht zum Weiterkommen. Ein Run
  ist auch ohne Hangar-Käufe schaffbar.
- Keine reinen Grind-Ziele bei den Freischaltungen.
- Evolutionseffekte bleiben lesbar (Art Direction, Regel 1) und
  verdecken weder Spieler noch Gegner.

### Unterphasen und Abnahmekriterien

#### Phase 9a – Evolutionen, Elitegegner und Kisten
1. Jede Basiswaffe (`minigun`, `laser`, `rocket`, `flamethrower`, `plasma`,
   `turret`, `drone`, `saw`) erhält eine Evolution aus Waffe auf Stufe 5 +
   passendem Zusatzmodul + Kiste.
2. Jede Waffenstufe und jede Evolution ändert spürbar Verhalten, Fläche oder
   Muster (nicht nur kleine Zahlenwerte).
3. Elitegegner spawnen zeit-/wellenabhängig, sind an Silhouette und
   violett/roter Emission (`#c65cff` / `#ff2a2a`) sofort erkennbar und lassen
   beim Tod eine 3D-Kiste fallen.
4. Einsammeln einer Kiste löst eine verfügbare Evolution aus (mit eigener
   Evolutions-Anzeige in Violett) oder gewährt sonst Schrott/Heilung/Upgrade.
5. **Abnahme:** Tests für alle Evolutionsrezepte, Elite-Spawns und Kisten-Logik
   grün; Autoplay-FPS-Report >= 60 FPS (1 % Low); Screenshots von Elitegegner,
   Kiste und Evolutionseffekt.

#### Phase 9b – Dauerhafter Fortschritt (Hangar-Upgrades)
1. Schrott aus abgeschlossenen oder verlorenen Runs wird persistent
   gespeichert (`user://progress.cfg`).
2. Im Hangar können dauerhafte Werte (z. B. Hülle, Schaden, Tempo,
   Schrott-Bonus, Magnet) mit Schrott gekauft und zurückgesetzt werden.
3. Ein Run bleibt auch ohne Hangar-Käufe vollständig schaffbar.
4. **Abnahme:** Tests für Persistenz, Kauf/Reset und Werte-Modifikatoren grün;
   Hangar-Screenshot mit Upgrade-UI.

#### Phase 9c – Chassis & Startwaffen
1. Mindestens zwei zusätzliche spielbare Chassis neben dem Colossus, jeweils
   mit eigenen Basiswerten, eigener Startwaffe und 3D-Modell (keine Primitive).
2. Chassis-Auswahl im Hangar mit 3D-Vorschau und gespeicherter Auswahl.
3. **Abnahme:** Tests für Chassis-Definitionen und Start-Loadout grün;
   Hangar- und Ingame-Screenshots aller Chassis.

#### Phase 9d – Arenen & Gegnertypen
1. Mindestens eine zusätzliche Arena (z. B. Außengelände bei Nacht/Regen) mit
   eigenem Lichtaufbau, Bodenmaterial und eigenen Gegnertypen.
2. Arena-Auswahl vor dem Run-Start.
3. **Abnahme:** Tests für Arena-Konfiguration und neue Gegnertypen grün;
   Screenshots der neuen Arena im Spiel.

#### Phase 9e – Bosse & Freischalt-Ziele
1. Weitere Bosse, darunter mindestens ein Boss mit klarer Bedingung (z. B.
   bestimmte Evolution oder Arena).
2. Freischalt-Ziele ohne reinen Grind für Chassis, Arenen, Waffen und Skins
   inkl. Übersichts-UI.
3. **Abnahme:** Tests für Freischalt-Ziele und Boss-Bedingungen grün;
   Screenshots von Freischalt-Übersicht und neuem Boss.

#### Phase 23 – Rückmeldung vom Handheld: schwerer, klarer, lauter
1. Kein Flackern mehr am Handy: Der mobile Renderer zeichnet höchstens acht Decals je
   Objekt. Bodenmarken sind dort jetzt eigene Flächen (`scripts/mark_3d.gd`). Leuchten und
   Schatten lassen sich in den Einstellungen abschalten.
2. Zielen automatisch oder mit dem rechten Stick, umschaltbar im Menü (`scripts/aiming.gd`).
3. Drei Schwierigkeitsgrade, zähere Bosse mit Helfern, seltenere Panzer (`scripts/difficulty.gd`).
4. Vier neue Waffen mit Evolutionen, vier Module, fünf Labor-Upgrades.
5. Der Pilot steht im Hauptmenü frei neben dem Mech; gesperrte Mechs nennen ihre Bedingung.
6. Eigene Soundeffekte und eigene Musik aus `tools/audio/`, Kampfmusik in zwei Schichten.
7. **Abnahme:** Alle Tests grün; Klang, Schwierigkeit und Flackern bestätigt der Test auf dem Gerät.

#### Phase 24 – Feinschliff über das ganze Spiel
1. Kampfbild beruhigt: Feuer gibt den Mech frei (`scripts/veil.gdshaderinc`), Treffer klingen ab
   (`shine` in `scripts/run_simulation.gd`), ferne Erfahrung leuchtet schwächer und sammelt sich.
2. Schwarmwellen zwischen den Ereignissen, etwas mehr Gegner am Anfang, große Ansagen
   (`scripts/ui/run_banner.gd`).
3. Sammelmagnet und Schadensbericht je Waffe (`scripts/damage_report.gd`, `scripts/ui/build_list.gd`).
4. Tastenhinweise je Gerät (`scripts/ui/input_hints.gd`), Laufrichtung nach dem Bildschirm,
   linker Stick mit Ruhezone.
5. Pause mit Aufbau, Ergebnis mit Schaden je Waffe, Auswahl von Mech, Pilot und Arena vor dem Start,
   lesbare Mitwirkende, deutliche Schalter, Abdunklung bis an den Bildschirmrand.
#### Phase 25–28 – Wertigkeit, Updater & Vertiefung (`v0.4.0`–`v0.5.0`)
Siehe [CHANGELOG.md](CHANGELOG.md) für die vollständigen Details zu:
- **Phase 25:** Einsatz-Planung mit 3D-Vorschauen, Strömungs-Feuer/Rauch, vierstufiges Schadensmodell, Schrott-Sicherung.
- **Phase 26:** Drei neue Zwischenaufträge (Soldaten retten, Türme & Stützpunkt einnehmen), Volumen-Explosionen, überarbeitete Piloten, Schwierigkeits-Gates im Hangar.
- **Phase 27:** Selbstständiger In-Game-Updater mit SHA-256-Prüfung, Resume und Rollback für Windows, Linux und Android.
- **Phase 28:** Tageseinsatz, sieben Waffen-Kombos, Arena-Gefahren (Güterzug, flüssiges Metall, Sandsturm), neu modellierter Schwarm und Erstrunden-Tipps.

#### Phase 29 – Kampagne und Baukasten (`v0.7.0`)
Einsätze, Funksprüche und Härte der Kampagne stehen in `scripts/campaign.gd`, Bauteile in `scripts/mech_parts.gd`, Karten in `scripts/site_layouts.gd`, Ränge der Waffen in `scripts/weapon_mastery.gd`.
Mit Bots gemessen: Die neuen Karten sind so schwer wie die alten, und alle acht laufen auf dem PC gleich schnell (rund 11 ms je Bild in Full HD).

#### Phase 30 – Prototypen und Anführer (`v0.8.0`)
Problem: Kisten waren belanglos, Eliten nur größer, und der eigene Mech ging im Schwarm unter.
- Fundstücke stehen in `scripts/prototypes.gd`, Anführer in `scripts/champions.gd`. Beide würfeln mit eigenem Zufall aus dem Seed des Laufs, der Tageseinsatz bleibt für alle gleich.
- `scripts/player_edge.gd` zeichnet den Umriss: zuerst eine Maske im Stencil, dann die Linie nur außerhalb davon. Die schlichte Fassung ohne Vulkan bekommt ihn nicht.
- `scripts/frame_governor.gd` misst die Zeit der Grafikkarte und ändert die Auflösung der 3D-Welt nur nach mehreren langsamen Sekunden, möglichst hinter Karten oder Menüs. Nur am PC. Achtung: Godot 4.7.2 verträgt einfaches Strecken nicht zusammen mit SMAA oder FXAA (Fehler in jedem Bild, 5 Bilder pro Sekunde), `tests/test_governor.gd` passt darauf auf.
- Gemessen (GTX 1060, Full HD, „Hoch“, 200 Gegner): 42 Bilder pro Sekunde bei voller, 59 bei kleinster Auflösung.
- Bosse: `DamageReport.boss_plate` begrenzt den Schaden je Sekunde. In simulierten Runden dauert der Kampf mit starkem Aufbau 23 bis 28 Sekunden, vorher 4 bis 22. Je Prototyp hält der Schwarm 8 % mehr aus.
- Bossangriffe (`scripts/boss_attacks.gd`): Jeder große Angriff ist angekündigt und endet mit offenem Kern (`BossAttacks.open`, doppelter Schaden). `last_phase` schaltet den letzten Kniff frei. Ein Bot, der nicht gezielt ausweicht, braucht mit starkem Aufbau etwa so lange wie vorher und verliert ähnlich viel Hülle.
- Englisch: `scripts/english_text.gd` hält alle Texte, `scripts/english.gd` setzt auch zusammengesetzte Texte um. Neue Texte dort eintragen, `tests/test_english.gd` findet vergessene. Selbst gezeichnete Schrift braucht `English.say`.

Offen:
- Urteil vom Handheld zu 0.8.0: Umriss, Anführer, neue Bossangriffe, Härte mit Prototypen.
- Urteil vom Handheld: Tempo der neuen Karten, Lesbarkeit der Funksprüche, Härte der Kampagne.
- Online-Rangliste: braucht einen Dienst und Entscheidungen zu Betrieb und Datenschutz, bewusst nicht enthalten.
