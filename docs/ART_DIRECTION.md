# Scrapforge – Art Direction

Verbindlich für jede Änderung an Grafik, Effekten, UI und Audio. Wer ein Asset
hinzufügt oder ändert, prüft es gegen die Checkliste am Ende. Bei Widerspruch
zwischen diesem Dokument und einer Einzelaufgabe gilt dieses Dokument, außer
die Aufgabe hebt eine Regel ausdrücklich auf.

## 1. Leitsatz

**Ein schwerer Kampfmech stampft durch eine zerbombte Stadt, reißt die letzten
Häuser ein und kämpft gegen Schwärme aus rostigen Maschinen.**

Das Bild wirkt wie eine gezeichnete Graphic Novel: dunkle Tuschekonturen, harte
Licht- und Schattenflächen, abgeplatzte Farbe, viel Rost. Die Welt ist braun,
staubig und kaputt. Farbe kommt von Feuer, Kristallen und Warnzonen.

Stimmungsreferenz für Kamera, Lesbarkeit und Effektdichte: Top-down-Mech-Action
wie *The Riftbreaker*. Referenz heißt Zielniveau und Stimmung, nicht Kopie:
keine Assets, Logos, Figuren oder Layouts aus anderen Spielen übernehmen.

## 2. Drei Regeln, die immer gelten

1. **Lesbarkeit vor Schönheit.** Spieler, Gegner, Projektile und Sammelbares
   sind in der Draufsicht in unter einer halben Sekunde zu unterscheiden.
2. **Keine Primitive.** Kein sichtbares Objekt besteht aus nackten Würfeln,
   Zylindern, Kugeln oder flachen Scheiben. Ausnahme: Partikel und kurzlebige
   Effekte.
3. **Ein Stil.** Gezeichneter Comic-Look auf 3D-Modellen. Kein Fotorealismus,
   keine niedlichen Formen, keine Pixel- oder Chiptune-Elemente.

## 3. Farben

Farbe ist Information. Jede Rolle hat genau eine Farbe; sie wird nicht für
etwas anderes verwendet.

| Rolle | Farbe | Hex | Verwendung |
|---|---|---|---|
| Spieler / eigene Waffen | Orange | `ff7a1a` | Mündungsfeuer, Reaktor, eigene Projektile, UI-Hauptakzent |
| Technik / Nutzen / Sammelbares | Cyan | `33f5ff` | Schrott, Schild, Radar, Magnet, EP, UI-Zweitakzent |
| Gegner / Gefahr | Rot | `ff2a2a` | Gegneraugen, Gegnerprojektile, Warnzonen, Boss-Leiste |
| Selten / Evolution | Violett | `c65cff` | Nur Evolutionen und seltene Aufstiege |
| Heilung | Grün | `5dff8a` | Nur Reparatur |
| Umgebung | Sand, Beton, Ziegel, Rost | `a68a63`, `8d8377`, `8a4a2e`, `5a2c18` | Boden, Häuser, Schutt |

Regeln:

- Die Umgebung ist entsättigt. Gesättigte Farbe gibt es nur als Licht oder
  Emission, nie als großflächiger Lack auf Props.
- Der Mech trägt Oliv-Tarnung mit Warnstreifen und cyanfarbenem Visier. Am Kopf
  leuchtet nur das Visier, keine Augen. Skins
  tauschen den Lack.
- Gegner sind schmutzig grau, braun oder rostig mit roten Flächen. Der Spieler hat
  nie Rot, außer als Skin.
- Maximal etwa 10 % der Bildfläche sind gesättigt.
- UI-Farben stehen in `scripts/ui/ui_theme.gd` (`ORANGE`, `CYAN`) und werden
  von dort verwendet, nicht neu definiert.

## 4. Licht und Rendering (PC, Forward+)

- Warmes, tiefes Sonnenlicht mit harten Schatten, dazu kühles, schwaches
  Umgebungslicht. Die Halle und der Verladehof behalten ihr dunkles Licht.
- Licht fällt in zwei Stufen (`comic_diffuse` in `scripts/comic.gdshaderinc`),
  nie als weicher Verlauf.
