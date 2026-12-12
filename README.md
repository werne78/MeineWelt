# Meine Welt — Medieval Fantasy 3D Settlement & Siege Game

> **English** | [Deutsch weiter unten](#meine-welt--mittelalterliches-3d-fantasy-aufbauspiel-deutsch)

**Meine Welt** (*My World*) is an isometric 3D medieval fantasy city-builder and night-siege survival game for Windows, built with **Godot Engine 4.3 (Vulkan Forward+)**.

Guide a band of living settlers across selectable biomes (**River Valley**, **Highland Pass**, **Island Archipelago**) and **Four Seasons**. Issue construction, harvesting, shrine-consecration, raid, and terraforming orders—and watch your Knights, Archers, and Herbal Healers build, mill flour, bake bread, research rune magic, trade with traveling caravans, and rally behind castle walls and automatic gates when creatures of the night and **Blood-Moon Bosses** attack!

---

## Key Features (End-User Overview)

### 1. Biomes, World Seeds, Four Seasons & Dynamic Events
- **3 Map Biomes & 3 Difficulty Modes**: Click the **World Globe Icon** top-right at any time to generate a new world with a custom **Seed** across **River Valley**, **Highland Pass** (narrow ore-rich canyons), or **Island Archipelago** (multi-island bridge building), in **Peaceful**, **Standard**, or **Siege Mode**.
- **Four Dynamic Seasons (Spring, Summer, Autumn, Winter)**: Watch cherry blossoms bloom in Spring, golden wheat ripen in Summer, forests turn amber and crimson in Autumn, and snow blanket the valley in Winter—where fields go dormant and houses burn **Firewood** for warmth!
- **Active Daytime Events & Ancient Crystal Shrines**:
  - **Consecrate 3 Crystal Shrines** on the hills to earn **Runestones** and unlock permanent realm blessings (*Sun Blessing*, *Stone Skin*, *Light Aura*).
  - **Traveling Merchant Caravan**: Click the covered wagon when it visits town to trade wood, stone, or runes for bread, bows, swords, and supplies.
  - **Wandering Refugees**: Accept `+2` new settlers immediately via the top-left event banner—at the risk of luring extra raiders at night.
  - **Monster Lairs**: Dispatch a daytime raid squad to destroy enemy camps on the map border for Runestone loot before they reinforce night waves.

### 2. Multi-Stage Economy, Farming, Bakery, Academy & Royal Wonder
- **8 HUD Resources + Flour**: **Wood**, **Stone**, **Food** (*Bread*, *Grain*, *Vegetables*, *Meat*, *Fish* + *Flour*), **Water**, **Iron Ore**, **Swords**, **War Bows**, and **Runestones**.
- **Production Chains**: Harvest **Grain Fields** → mill **Flour** in the rotating **Windmill** → bake hearty **Bread** in the brick **Bakery** (operates all Winter and boosts happiness!).
- **Rune Academy & 4 Technologies**: Spend Runestones to research **Steel Tempering** (`+25%` weapon damage), **Master Masonry** (`+35%` building/wall HP), **Crop Rotation & Storage** (`+30%` harvest/bakery yield & `-40%` winter firewood use), and **Rune Arrows** (frost-slowing magic arrows).
- **Milestones & Royal Wonder**: Grow from *Hamlet* → *Village* → *Fortified Town* → *Royal Castle* by constructing the monumental **Royal Beacon (`2x2` Wonder)** and surviving the **Final Grand Siege**!

### 3. Combat Classes, Tactical Enemies & Blood-Moon Bosses
- **3 Villager Combat Roles**:
  - **Knight Guards** (*Weapon Smithy*): Steel helmet, heraldic shield & iron broadsword for frontline melee tanking.
  - **Archers** (*Bowyer*): Ranger hood, quiver & war bow—shoot over castle walls with bonus range near fortifications and counter flying enemies!
  - **Herbal Healers** (*Tavern & Herbalist* / Villager Inspector): Wield glowing healing staffs to restore injured defenders' HP mid-battle, while the **Tavern** grants celebrating settlers a `+20%` Valor combat buff.
- **Tactical Night Waves & Blood Moons (Every 5th Night)**:
  - Face **Shadow Wolves**, **Zombies**, **Skeleton Warriors**, **Raiders**, **Goblin Archers** (shoot over walls), **Siege Trolls** (`2.35x` damage to walls/gates), and **Flying Gargoyles** (soar over moats and walls!).
  - Every 5th night rises a crimson **Blood Moon** accompanied by medieval war-drum battle music and a mighty Boss: the **Blood-Moon Siege Ogre**, **Bone Necromancer** (summons skeletons), or **Shadow Alpha Wolf**!

---

## Controls & Shortcuts

| Action | Mouse / Keyboard |
|---|---|
| **Pan Camera** | `W` `A` `S` `D`, Arrow Keys, or **Hold Right Mouse Button & Drag** |
| **Rotate Camera (45°)** | `Q` / `E` or **Hold Middle Mouse Button & Drag** |
| **Zoom In / Out** | **Mouse Wheel** |
| **Center on Town Center** | `Space` or `Home` |
| **Select / Place / Issue Order** | **Left Mouse Click** (drag-place supported for Roads, Walls, Bridges & Harvest orders) |
| **Cancel Active Tool** | **Right Mouse Click** or `ESC` |
| **Upgrade / Research / Trade** | Click any building, shrine, villager, merchant, or lair → use the **Right Inspector Icons** |
| **New World / Biome / Difficulty** | Click the **World Globe Icon** in the top-right bar |
| **Quick Save / Quick Load** | `F5` (Save Slot I) / `F9` (Load Slot I) — or use the **Save / Load Icons** (Slots `I`–`III`) |

---

## Building & Running from Source

### System & Build Requirements
- **Operating System**: Windows 10 / 11 (64-bit)
- **Graphics**: Vulkan 1.0+ compatible GPU (Godot Forward+ renderer)
- **Engine**: [Godot Engine 4.3 Stable (Standard / GDScript, 64-bit)](https://godotengine.org/download/archive/4.3-stable/) — *no C#/.NET SDK or C++ compiler required*
- **Export Templates**: **Godot `4.3.stable` Export Templates** (required only when exporting a standalone `.exe`)

### 1. Run Directly in the Godot Editor
1. Clone or download this repository:
   ```powershell
   git clone https://github.com/werne78/MeineWelt.git
   cd MeineWelt
   ```
2. Launch **Godot Engine 4.3**, click **Import**, select `project.godot`, and click **Import & Edit**.
3. Press **`F5`** to run the game immediately.

### 2. Build a Standalone Windows Executable (`MeineWelt.exe`)
`export_presets.cfg` ships with a pre-configured `Windows Desktop` preset (`binary_format/embed_pck=true`), producing a **single self-contained `build/MeineWelt.exe`**.

#### Option A — Build via Godot Editor (GUI)
1. Open `project.godot` in **Godot Engine 4.3**.
2. Install export templates once via **Editor → Manage Export Templates… → Download and Install**.
3. Create a `build` folder inside the project directory if it does not exist yet.
4. Open **Project → Export…**, select **Windows Desktop**, click **Export Project…**, uncheck **Export With Debug**, and save to `build/MeineWelt.exe`.

#### Option B — Build via Command Line (Headless CLI / CI)
```powershell
# 1. Initialize the .godot/ import cache on a fresh clone
Godot_v4.3-stable_win64_console.exe --headless --path . --import

# 2. Create output directory and export the standalone release .exe
New-Item -ItemType Directory -Force -Path build
Godot_v4.3-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "build/MeineWelt.exe"
```

### 3. Run Automated Verification Tests (Optional)
```powershell
Godot_v4.3-stable_win64_console.exe --headless --path . --script res://tests/verify_game.gd
```

---

<hr>

# Meine Welt – Mittelalterliches 3D Fantasy-Aufbauspiel (Deutsch)

**Meine Welt** ist ein isometrisches 3D-Aufbau- und Belagerungsspiel in einer lebendigen mittelalterlichen Fantasy-Welt für Windows (**Godot Engine 4.3 – Vulkan Forward+**).

Wähle Dein Startbiom (**Flusstal**, **Gebirgspass** oder **Inselgruppe**), führe Deine Siedler durch alle **vier Jahreszeiten**, errichte mehrstufige Produktionsketten von der **Windmühle** und **Bäckerei** bis zur **Runen-Akademie**, weihe antike **Kristallschreine** und verteidige Deine Festung mit **Ritterwachen**, **Bogenschützen** und **Kräuterheilern** gegen taktische Monsterwellen und **Blutmond-Bosse** bis zur Krönung Deiner **Königsburg**!

---

## Highlights & Erweiterungen im Überblick

- **3 Karten-Biome, Welt-Seed & 3 Schwierigkeitsgrade**: Über das **Globus-Icon** oben rechts frei wählbar (*Flusstal*, *Gebirgspass*, *Inselgruppe* | *Friedlicher Aufbau*, *Standard*, *Belagerungs-Modus*).
- **Vier Jahreszeiten & Winter-Vorratswirtschaft**: Blüten im Frühling, Sommerernte, gold-roter Herbstwald und verschneiter Winter mit Schneefall – im Winter ruhen Felder und Häuser verbrauchen **Brennholz** zum Heizen!
- **Tiefere Wirtschaft & Forschung**:
  - **8 HUD-Ressourcen + Mehl**: *Holz*, *Steine*, *Nahrung* (*Brot*, *Getreide*, *Gemüse*, *Fleisch*, *Fisch*), *Wasser*, *Eisenerz*, *Schwerter*, *Kriegsbögen* und *Runensteine*.
  - **Produktionskette**: *Getreidefeld → Windmühle (Mehl) → Bäckerei (Brot)* – nährstoffreich, stimmungshebend und winterfest.
  - **Runen-Akademie**: 4 erforschbare Dorf-Technologien (*Stahlhärtung*, *Maurermeister*, *Fruchtfolge & Vorrat*, *Runenpfeile*).
- **3 Kampfklassen, Spezialgegner & Blutmond-Bosse**:
  - **Ritterwachen** (*Schmiede*), **Bogenschützen** (*Bogenmacherei*, schießen über Mauern & treffen Fluggegner) und **Kräuterheiler** (*Taverne* / Inspektor, heilen Verbündete im Kampf).
  - Neue Angreifer wie **Goblin-Bogenschützen**, **Belagerungs-Trolle** und fliegende **Schatten-Gargoyles** sowie alle 5 Nächte ein roter **Blutmond** mit Kriegstrommel-Musik und Bossen (**Belagerungsoger**, **Knochen-Nekromant**, **Schatten-Alphawolf**).
- **Aktive Tages-Events & Weltwunder**:
  - Weihe **3 Kristallschreine** für dauerhafte Segen (*Sonnensegen*, *Steinhaut*, *Lichtaura*), handle mit dem **fahrenden Händler** (Planwagen), nimm **Flüchtlinge** auf, stürme **Monsterlager** am Kartenrand und errichte das **Königs-Leuchtfeuer (`2x2` Weltwunder)**!

---

## Alle 23 Gebäude & Aufträge

| Kategorie | Element | Funktion & Upgrade-Vorteil (Stufe 1–3) |
|---|---|---|
| **Siedlung** | **Dorfzentrum** | Zentrale Halle, Rohstofflager & nächtlicher Sammelpunkt (4 → 6 → 8 Plätze) |
| **Siedlung** | **Wohnhaus** | Schlafplätze & Nachwuchs (4 → 6 → 8 Betten; heizt im Winter mit Brennholz) |
| **Siedlung** | **Straße** | Verbindet sich automatisch, bildet Straßenlaternen & erhöht Tempo (+55 % → +110 %) |
| **Siedlung** | **Brücke** | Überquert Flüsse, Seen & Wassergräben (+45 % → +95 % Tempo) |
| **Siedlung** | **Brunnen** | Fördert Trinkwasser & bewässert umliegende Felder automatisch |
| **Siedlung** | **Lagerhaus** | Erhöht das Rohstofflimit (+150 → +260 → +400) & dient als nahes Abgabelager |
| **Siedlung** | **Festgarten** | Erholungsort zum Spielen; gibt auf Stufe 2/3 dauerhaften Zufriedenheits-Bonus |
| **Siedlung** | **Taverne & Kräuterstube** | Starke Moral-Aura, verleiht Feiernden +20 % Tapferkeit & bildet Heiler aus |
| **Siedlung** | **Königs-Leuchtfeuer** | `2x2` Weltwunder: Krönt die Königsburg & entfacht die finale Großbelagerung! |
| **Wirtschaft** | **Getreidefeld** | Hoher Getreideertrag (8 → 12 → 16), ideal für Windmühle & Bäckerei |
| **Wirtschaft** | **Gemüsegarten** | Schnelle Gemüseernte (6 → 9 → 13), Saatgut jederzeit umschaltbar |
| **Wirtschaft** | **Windmühle** | Mahlt Getreide zu Mehl (drehende Flügel, arbeitet auch im Winter!) |
| **Wirtschaft** | **Bäckerei** | Backt aus Mehl ofenfrisches Brot (+14 → +20 → +26 Nahrung & Moralbonus) |
| **Wirtschaft** | **Holzfällerhütte** | Kontinuierliche Holz- & Brennholzgewinnung |
| **Wirtschaft** | **Bergwerk / Mine** | Fördert Steine & Eisenerz (ab Stufe 2 auch Chance auf Runensteine!) |
| **Wirtschaft** | **Jagdhütte** | Jäger erlegen Waldhirsche & Wildschweine (auch im Winter aktiv) |
| **Wirtschaft** | **Fischersteg** | Ufersteg mit Wasserrad & Ruderboot zum Angeln & Wasserschöpfen |
| **Militär** | **Waffenschmiede** | Schmiedet aus `2 Erz + 1 Holz` Schwerter, Helme & Schilde (Stufe 3: +2 Waffen) |
| **Militär** | **Bogenmacherei** | Fertigt aus `2 Holz + 1 Erz` Kriegsbögen für Bogenschützen (Stufe 3: +2 Bögen) |
| **Militär** | **Verteidigungsmauer** | Automatische Ausrichtung & Eckbastionen mit Feuerschalen |
| **Militär** | **Mauertor** | Öffnet sich automatisch für Siedler, bleibt für Monster fest verriegelt |
| **Militär** | **Wachturm** | Feuert Pfeile auf Boden- & Flugmonster; Upgrades steigern Schaden & Reichweite |
| **Militär** | **Runen-Akademie** | Erforscht 4 Dorf-Technologien & läutert aus Stein + Erz neue Runensteine |
| **Aufträge** | **Sammeln / Schrein / Raid / Weltbau** | Holz, Erz, Jagd, Angeln, **Kristallschrein weihen**, **Monsterlager stürmen** & **Terraforming** |

---

## Spiel starten, selbst bauen (`MeineWelt.exe`) & testen

### System- & Bau-Voraussetzungen
- **Betriebssystem**: Windows 10 / 11 (64-Bit)
- **Grafikkarte**: Vulkan-1.0-fähige GPU (Godot Forward+ Renderer)
- **Engine (zum Öffnen & Kompilieren)**: [Godot Engine 4.3 Stable (Standard / GDScript, Windows 64-Bit)](https://godotengine.org/download/archive/4.3-stable/) – *kein .NET/C#-SDK und kein C++-Compiler erforderlich*
- **Export-Vorlagen**: **Godot `4.3.stable` Export Templates** (nur für den Export als eigenständige `.exe` nötig)

### 1. Direkt aus dem Quellcode im Godot-Editor starten
1. Klone oder entpacke dieses Repository:
   ```powershell
   git clone https://github.com/werne78/MeineWelt.git
   cd MeineWelt
   ```
2. Starte **Godot Engine 4.3**, importiere `project.godot` und drücke **`F5`**.

### 2. Eigenständige Windows-Executable (`build/MeineWelt.exe`) bauen
In `export_presets.cfg` ist das Export-Profil **Windows Desktop** mit `binary_format/embed_pck=true` vorkonfiguriert und erzeugt eine **einzige, komplett eigenständige `build/MeineWelt.exe`**.

#### Variante A – Über die Godot-Oberfläche (GUI)
1. Öffne `project.godot` in **Godot Engine 4.3**.
2. Installiere einmalig die Export-Vorlagen über **Editor → Export-Vorlagen verwalten… → Herunterladen und Installieren**.
3. Lege im Projektordner einen Unterordner `build` an (falls noch nicht vorhanden).
4. Öffne **Projekt → Exportieren…**, wähle **Windows Desktop**, klicke auf **Projekt exportieren…**, entferne den Haken bei **Mit Debug exportieren** und speichere nach `build/MeineWelt.exe`.

#### Variante B – Per Kommandozeile (Headless CLI)
```powershell
# 1. Projekt-Cache (.godot/) bei einem frischen Klon einmalig initialisieren
Godot_v4.3-stable_win64_console.exe --headless --path . --import

# 2. Zielordner anlegen und eigenständige Release-EXE bauen
New-Item -ItemType Directory -Force -Path build
Godot_v4.3-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "build/MeineWelt.exe"
```

### 3. Automatische Spielmechanik-Tests ausführen (Optional)
```powershell
Godot_v4.3-stable_win64_console.exe --headless --path . --script res://tests/verify_game.gd
```
