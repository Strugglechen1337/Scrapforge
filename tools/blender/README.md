# Skulptierte Modelle (Mechs, Piloten, Panzer, Handwaffen)

`assets/sculpt/` entsteht mit `tools/blender/sculpt/` aus Distanzfeldern (numpy und openvdb),
wird vereinfacht und mit gebackenen Texturen ausgegeben:
`_a` Farbe, `_n` Normalen, `_m` Material, `_z` Lackzonen (nur Mechs).

```powershell
& 'D:/DevCache/blender/blender-5.2.3-windows-x64/blender.exe' -b --factory-startup -P tools/blender/sculpt/build_people.py -- m standard
```

Ein Modell dauert drei bis fünf Minuten und braucht bis zu 2 GB Arbeitsspeicher,
also höchstens drei zugleich bauen. Zum Ausprobieren:
`HEAD_ONLY=1` baut nur den Kopf, `SKIN=1000` kleinere Texturen, `SCULPT_OUT` legt
das Ergebnis in einen anderen Ordner. Köpfe und Haare stehen in `faces.py`,
Körper und Falten in `people.py`, Farben in `look.py`.

# Comic-Modelle (Mechs, Waffen, Gegner, Bosse, Stadt, Hangar)

Alle Modelle unter `assets/comic/` entstehen aus Code, ohne Fremdassets:

```powershell
& 'D:/DevCache/blender/blender-5.2.3-windows-x64/blender.exe' -b --factory-startup -P tools/blender/concept/build.py -- swarm bosses titans parts loot mechs weapons arsenal city grounds hangar noise
```

Einzelne Gruppen reichen. `kit.py` erklärt die Vertexdaten, die die Shader
erwarten. Neue GLBs brauchen in ihrer `.import`-Datei `meshes/generate_lods=false`,
sonst zerlegt Godot die harten Kanten.

# Colossus preprocessing

The source is the externally downloaded, extracted Sketchfab model; do not put
the source download in the repository. The script only imports data and never
executes anything from the download. With Blender 5.2.3:

```powershell
$env:TEMP = 'D:/DevCache/blender/temp'
$env:TMP = 'D:/DevCache/blender/temp'
$env:BLENDER_USER_CONFIG = 'D:/DevCache/blender/config'
$env:BLENDER_USER_SCRIPTS = 'D:/DevCache/blender/scripts'
& 'D:/DevCache/blender/blender-5.2.3-windows-x64/blender.exe' --background --factory-startup --python tools/blender/prepare_colossus.py -- --source D:/Temp/scrapforge-sketchfab/extracted/810e57d8fbff4d5dab1e5683ec8bc65a/scene.gltf --output D:/DevCache/blender/temp/colossus-static.glb
```

This is an intermediate static mesh, reduced to approximately 28,000 triangles
and with textures capped at 2048 pixels. Split it into the rigid hierarchy used
by the game with:

```powershell
& 'D:/DevCache/blender/blender-5.2.3-windows-x64/blender.exe' --background --factory-startup --python tools/blender/split_colossus.py -- --source D:/DevCache/blender/temp/colossus-static.glb --output assets/third_party/sketchfab/colossus/colossus-parts.glb
```

The sculpt is a single asymmetrical mesh; faces are divided by position and
the pivots are placed at the joints. Godot animates the rigid parts in code.

# Sketchfab enemy pipeline

Blender 5.2.3 imports the extracted glTF as data; do not execute anything from the download. In PowerShell, from the repository root:

```powershell
$env:BLENDER_USER_CONFIG='D:/DevCache/blender/config'
$env:BLENDER_USER_SCRIPTS='D:/DevCache/blender/scripts'
$env:TEMP='D:/DevCache/blender/temp'
$env:TMP='D:/DevCache/blender/temp'
& 'D:/DevCache/blender/blender-5.2.3-windows-x64/blender.exe' --background --python tools/blender/process_enemy.py
```

Optionally pass `-- <extracted-directory> <output-directory>` after the script path. The script checks the 2,500-triangle budget, evaluates the original walk at 32 samples, recolors the 512-pixel source texture, and writes the GLB, the color image and the lossless VAT PNG. The mesh's second UV layer identifies each vertex's VAT texel. VAT rows store deltas in Godot coordinates; the shader uses nearest sampling and a per-instance phase. The small metadata file records the range, rows, image height and clip duration; update shader constants if a different source changes them. The VAT is data and must remain losslessly imported without mipmaps or sRGB conversion. Only the processed output is committed, never the source download.

GLB-Texturen bleiben eingebettet; die eingecheckten Godot-Importe verwenden Basis Universal und erzeugen keine separaten Texturkopien. Den Boss nach der Blender-Aufbereitung mit Pillow optimieren: `python tools/blender/optimize_glb.py assets/third_party/sketchfab/boss_spider/boss_spider.glb 1024`. Opake Bilder werden mit hoher Qualit?t als JPEG gespeichert, transparente Bilder bleiben PNG.