- Konturen zeichnet `scripts/ink_outline.gdshader` für das ganze Bild aus der
  Tiefe. Kein Modell bringt eigene Konturen mit. Transparente Effekte liegen
  darüber. Gegner und Bosse bekommen keine Konturen (`REAL` in
  `scripts/comic_look.gd`): verrosteter Stahl mit ausgeblichenem Lack
  (jeder Typ hat seine Farbe) und rot glühenden Augen.
- Glow kommt nur von leuchtenden Flächen und Effekten. SSAO und volumetrischer
  Nebel laufen nur im Hangar.
- Tonemapping filmisch (ACES oder AgX). Schwarz bleibt Schwarz, aber der Boden
  ist nie reines Schwarz: Bodendetails sind überall erkennbar.
- Jede Lichtquelle hat eine sichtbare Ursache (Lampe, Feuer, Reaktor, Schuss).
- Android nutzt den Mobile-Renderer und bekommt keine dieser Effekte. Der
  bestehende Mobile-Pfad darf nicht brechen.

## 5. Materialien

- Gegner, Bosse und Mechs tragen gebackene Texturen (`tools/blender/sculpt/`).
  Alle übrigen Modelle tragen keine: Farbe, Umgebungsverdeckung und Oberflächenart
  stehen in den Vertexdaten (`tools/blender/concept/kit.py`), Rost, Kratzer,
  Tarnmuster und Pinselstriche rechnet der Shader. Einzige Textur ist
  `assets/comic/grunge.png`.
- Materialien kommen aus `scripts/comic_look.gd`, nicht aus einzelnen Szenen.
- Abnutzung ist Pflicht: Kratzer an Kanten, Ruß an Mündungen und Düsen, Rost
  in Vertiefungen, Öl am Boden. Kein Objekt sieht fabrikneu aus.
- Emissive Flächen sind klein und haben eine Funktion (Auge, Anzeige, Düse,
  Lauf).
- Skins sind Lack: Sie färben nur lackierte Panzerflächen. Blankes Metall,
  Gelenke, Kabel und Abnutzung bleiben unverändert und liegen über dem Lack.

## 6. Modelle

Richtwerte, keine harten Grenzen. Bei Überschreitung FPS-Report prüfen.

| Typ | Dreiecke |
|---|---|
| Spieler-Mech (gesamt, ohne Module) | bis 27.000 |
| Waffen- und Zusatzmodul | bis 4.000, Minigun und Raketenwerfer bis 18.000 |
| Schwarmgegner (instanziert) | bis 5.300 |
| Boss | bis 40.000 |
| Haus | bis 3.500 |

- Maßstab: 1 Einheit = 1 Meter. Der Spieler-Mech ist rund 2,5 m hoch, Bosse etwa
  doppelt so hoch.
- Formensprache: kantige, abgeschrägte Panzerplatten mit Fugen und Nieten,
  sichtbare Gelenke, Kabel, Antennen, Auspuffrohre.
- Statur des Mechs: breite Schultern, schmale Taille, schwere Beine. Der Helm sitzt
  klein und tief in der Panzerhaube.
- Silhouette zuerst: Jeder Gegnertyp ist aus der Kameraperspektive
  (`scripts/world_3d.gd`, FOV 40, schräg von oben) allein an der Form
  erkennbar. Größe allein reicht nicht als Unterschied.
- Module sitzen sichtbar befestigt an einem Sockel. Nichts schwebt lose am
  Mech, außer es ist spielmechanisch ein umkreisendes Objekt; dann kreist es
  auch in Hangar und Ergebnisbildschirm.
- Die Optik eines Moduls zeigt, was es spielmechanisch tut.
- Aufbereitung über die Skripte in `tools/blender/`, damit sie wiederholbar
  bleibt.

## 7. Umgebung

- Ruinenstadt (Standard): rissige Straßen und Gehwege, Krater, Schutt, Autowracks,
  Rohre und Masten. Am Rand stehen tote Hochhäuser im Staub, zur Kamera hin nur
  niedriger Schutt.
- Häuser sind zerstörbar. Der Mech, stürmende Rammer und Bosse reißen sie ein, der
  Schwarm läuft außen herum. Schutt bleibt liegen und versperrt nichts.
