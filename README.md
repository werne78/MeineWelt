# Meine Welt — Medieval Fantasy 3D Settlement & Siege Game

> **English** | [Deutsch weiter unten](#meine-welt--mittelalterliches-3d-fantasy-aufbauspiel-deutsch)

**Meine Welt** (*My World*) is an isometric 3D medieval fantasy city-builder and night-siege survival game for Windows, built with **Godot Engine 4.3 (Vulkan Forward+)**.

Guide a band of living settlers in an idyllic river valley surrounded by forests, ore-rich hills, and ancient crystal shrines. Issue construction, harvesting, and terraforming orders—and watch your villagers physically build, farm, hunt, fish, forge weapons, celebrate, and rally behind castle walls and automatic gates when creatures of the night attack!

---

## Key Features (End-User Overview)

### 1. A Living World Driven Entirely by Your Villagers
- **Order-Based Gameplay**: Every action in the world is carried out physically by your NPCs. When you place a building, road, bridge, or terraforming task, your settlers walk to the site, hammer scaffolding, dig earth, harvest resources, and haul goods to storage.
- **Daily Needs & Personalities**: Each villager has their own name and dynamically balances **Work**, **Hunger (Eating & Drinking)**, **Energy (Sleeping in Houses)**, and **Morale (Playing & Celebrating in Gardens or around the Campfire)**.
- **Natural Population Growth**: Keep morale high with varied food, clean water, and open beds in houses, and your happy settlers will welcome new villagers into the community.

### 2. Deep Economy, Farming, Hunting, Fishing & Smithing
- **6 Core Resources**: **Wood** (*Holz*), **Stone** (*Steine*), **Food** (*Nahrung*: Grain, Vegetables, Meat, Fish), **Water** (*Wasser*), **Iron Ore** (*Eisenerz*), and **Weapons** (*Schwerter & Schilde*).
- **Agriculture**: Cultivate golden **Grain Fields** (thriving in sunshine for big harvests) and **Vegetable Gardens** (fast harvests and food variety, boosted by rain). Nearby **Wells** and rivers automatically irrigate crops, and you can switch crop types on any field at any time.
- **Wildlife & Waters**: Dispatch hunters from **Hunter's Lodges** to track forest deer and wild boars, or build **Fishing Docks** along riverbanks and lakes to catch fish and draw water.
- **Weapon Forging**: Mine iron ore from hillsides and **Mines**, then smelt ore and timber in the **Weapon Smithy** into broadswords, steel helmets, and heraldic shields that your villagers automatically equip.

### 3. Shape the Terrain (Terraforming)
- Spend gathered resources to command your villagers to reshape the 3D landscape:
  - **Raise Land**: Build defensive hills or fill shallow water to reclaim new buildable land.
  - **Lower Land / Dig Moats**: Carve real water-filled moats and channels that block enemy advances, then span them with **Bridges**.
  - **Flatten Land**: Smooth rough hills into fertile building plots.

### 4. Auto-Connecting Fortifications, Automatic Gates & 3-Tier Upgrades
- **Smart Castle Walls & Corners**: Walls automatically align with neighboring walls and watchtowers, forming seamless straight ramparts, **90° corner bastions** (with glowing night braziers), and T-junctions.
- **Automatic Wall Gates**: Gates swing wide open automatically whenever your villagers approach and lock tightly shut behind them—blocking monsters outside!
- **3 Upgrade Levels for Every Building (Tier 1 → Tier 2 → Tier 3)**: Every structure in the game can be upgraded twice via the Inspector. Upgrades visibly enhance the 3D architecture (cut stone, marble foundations, golden crests/banners) and substantially boost HP, housing, storage, road speed, harvest yields, smithing output, and tower firepower.

### 5. Day/Night Cycle, Dynamic Weather & Nocturnal Sieges
- **Atmosphere & Weather**: Smooth 24-hour sun and moon cycle with real-time shadows, SSAO, chimney smoke, night fireflies, stereo medieval lute & flute music, and 4 weather states (**Sunny**, **Rain**, **Mystic Fog**, **Thunderstorm**).
- **Rally & Survive Until Sunrise**: At nightfall (`20:30`), all villagers automatically pause outdoor jobs (safely saved in queue for morning) and **gather inside the settlement** to defend. Waves of **Shadow Wolves, Zombies, Skeleton Warriors, and Raiders** assault your walls and gates until **Daybreak (`05:30`)**, when the sunlight drives the remaining monsters back and daily life resumes!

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
| **Upgrade a Building** | Click any completed building → click the **Golden Up-Arrow Icon** in the right Inspector |
| **Quick Save / Quick Load** | `F5` (Save Slot I) / `F9` (Load Slot I) — or use the **Save / Load Icons** (Slots `I`–`III`) top-right |
| **Toggle Perspective / Ortho** | `P` |

### Understanding the Icon Interface
- **Top Left**: Resource tiles displaying each resource icon, exact numerical stock, and capacity bar (**Wood**, **Stone**, **Food**, **Water**, **Iron Ore**, **Swords**), followed by **Population**, **Happiness**, and **Open Orders**.
- **Top Right**: **Day/Night Cycle**, **Weather**, **Game Speed** (`Pause`, `1x`, `2x`, `3.5x`), **Defense Alarm Bell**, **Save** (`Slots I–III`), **Load** (`Slots I–III`), **Music/SFX Toggle**, and **Help (`?`)**.
- **Bottom Bar**: Category icons (**Select**, **1. Settlement & Roads**, **2. Food & Resources**, **3. Smithy & Defense**, **4. NPC Orders & Terraforming**) and their building/order icons.
- **Instant Mouse-Over Tooltips**: Hover over *any* icon, bar, event badge, or selected entity to view full details, costs, and stats!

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
3. Press **`F5`** (or click the **Play** button in the top-right corner) to run the game immediately.

### 2. Build a Standalone Windows Executable (`MeineWelt.exe`)
The repository includes a pre-configured `Windows Desktop` preset in `export_presets.cfg` with `binary_format/embed_pck=true`. Exporting produces a **single self-contained `build/MeineWelt.exe`** with all scenes, scripts, shaders, icons, and procedural audio embedded (no external `.pck` file required).

#### Option A — Build via Godot Editor (GUI)
1. Open `project.godot` in **Godot Engine 4.3**.
2. Install the export templates once: click **Editor → Manage Export Templates… → Download and Install** (or choose **Install from File** and select `Godot_v4.3-stable_export_templates.tpz`).
3. Create a `build` folder inside the project directory if it does not exist yet.
4. Open **Project → Export…**, select the **Windows Desktop** preset, and click **Export Project…**.
5. Uncheck **Export With Debug** (for a clean release executable), verify the target path `build/MeineWelt.exe`, and click **Save**.

#### Option B — Build via Command Line (Headless CLI / CI)
Make sure `Godot_v4.3-stable_win64_console.exe` (from the official Godot 4.3 zip) is available and the `4.3.stable` export templates are installed under `%APPDATA%\Godot\export_templates\4.3.stable\`. Then run from the repository root in PowerShell:

```powershell
# 1. Initialize the .godot/ import cache on a fresh clone
Godot_v4.3-stable_win64_console.exe --headless --path . --import

# 2. Create output directory and export the standalone release .exe
New-Item -ItemType Directory -Force -Path build
Godot_v4.3-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "build/MeineWelt.exe"
```

### 3. Run Automated Verification Tests (Optional)
You can run the headless gameplay & mechanics verification suite (testing wall gates, 3-tier upgrades, save/load, and night-siege defense) from PowerShell:

```powershell
Godot_v4.3-stable_win64_console.exe --headless --path . --script res://tests/verify_game.gd
```

---

<hr>

# Meine Welt – Mittelalterliches 3D Fantasy-Aufbauspiel (Deutsch)

**Meine Welt** ist ein isometrisches 3D-Aufbau- und Belagerungsspiel in einer lebendigen mittelalterlichen Fantasy-Welt für Windows (entwickelt mit **Godot Engine 4.3 – Vulkan Forward+**).

Errichte in einem grünen Flusstal Deine eigene Siedlung, gestalte das Gelände um, baue eine blühende Wirtschaft bis hin zur Waffenschmiede auf und verteidige Dein Dorf gemeinsam mit Deinen Siedlern hinter Burgmauern, Wachtürmen und automatischen Toren gegen nächtliche Monsterwellen bis zum Sonnenaufgang!

---

## Das Wichtigste für Spieler im Überblick

- **Alle Aktionen durch lebendige Siedler**: Du gibst Bau-, Sammel-, Jagd-, Angel- und Terraforming-Aufträge vor – Deine Siedler führen alles eigenständig aus und gehen ihren Bedürfnissen nach (**Arbeiten**, **Essen & Trinken**, **Schlafen**, **Spielen & Feiern**). Bei genügend Wohnraum, Nahrung und guter Laune wächst Deine Bevölkerung durch **Nachwuchs**.
- **Vielseitige Wirtschaft**: Sammle und produziere **Holz**, **Steine**, **Nahrung** (*Getreide*, *Gemüse*, *Fleisch*, *Fisch*), **Wasser**, **Eisenerz** sowie **Eisenschwerter, Helme & Wappenschilde** in der **Waffenschmiede**.
- **Weltbearbeitung (Terraforming)**: Hebe neues Bauland aus Flüssen an, grabe echte **Wassergräben** zum Schutz Deiner Burg oder ebne Hügel ein.
- **Intelligente Mauern, Ecken & Mauertore**: Mauern verbinden sich automatisch mit Nachbarmauern und Türmen und bilden 90°-Eckbastionen mit Feuerschalen. **Mauertore** öffnen und schließen sich automatisch nur für Deine Siedler und blockieren Feinde!
- **3 Ausbaustufen für alle Gebäude (Stufe 1 → 2 → 3)**: Jedes Bauwerk lässt sich im Inspektor rechts über das goldene Pfeil-Icon dreistufig aufwerten – für edlere Optik, deutlich höhere Stabilität, mehr Wohn-/Lagerplatz, schnelleres Lauftempo und höhere Erträge (Schmiede Stufe 3 fertigt z. B. **2 Schwerter** pro Vorgang!).
- **Nacht-Verteidigung bis zum Sonnenaufgang**: Bei Einbruch der Nacht pausieren alle Siedler ihre Außenaufträge bis zum Morgen und sammeln sich automatisch in der Siedlung, um Wellen aus **Schattenwölfen, Zombies, Skelettkriegern und Räubern** zurückzudrängen.
- **Speichern & Laden**: 3 Speicher-Slots (`I`, `II`, `III`) oben rechts im HUD oder jederzeit per **`F5`** (Schnellspeichern) und **`F9`** (Schnellladen).

---

## Alle Gebäude & Aufträge

| Kategorie | Element | Funktion & Upgrade-Vorteil (Stufe 1–3) |
|---|---|---|
| **Siedlung** | **Dorfzentrum** | Zentrale Halle, Rohstofflager & nächtlicher Sammelpunkt (4 → 6 → 8 Plätze) |
| **Siedlung** | **Wohnhaus** | Schlafplätze für Siedler & Bevölkerungswachstum (4 → 6 → 8 Plätze, schnellere Erholung) |
| **Siedlung** | **Straße** | Verbindet sich automatisch; erhöht Lauftempo (+55 % → +80 % → +110 %) |
| **Siedlung** | **Brücke** | Überquert Flüsse, Seen & Wassergräben (+45 % → +70 % → +95 % Tempo) |
| **Siedlung** | **Brunnen** | Fördert Trinkwasser & bewässert umliegende Felder automatisch |
| **Siedlung** | **Lagerhaus** | Erhöht das Rohstofflimit (+150 → +260 → +400) & dient als nahes Abgabelager |
| **Siedlung** | **Festgarten** | Ort zum Spielen & Feiern; gibt auf Stufe 2/3 dauerhaften Zufriedenheits-Bonus |
| **Wirtschaft** | **Getreidefeld** | Hoher Getreideertrag (8 → 12 → 16 Nahrung), liebt Sonnenschein |
| **Wirtschaft** | **Gemüsegarten** | Schnelle Gemüseernte (6 → 9 → 13 Nahrung), liebt Regen; Saatgut umschaltbar |
| **Wirtschaft** | **Holzfällerhütte** | Kontinuierliche Holzgewinnung & Bonus beim Bäumefällen |
| **Wirtschaft** | **Bergwerk / Mine** | Fördert fortlaufend Steine und Eisenerz aus der Tiefe |
| **Wirtschaft** | **Jagdhütte** | Jäger erlegen Waldhirsche & Wildschweine für Fleisch |
| **Wirtschaft** | **Fischersteg** | Ufersteg mit Ruderboot zum Fischeangeln & Wasserschöpfen |
| **Militär** | **Waffenschmiede** | Schmiedet aus `2 Erz + 1 Holz` Schwerter, Helme & Schilde (Stufe 3: +2 Waffen!) |
| **Militär** | **Verteidigungsmauer** | Automatische Ausrichtung & Eckbildung; hält Monster nachts auf |
| **Militär** | **Mauertor** | Öffnet sich automatisch für Siedler, bleibt für Monster fest verriegelt |
| **Militär** | **Wachturm** | Feuert Pfeilsalven auf Monster; Upgrades erhöhen Schaden, Tempo & Reichweite |
| **Aufträge** | **Fällen / Abbauen / Jagen / Angeln** | Direkte Sammel- und Jagdbefehle für Deine Siedler |
| **Weltbau** | **Anheben / Graben / Ebnen / Abreißen** | Gelände umformen (gegen Ressourcen) oder Bauwerke rückbauen |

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
2. Starte **Godot Engine 4.3**, klicke auf **Importieren (Import)**, wähle die Datei `project.godot` aus und bestätige mit **Importieren & Bearbeiten**.
3. Drücke **`F5`** (oder klicke oben rechts auf das **Play-Symbol**), um das Spiel sofort zu starten.

### 2. Eigenständige Windows-Executable (`build/MeineWelt.exe`) bauen
In `export_presets.cfg` ist das Export-Profil **Windows Desktop** bereits fertig mit `binary_format/embed_pck=true` eingerichtet. Dadurch entsteht beim Export eine **einzige, komplett eigenständige Datei `build/MeineWelt.exe`**, in der alle Szenen, Skripte, Shader, Icons und prozeduralen Sounds/Musikstücke direkt eingebettet sind (keine separate `.pck`-Datei nötig).

#### Variante A – Über die Godot-Oberfläche (GUI)
1. Öffne `project.godot` in **Godot Engine 4.3**.
2. Installiere einmalig die Export-Vorlagen: **Editor → Export-Vorlagen verwalten… (Manage Export Templates…) → Herunterladen und Installieren (Download and Install)** *(alternativ offline über „Aus Datei installieren“ mit `Godot_v4.3-stable_export_templates.tpz`)*.
3. Lege im Hauptverzeichnis des Projekts (falls noch nicht vorhanden) einen Ordner `build` an.
4. Öffne **Projekt → Exportieren… (Project → Export…)**, wähle das vorkonfigurierte Preset **Windows Desktop** aus und klicke unten auf **Projekt exportieren… (Export Project…)**.
5. Entferne für einen Release-Build den Haken bei **Mit Debug exportieren (Export With Debug)**, prüfe den Zielpfad `build/MeineWelt.exe` und klicke auf **Speichern (Save)**.

#### Variante B – Per Kommandozeile (Headless CLI / Automatisierung)
Stelle sicher, dass `Godot_v4.3-stable_win64_console.exe` verfügbar ist und die `4.3.stable`-Export-Vorlagen unter `%APPDATA%\Godot\export_templates\4.3.stable\` installiert sind. Führe anschließend im Projektverzeichnis in PowerShell folgende Befehle aus:

```powershell
# 1. Projekt-Cache (.godot/) bei einem frischen Klon einmalig initialisieren
Godot_v4.3-stable_win64_console.exe --headless --path . --import

# 2. Zielordner anlegen und eigenständige Release-EXE bauen
New-Item -ItemType Directory -Force -Path build
Godot_v4.3-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "build/MeineWelt.exe"
```

Danach kann `build/MeineWelt.exe` direkt per Doppelklick auf jedem 64-Bit-Windows-10/11-PC gestartet werden.

### 3. Automatische Spielmechanik-Tests ausführen (Optional)
Das Repository enthält ein Headless-Testskript (`tests/verify_game.gd`), das Mauertore, das 3-stufige Gebäude-Upgrade-System, Speichern/Laden sowie die nächtliche Verteidigung automatisch überprüft:

```powershell
Godot_v4.3-stable_win64_console.exe --headless --path . --script res://tests/verify_game.gd
```