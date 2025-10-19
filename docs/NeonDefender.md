# NEON DEFENDER

```
███╗   ██╗███████╗ ██████╗ ███╗   ██╗    ██████╗ ███████╗███████╗███████╗███╗   ██╗██████╗ ███████╗██████╗
████╗  ██║██╔════╝██╔═══██╗████╗  ██║    ██╔══██╗██╔════╝██╔════╝██╔════╝████╗  ██║██╔══██╗██╔════╝██╔══██╗
██╔██╗ ██║█████╗  ██║   ██║██╔██╗ ██║    ██║  ██║█████╗  █████╗  █████╗  ██╔██╗ ██║██║  ██║█████╗  ██████╔╝
██║╚██╗██║██╔══╝  ██║   ██║██║╚██╗██║    ██║  ██║██╔══╝  ██╔══╝  ██╔══╝  ██║╚██╗██║██║  ██║██╔══╝  ██╔══██╗
██║ ╚████║███████╗╚██████╔╝██║ ╚████║    ██████╔╝███████╗██║     ███████╗██║ ╚████║██████╔╝███████╗██║  ██║
╚═╝  ╚═══╝╚══════╝ ╚═════╝ ╚═╝  ╚═══╝    ╚═════╝ ╚══════╝╚═╝     ╚══════╝╚═╝  ╚═══╝╚═════╝ ╚══════╝╚═╝  ╚═╝
```