- Gebäude zeigen Schaden, bevor sie fallen: Löcher, Ruß, fehlende Stockwerke, Rauch.
- Häuser sind oben offen und höchstens so hoch, dass sie Gegner nicht lange
  verdecken.
- Halle und Verladehof: Platten, Roste, Ölflecken, Container, Wände.
- Arena-Grenzen sind Teil der Welt (Schuttwälle, Wände, Zäune), keine
  leuchtenden Linien.
- Tiefe durch Nebel und abgedunkelten Hintergrund, nie durch harte Schwärze.

## 8. Effekte

- Waffen haben Wucht: Mündungsblitz mit kurzem Licht, Leuchtspur, Einschlag
  mit Funken, Rauch. Projektile sind gestreckte Leuchtspuren oder Modelle,
  keine Kugeln.
- Raketen sind Modelle und ziehen weiße, gezeichnete Rauchfahnen
  (`scripts/comic_puff.gdshader`). Einstürze machen braunen Staub.
- Treffer: kurzer heller Flash am Gegner plus Funken. Tod: Explosion, Trümmer,
  Brandfleck auf dem Boden.
- Gegnerprojektile und Gefahrenzonen sind rot und heller als alles andere im
  Bild.
- Effekte sind kurz (meist unter 0,5 s) und verdecken den Spieler nie
  dauerhaft.
- Schadenszahlen: groß genug zum Lesen, Orange für normal, Weiß-Gelb für
  kritisch.
- Bildschirmwackeln nur bei schweren Ereignissen und abschaltbar (Einstellung
  existiert).

## 9. UI

- Vernietete Stahlplatten mit Kratzern, Eckstücken und Warnstreifen, Orange und
  Cyan, klare Großbuchstaben. Gezeichnet wird mit `scripts/ui/forge_draw.gd`,
  nicht mit Bilddateien.
- Das HUD belegt nur die Bildränder. Die Bildmitte bleibt frei.
- Bauteile zeigen auf dem PC ein Bild ihres echten 3D-Modells. Alle anderen
  Icons (und Bauteile auf Android) sind einfarbige Piktogramme im selben
  Strichstil.
- Jede Animation unter 0,25 s. Kein Element blinkt dauerhaft.

## 10. Audio

- Sound gehört zur Art Direction: schwer, metallisch, mechanisch.
- Musik: düsterer Industrial-/Synth-Soundtrack. Keine Chiptune-Musik.
- Jede Waffe hat einen eigenen, tiefen Schuss-Sound. Schritte des Mechs sind
  hörbar.

## 11. Quellen und Lizenzen

- Erlaubt: CC0 und CC BY 4.0. Bevorzugte Quellen: Poly Haven (HDRI, Texturen,
  Modelle), ambientCG (Texturen), Sketchfab (nur Modelle mit Download und
  passender Lizenz), OpenGameArt und Freesound (nur CC0 / CC BY).
- Verboten: NC, ND, "Editorial", unklare Lizenz, Modelle aus anderen Spielen,
  KI-generierte Assets ohne geklärte Rechte.
- Jedes Fremdasset wird im selben Commit in `CREDITS.md` eingetragen: Titel,
  Autor, Link, Lizenz, Art der Bearbeitung.
- Fremdassets liegen unter `assets/third_party/<quelle>/<name>/`.

## 12. Checkliste vor jedem Commit mit sichtbarer Änderung

- [ ] Passt zum Leitsatz (Abschnitt 1)?
- [ ] Keine sichtbaren Primitive, kein Stilbruch?
- [ ] Farben nach Rollentabelle, Umgebung entsättigt?
- [ ] Spieler und Gegner in der Draufsicht sofort unterscheidbar?
- [ ] Material aus `ComicLook` mit Abnutzung, Leuchten nur mit Funktion?
- [ ] Lizenz erlaubt und in `CREDITS.md` eingetragen?
- [ ] Tests grün, FPS-Report vorher/nachher verglichen?
- [ ] Vorher/Nachher-Screenshot aus der Spielkamera erstellt?