[![Version](https://img.shields.io/badge/version-0.3.6-cyan.svg)](https://github.com/yourusername/neon-defender)
[![Godot](https://img.shields.io/badge/Godot-4.5-blue.svg)](https://godotengine.org)
[![Platform](https://img.shields.io/badge/platform-Android-green.svg)](https://developer.android.com)
[![License](https://img.shields.io/badge/license-MIT-purple.svg)](LICENSE)

> **Neon cyberpunk auto-shooter tower defense with AI-driven testing and 100% procedural visuals**

Architecturally sound indie game built with signal-driven architecture, JSON-driven data systems, and contract-based AI for automated testing. Zero external assets - all graphics generated via shaders and procedural code.

---

## Table of Contents

- [Overview](#overview)
- [Architecture Highlights](#architecture-highlights)
- [Tech Stack](#tech-stack)
- [Current Features](#current-features)
- [Roadmap](#roadmap)
- [Development Principles](#development-principles)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Development Status](#development-status)

---

## Overview

**Neon Defender** is a tower defense game where auto-targeting meets manual skill expression. Control a platform defending against waves of neon enemies using mounted weapons and strategic positioning.

### Core Gameplay Loop

```
   ╔════════════════════╗
   ║   WAVE MANAGER     ║ ← JSON-driven enemy composition
   ╚═════════╤══════════╝
             │ (spawns)
             ▼
   ┌──────────────────────┐
   │   ENEMIES (9 types)  │ ← Component-based (Stats/Visual/Movement/Attack)
   │ • Melee/Ranged/Demo  │
   │ • Regular/Elite/Boss │
   └──────────┬───────────┘
              │ (attack)
              ▼
   ╔════════════════════════╗
   ║   DOME (shield)        ║ ← HP ownership, signal-driven damage
   ╚═════════╤══════════════╝
             │ (protects)
             ▼
   ╔════════════════════════╗
   ║   PLATFORM             ║ ← User/AI control
   ║ [Weapon] [Weapon] [...] ║ ← Multi-slot system (JSON-driven)
   ╚════════════════════════╝
```

**Flow**:

1. **Enemies spawn** from top of screen (wave-based)
2. **Platform weapons auto-fire** at nearest threats
3. **Manual override** - Player movement redirects targeting (skill layer)
4. **Protect Dome HP** - Enemy attacks drain shield
5. **Wave completion** → Next wave → Level complete → Unlock progression

### Key Mechanics

- **Auto-targeting baseline** - Weapons automatically engage enemies (solid but not optimal)
- **Manual override** - Movement influences weapon targeting zones (skill expression)
- **Multi-weapon slots** - Platform API supports N weapons (not hardcoded dual)
- **AI Player mode** - Automated testing (SimpleAI baseline for balance validation)
- **Procedural visuals** - 100% shader-based rendering (neon glow, HP bars, particle effects)

---

## Architecture Highlights

### Signal-Driven Architecture

**Zero Polling Philosophy** - UI updates only on events, not every frame.

```mermaid
sequenceDiagram
    participant BaseDome
    participant GameRun
    participant GameHUD

    BaseDome->>BaseDome: take_damage(amount)
    BaseDome->>GameRun: health_changed(current, max)
    GameRun->>GameHUD: player_health_changed(current, max)
    GameHUD->>GameHUD: Update HP bar visual
```

**Benefits**:

- **~90x fewer operations** than polling approach
- **Event-driven updates** - Zero `_process()` loops in UI layer
- **Performance-first** - Only compute when state actually changes
- **Scalable** - Adding UI elements doesn't increase frame cost

**Real-world impact**: GameHUD updates HP bar only when BaseDome takes damage, not every frame.

### JSON-Driven Data Systems

All game entities defined in JSON files (zero hardcoded stats):

| System       | JSON File                            | Configuration                               |
| ------------ | ------------------------------------ | ------------------------------------------- |
| **Levels**   | `assets/levels/level_1.json`         | Wave composition, enemy counts, timing      |
| **Enemies**  | `assets/enemies/regular_melee.json`  | HP, damage, speed, attack range             |
| **Weapons**  | `assets/weapons/weapon_stats.json`   | Fire rate, bullet damage, speed             |
| **Platform** | `assets/platform/base_platform.json` | Speed, acceleration, friction, weapon slots |
| **Dome**     | `assets/dome/base_dome.json`         | Max HP, type, properties                    |

**DataManager Pattern**:

```mermaid
graph LR
    JSON[JSON Files] -->|load| Manager[DataManager Autoload]
    Manager -->|parse| Component[Entity Component]
    Component -->|instantiate| Runtime[Runtime Instance]

    style JSON fill:#2a2a2a,stroke:#00ffff,stroke-width:2px
    style Manager fill:#2a2a2a,stroke:#ff00ff,stroke-width:2px
    style Component fill:#2a2a2a,stroke:#00ff00,stroke-width:2px
```

**Benefits**:

- **Balance tweaking** without code changes (designers can edit JSON directly)
- **Data validation** at load time (fail fast on malformed configs)
- **Single source of truth** - Stats live in JSON, not scattered across scripts
- **Easy A/B testing** - Swap JSON files to test different balance configs

**Example** (Enemy definition):

```json
{
  "type": "regular_melee",
  "hp": 2,
  "damage": 1,
  "speed": 150,
  "attack_range": 0,
  "visual": {
    "shape": "square",
    "size": 40,
    "color": "#ff0000"
  }
}
```

### Component-Based Entity Design

**Enemy System** - 9 variants from 4 reusable components:

```mermaid
graph TD
    Enemy[Enemy Scene] --> Stats[EnemyStats]
    Enemy --> Visual[EnemyVisual]
    Enemy --> Movement[EnemyMovement]
    Enemy --> Attack[EnemyAttack]

    Attack --> Melee[Melee: Contact Damage]
    Attack --> Ranged[Ranged: Bullet Shooter]
    Attack --> Demo[Demolition: Kamikaze]

    Stats --> JSON[JSON Definition]
    Visual --> Procedural[ProceduralVisual Utility]

    style Enemy fill:#2a2a2a,stroke:#00ffff,stroke-width:3px
    style Stats fill:#2a2a2a,stroke:#ff00ff,stroke-width:2px
    style Visual fill:#2a2a2a,stroke:#ff00ff,stroke-width:2px
    style Movement fill:#2a2a2a,stroke:#ff00ff,stroke-width:2px
    style Attack fill:#2a2a2a,stroke:#ff00ff,stroke-width:2px
```

**Separation of Concerns**:

- **EnemyStats** - Data holder (HP, speed, damage, range) + JSON parsing
- **EnemyVisual** - Procedural shapes (Square/Hexagon/Triangle) + HP bar rendering
- **EnemyMovement** - Move toward BaseDome until attack range → signal on arrival
- **EnemyAttack** - 3 variants: Melee (contact), Ranged (bullets), Demolition (suicide)

**Platform System** - JSON-driven player control:

```mermaid
graph TD
    Platform[Platform Scene] --> PlatformStats[Stats Component]
    Platform --> PlatformVisual[Visual Component]
    Platform --> InputProvider[Input Abstraction]

    InputProvider --> UserInput[Keyboard + Touch]
    InputProvider --> AIInput[AI Controller]

    PlatformStats --> DataManager[PlatformDataManager]
    DataManager --> JSON[base_platform.json]

    style Platform fill:#2a2a2a,stroke:#00ffff,stroke-width:3px
    style PlatformStats fill:#2a2a2a,stroke:#00ff00,stroke-width:2px
    style InputProvider fill:#2a2a2a,stroke:#ffff00,stroke-width:2px
```

**Benefits**:

- **Reusability** - Mix and match components (3 attack types × 3 stat tiers = 9 enemies)
- **Testability** - Test components in isolation (mock dependencies)
- **Scalability** - Adding new enemy type = swap one component (e.g., new attack behavior)

### Contract-Based AI System

**AIPlayer Interface** - Forces feature completeness across the codebase:

```gdscript
# Abstract base class - ALL AI implementations MUST override
class_name AIPlayer
extends RefCounted

func process_ai(delta: float, platform: Platform) -> void:
    assert(false, "Must override process_ai() in subclass")

# Adding new game feature (e.g., powerups)?
# → MUST extend AIPlayer interface with handle_powerup()
# → Forces AI to support new feature (no silent bugs)
```

**Vision System** (Fair Play Rules):

- **Signal-based tracking** - AI subscribes to `WaveManager.enemy_spawned` signal
- **No internal state access** - Only queries public API (`Enemy.position`)
- **Perfect information** - AI knows all enemy positions instantly (performance > realism for testing)
- **No cheating** - Cannot access GameRun internal state or modify game logic

**SimpleAI Strategy** (Damage-Optimizing Positioning):

1. Find closest enemy (Euclidean distance from platform)
2. Search 200px range around closest enemy for optimal position
3. Score positions:
   - **Priority 1**: Maximize damage to closest enemy (10x weight)
   - **Priority 2**: Maximize total DPS to all targets (secondary optimization)
4. Move toward best position (10px alignment threshold)
5. Switch targets after estimated kill time (based on weapon DPS calculations)

**Why AI exists**:

- **Automated testing** - Run levels overnight to validate balance (enemy HP/spawn rates)
- **Baseline validation** - SimpleAI intentionally "dumb" → if it wins easily, level too easy
- **Regression testing** - Catch game-breaking bugs (e.g., weapons stop firing)
- **Future difficulty modes** - Easy/Medium/Hard AI opponents for challenges

### DRY Utilities

**Shared systems** eliminate code duplication:

| Utility               | Purpose                                               | Users                    |
| --------------------- | ----------------------------------------------------- | ------------------------ |
| **TimedAttack**       | Base class for timed attacks (auto-fire timer)        | Gun, EnemyAttackRanged   |
| **ProceduralVisual**  | Shape generation (Square/Hexagon/Triangle + glow)     | Enemy, Platform, Bullets |
| **ProjectileSpawner** | Bullet instantiation logic (spawn + physics setup)    | Gun, EnemyAttackRanged   |
| **JSONHandler**       | JSON I/O wrapper (type normalization, error handling) | All DataManagers         |

**Before DRY refactor**:

```gdscript
# Gun.gd (duplicated timer logic)
var attack_timer = 0.0
func _process(delta):
    attack_timer += delta
    if attack_timer >= attack_rate:
        fire_bullet()
        attack_timer = 0.0

# EnemyAttackRanged.gd (duplicated timer logic)
var attack_timer = 0.0
func _process(delta):
    attack_timer += delta
    if attack_timer >= attack_rate:
        fire_bullet()
        attack_timer = 0.0
```

**After DRY refactor**:

```gdscript
# TimedAttack.gd (shared base class)
class_name TimedAttack
extends Node2D

@export var attack_rate: float = 1.0
var attack_timer: Timer

func _ready():
    attack_timer = Timer.new()
    attack_timer.timeout.connect(_on_attack)
    add_child(attack_timer)
    attack_timer.start(attack_rate)

# Gun.gd (inherits shared logic)
extends TimedAttack
func _on_attack():
    fire_bullet()

# EnemyAttackRanged.gd (inherits shared logic)
extends TimedAttack
func _on_attack():
    fire_bullet()
```

**Result**: 30+ lines duplicated code → 1 shared utility class.

### Dependency Injection Pattern

**Explicit UI dependencies** (no global state leakage):

```gdscript
# GameRunScreen.gd (Main game scene)

# ✅ CORRECT - Local instance with explicit injection
var game_run = GameRun.new()
Globals.current_run = game_run  # Only for internal systems (WaveManager, etc.)

var game_hud = preload("res://src/ui/GameRunUI/GameHUD.tscn").instantiate()
game_hud.game_run = game_run  # Inject BEFORE add_child()
add_child(game_hud)

# ❌ WRONG - UI pulling from global singleton
# var game_hud = preload("...").instantiate()
# add_child(game_hud)
# # GameHUD._ready() does: game_run = Globals.current_run
# # Problem: Implicit dependency, hard to test, unclear lifecycle
```

**Benefits**:

- **Testability** - Can inject mock GameRun for UI testing
- **Clarity** - Explicit dependency graph (no hidden global access)
- **Lifecycle control** - UI dies when game_run goes out of scope
- **No race conditions** - No reliance on autoload init order

---

## Tech Stack

### Engine & Tools

- **Godot 4.5** - Mobile renderer, 2D-first workflow, GLES3/Vulkan support
- **GDScript** - LSP-enabled (autocomplete, IntelliSense via Godot Language Server)
- **Custom Shaders** - GLSL shaders for neon aesthetic:
  - `neon_glow.gdshader` - Entity glow (platform, enemies, bullets)
  - `hp_bar.gdshader` - Dynamic color transition (green → yellow → red)
  - `scanline.gdshader` - Animated vertical scanlines (dome shield)
  - `neon_grid.gdshader` - Pulsating background grid
- **JSON Data** - Single source of truth for game balance (no hardcoded stats)

### Architecture Patterns

- **Autoload Singletons** - Global systems (Globals, SaveManager, WaveManager, \*DataManager)
- **Signal-Driven Flow** - Event-based updates (zero polling loops)
- **Component Composition** - Stats/Visual/Movement/Attack separation (mix and match)
- **Input Abstraction** - InputProvider interface (UserInput/AIInput swappable)
- **Dependency Injection** - Explicit UI dependencies (no global state leakage)

### Development Workflow

- **VSCode + Godot Tools** - External editor integration (Godot LSP)
- **CLI Validation** - `godot --quit` for script parsing checks (pre-commit hook)
- **Editor Plugins** - Custom toolbar (theme regeneration, export scripts)
- **Hot Reload** - Theme watcher plugin (auto-update on Colors.gd change)
- **Git Workflow** - Feature branches, semantic commits, PR reviews (team incoming)

---

## Current Features

### Gameplay Systems

- ✅ **10 Levels** - Progressive difficulty, JSON-driven wave composition
- ✅ **9 Enemy Variants** - 3 types (Melee/Ranged/Demolition) × 3 subtypes (Regular/Elite/Boss)
- ✅ **Multi-Weapon System** - Platform API supports N weapon slots (Gun implemented, expandable)
- ✅ **Platform Stats** - JSON-driven speed/acceleration/friction/slots
- ✅ **Dome HP System** - Shield visual + damage handling + signal-driven UI updates
- ✅ **Wave Management** - Auto-spawn, timing control (`on_defeat` | `<seconds>` | `null`)
- ✅ **Combat** - Collision-based damage, bullet systems (player/enemy), death effects

### AI & Input

- ✅ **AI Player** - SimpleAI baseline (damage-optimizing positioning, multi-weapon support)
- ✅ **Input Abstraction** - UserInput (keyboard + touch) / AIInput (delegates to AI controller)
- ✅ **AI Toggle** - MainScreenV2 checkbox (preference auto-saved via GameRunPreferences)
- ✅ **Fair Play Vision** - Signal-based enemy tracking (no cheating, public API only)

### UI & Persistence

- ✅ **Signal-Driven UI** - GameHUD, EndRunDialog, PauseDialog, SettingsDialog (zero polling)
- ✅ **Level Chooser** - EnemyPreviewBars (threat visualization: melee/ranged/demolition distribution)
- ✅ **Save/Load System** - Progress persistence (unlocked levels, stats, preferences)
- ✅ **Settings** - Audio, display, control preferences (SettingsManager autoload)
- ✅ **Dependency Injection** - UI receives explicit `game_run` reference (no global state leaks)

### Visuals & Effects

- ✅ **Procedural Rendering** - 100% shader-based (no external sprites)
- ✅ **Neon Theme** - Modular system (semantic colors + component styles)
- ✅ **Death Effects** - Fade animation + fragment particles (3-6 pieces, random velocity/rotation)
- ✅ **Animated Grid** - NeonGrid background (pulsating, tweakable H/V colors, @tool script)
- ✅ **HP Color Transition** - Shader-driven (green → yellow → red based on HP %)
- ✅ **Scanline Effect** - BaseDome shield visual (vertical scrolling, arch clipping)

---

## Roadmap

**Planned Features** (no specific order):

### Upgrade Systems

- Skill trees (Platform/Dome/Weapons) - branching unlock paths
- Permanent progression (resource-gated upgrades)
- Visual upgrade feedback (progressive visual changes per tier)
- Weapon synergy system (unique bonuses for specific combos)

### Base & Turrets

- Turret system (Base slots for auto-defense, 3-5 turret types)
- Base system (Dome modifiers, unlock-able perks)
- Multiple base types (fast regen, tank, DPS boost)
- Turret upgrade paths (damage, range, fire rate)

### Content Expansion

- New weapons (Shotgun, Sniper, Laser, Rocket Launcher)
- New enemy types (flying, shielded, spawner)
- 20+ total levels (double current content)
- Boss fights (multi-phase encounters)

### Grind & Progression

- Daily/Weekly/Monthly activities (bonus rewards)
- Challenge modes (survival, time attack, restricted loadouts)
- Leaderboards (local/online score tracking)
- Achievement system (unlock cosmetics)

### Polish & Release

- VFX pass (explosions, trails, screen shake, flash effects)
- SFX pass (weapons, impacts, UI feedback, ambient audio)
- Music system (dynamic layering based on wave intensity)
- Android optimization (performance profiling, battery usage)
- Monetization (optional ad removal, cosmetic packs)

---

## Development Principles

### Code Philosophy

- **DRY** (Don't Repeat Yourself) - Shared utilities, component reuse, zero duplication
- **KISS** (Keep It Simple, Stupid) - Simple solutions first, no premature optimization
- **YAGNI** (You Aren't Gonna Need It) - Build only current needs, avoid speculation
- **Fail Fast** - Assertions everywhere, explicit error handling, loud crashes over silent bugs
- **No Magic Numbers** - Extract constants from sprites or @export variables

### Workflow

- **Research-First** - Think → Plan → Code (avoid premature implementation)
- **Signal-Driven** - Event-based updates (no polling loops in UI layer)
- **Data-Driven** - JSON definitions (balance tweaking without code changes)
- **Contract-Based** - Interfaces force completeness (AIPlayer, InputProvider)
- **Test with AI** - SimpleAI baseline validates balance (automated overnight runs)

---

## Project Structure

```
neon-defender/
├── src/
│   ├── core/          # Autoload singletons (Globals, GameRunPreferences, SettingsManager)
│   ├── game/          # Gameplay systems
│   │   ├── base/      # BaseDome, DomeStats, GameRun, DomeDataManager
│   │   ├── platform/  # Platform, PlatformStats, PlatformDataManager, PlatformVisual
│   │   ├── weapon/    # Weapon base class, Gun, WeaponDataManager
│   │   ├── enemy/     # Enemy + 4 components (Stats/Visual/Movement/Attack variants)
│   │   ├── ai/        # AIPlayer interface, SimpleAI implementation
│   │   ├── input/     # InputProvider, UserInput, AIInput
│   │   ├── projectiles/ # PlayerBullet, EnemyBullet
│   │   ├── waves/     # WaveManager (spawn logic, timing)
│   │   └── core/      # GameRunScreen, TimedAttack, ProceduralVisual, ProjectileSpawner
│   ├── screens/       # Full-screen UI (Loading, MainScreenV2, BaseScreen, sub-screens)
│   ├── ui/            # UI components
│   │   ├── base/      # NeonButton, ProgressBar (reusable low-level)
│   │   ├── Dialogs/   # EndRunDialog, PauseDialog, SettingsDialog
│   │   ├── GameRunUI/ # GameHUD (in-game overlay)
│   │   ├── LevelChooser/ # LevelChooserContent, EnemyPreviewBars, ThreatBar
│   │   └── settings/  # SettingControl, SettingsContent, SettingsGroup
│   ├── effects/       # FragmentSpawner, ExplosionFragment, NeonGrid, Scanlines
│   ├── themes/        # Theme system (Colors, Layout, NeonThemeGenerator, component styles)
│   └── data/          # SaveManager, JSONHandler
├── assets/
│   ├── levels/        # JSON level definitions (10 levels)
│   ├── enemies/       # JSON enemy definitions (9 variants)
│   ├── weapons/       # JSON weapon stats
│   ├── platform/      # JSON platform configs
│   ├── dome/          # JSON dome configs
│   ├── shaders/       # Custom GLSL shaders (neon_glow, hp_bar, scanline, neon_grid)
│   └── textures/      # Procedural textures (vertical_fade_mask)
├── addons/            # Editor plugins (theme_gen, toolbar, neon_theme_watcher)
├── docs/              # Technical documentation (DESIGN, TECHNICAL_OVERVIEW, PROJECT_STRUCTURE)
└── tools/             # Development utilities (export_levels_to_sheets.py)
```

---

## Getting Started

### Prerequisites

- **Godot 4.5+** - Download from [godotengine.org](https://godotengine.org)
- **Git** - For cloning repository

### Run the Game

```bash
# Clone repository (private - requires access)
git clone https://github.com/yourusername/neon-defender.git
cd neon-defender

# Run with Godot CLI
godot --path . src/screens/LoadingScreen.tscn

# Or open in Godot Editor
godot --path . --editor
# Press F5 to run
```

### Development

- **Main scene**: `src/screens/LoadingScreen.tscn` (entry point)
- **Hot reload**: Press F5 in editor to run (changes apply immediately)
- **CLI validation**: `godot --path . --quit` (validates scripts, autoloads, scene loading)

---

## Development Status

- **Started**: October 2025
- **Current Version**: v0.3.6 (MVP foundation complete, scaling systems operational)
- **Team**: Expanding soon (currently private development)

---

**Built with 💜 and neon glow** ✨
