---
title: 'Game Architecture'
project: 'kataklysm'
date: '2026-12-13'
author: 'Marti'
version: '1.0'
stepsCompleted: [1, 2, 3, 4, 5, 6, 7, 8, 9]
status: 'complete'
engine: 'Godot 4'
platform: 'PC'

# Source Documents
gdd: './gdd.md'
epics: './epics.md'
brief: null
---

# Game Architecture

## Executive Summary

Kataklysm uses a small, scene-composed Godot 4 architecture for a single-player PC village-block scenario. The scenario controller owns run lifecycle and reset; the tornado owns weather state; objective sequences own only objective progression; and interactables, shelters, props, buildings, and the player own local state. Godot typed signals provide decoupled communication, while direct references remain limited to explicit parent/child configuration.

Key choices: GDScript, existing project structure, data-file objective sequences, scene-based loading, no V1 save system, and smoke-test coverage for deterministic reset and gameplay boundaries.

## Document Status

This architecture document was created through the GDS Architecture Workflow.

**Steps Completed:** 9 of 9

---

## Project Context

### Game Overview

**Kataklysm** is a first-person, single-player natural-disaster survival game for PC. V1 delivers one handcrafted village block and one tornado event, with an objective-driven evacuation, rescue, investigation, infrastructure, and shelter experience.

### Technical Scope

- **Platform:** PC
- **Engine:** Godot 4
- **Genre:** Survival, first-person, objective-driven simulation
- **Project Level:** Medium complexity for a solo Godot implementation
- **Networking:** None
- **Persistence:** None required for V1

### Core Systems

| System | Architectural Need | Complexity |
|---|---|---|
| Tornado and weather event | Preserve bounded difficulty, phase, field, and physics behavior | Medium |
| Player survival | Preserve health, fall, impact, movement, lift, and shelter rules | Medium |
| Objectives | Sequence and validate current/optional objectives independently of survival | Medium |
| Interactions | Support generic player-to-world actions and context prompts | Medium |
| Shelter/hazards | Reuse protection and hazard-zone behavior across scenarios | Medium |
| Scenario presentation | Synchronize timer, phase, wind, objective, HUD, and result state | Medium |
| Village content | Author one block with buildings, props, shelter, interactables, and objectives | Medium |
| Testing/reset | Reset all run state deterministically and cover headless behavior | Medium |

### Technical Requirements

- Sustain 60 FPS during peak-Hard play on the target PC.
- Keep tornado forces, prop spawning, debris, and damage bounded.
- Preserve Easy 60 seconds, Normal 90 seconds, and Hard 120 seconds.
- Preserve the 25% shelter exposure factor.
- Preserve health bounds and approved damage thresholds.
- No multiplayer, persistence, economy, crafting, inventory, or procedural world generation.

### Complexity Drivers

- Objective progression must not own survival outcome.
- World interactables need a small, reusable contract rather than scene-specific logic.
- Shelter and hazards must provide state through scene composition, not global singletons.
- The tornado, player, buildings, props, and objective sequence must reset independently and deterministically.

### State Ownership Decision

V1 uses **hybrid state ownership**:

- The main/scenario controller owns run lifecycle, event outcome, and cross-system reset.
- The tornado controller owns tornado timing and wind state.
- The objective sequence owns only objective activation, completion, and advancement.
- Individual interactable, shelter, building, prop, and player nodes own their local state.
- Systems communicate through typed signals and explicit scene references.
- Autoloads are avoided except for services that are demonstrably global.

### Technical Risks

- Scene-specific coupling could make objective content brittle.
- Overusing autoloads could hide state ownership and hurt smoke testing.
- Making objectives mandatory could override the survival goals.
- Keeping future-disaster reuse too speculative could overbuild V1.

## Engine and Starter

### Engine Selection

**Engine:** Godot 4
**Language:** GDScript
**Starter:** Existing `game/` project

The existing standalone project is retained rather than replaced. Godot provides the scene tree, native 3D physics, typed signals, resources, InputMap, built-in UI, and fixed/physics update callbacks.

| Category | Decision | Provided By |
|---|---|---|
| Rendering | Existing Godot 3D scene and built-in rendering | Engine |
| Physics | Godot CharacterBody3D and RigidBody3D | Engine |
| Audio | Godot AudioStreamPlayer nodes | Engine |
| Input | Godot InputMap and physical-key/engine input APIs | Engine |
| Scene management | Godot scene tree and instanced scenes | Engine |
| Build system | Godot project/export configuration | Engine |

### Remaining Decisions

- Objective data representation and sequence model
- System communication conventions
- Asset loading strategy
- Data persistence scope
- Project structure and naming
- Error, logging, configuration, debug, and test patterns

## Architectural Decisions

### Decision Summary

| Category | Decision | Version | Rationale |
|---|---|---|---|
| Engine | Godot 4 | 4.8.stable.official, verified locally | Existing project and native 3D physics |
| Language | GDScript | Project-local | Native Godot integration and low setup cost |
| State ownership | Hybrid: scenario controller plus local node state | V1 | Clear lifecycle boundaries without global state |
| Objective data | Godot Resource data files | V1 | Inspector-friendly and reusable across scenes |
| Communication | Typed Godot signals first | V1 | Decouples systems; direct calls only for known children |
| Asset loading | Preload scene resources; instance authored level content | V1 | One small block does not justify streaming |
| UI | Godot Control nodes | V1 | Native HUD and menu support |
| Persistence | None | V1 | GDD excludes progression and saves |
| Physics | Native CharacterBody3D and RigidBody3D | V1 | Existing prototype behavior is already built around it |
| Error handling | Godot warning/error APIs plus smoke tests | V1 | Small project needs clear failure visibility without custom infrastructure |

### State Management

Use explicit state, not a global game-state singleton:

- `ScenarioController` owns `MENU`, `ACTIVE`, `WON`, and `DEFEATED`.
- `TornadoController` owns `FORMING`, `PEAK`, `DISSIPATION`, and `COMPLETE`.
- `ObjectiveSequence` owns `INACTIVE`, `ACTIVE`, `COMPLETED`, and `FAILED_OR_BLOCKED`.
- Survival outcome is always independent of objective outcome.
- `reset_run()` restores scenario, tornado, player, objective sequence, props, and buildings.

### Objective Resource Model

Each objective definition should contain:

- Stable objective id.
- Objective type.
- Display title and short prompt.
- Target location or interactable reference by scene name/id.
- Optional/mandatory status.
- Completion condition.
- Completion signal.

The sequence Resource or sequence controller supplies the ordered list and exposes only:

- `start()`
- `advance()`
- `reset()`
- `current_objective_changed`
- `objective_completed`
- `objective_failed_or_blocked`

No objective resource applies damage, wind, or survival state directly.

### Communication and Reset

Use typed signals for cross-system changes:

- Tornado: `phase_changed`, `event_won`, `event_defeated`
- Scenario: `run_started`, `run_won`, `run_defeated`, `run_reset`
- Objective: `objective_started`, `objective_completed`, `objective_failed_or_blocked`
- Player: `health_changed`, `died`
- Interaction: `interaction_available`, `interaction_completed`

Direct calls are allowed only when a node explicitly configures or requests a known child. Scene-specific `get_node()` paths must use named or grouped nodes, not absolute `/root` paths.

Reset order:

1. Stop active event and damage.
2. Reset player position, health, and velocities.
3. Reset tornado timing and phase.
4. Reset objectives.
5. Reset building integrity and props.
6. Activate the selected start/run state.

## Project Structure

### Organization Pattern

**Pattern:** Hybrid by scene and system responsibility.

Keep the existing `game/scenes`, `game/scripts`, and `game/tests` structure. Add foundation files beside the systems they extend rather than creating a generic framework layer that has no current implementation need.

```text
game/
├── project.godot
├── scenes/
│   ├── main.tscn
│   └── main.gd
├── scripts/
│   ├── player_controller.gd
│   ├── tornado_controller.gd
│   ├── destructible_building.gd
│   ├── wind_prop.gd
│   ├── objective_sequence.gd
│   ├── objective_resource.gd
│   └── interactable.gd
├── resources/
│   └── objectives/
├── ui/
│   └── hud scenes and scripts
└── tests/
    └── smoke_test.gd
```

### System Location Mapping

| System | Location | Responsibility |
|---|---|---|
| Run lifecycle and scene wiring | `scenes/main.gd` | Reset, difficulty, HUD updates, win/defeat coordination |
| Player movement and damage | `scripts/player_controller.gd` | Movement, wind response, health, fall/debris damage |
| Tornado field and event | `scripts/tornado_controller.gd` | Timing, phase, wind, field bounds |
| Building collapse | `scripts/destructible_building.gd` | Shelter and staged structural state |
| Loose props | `scripts/wind_prop.gd` | Wind response and impact reporting |
| Objective sequence | `scripts/objective_sequence.gd` | Ordered objective state and completion advancement |
| Objective definitions | `scripts/objective_resource.gd`, `resources/objectives/` | Declarative objective data |
| Generic interaction | `scripts/interactable.gd` | Context availability and interaction completion |
| HUD/results | `ui/` | Objective, health, timer, phase, wind, and outcome presentation |
| Regression coverage | `tests/smoke_test.gd` | Physics, damage, reset, objectives, and survival boundaries |

### Naming Conventions

- GDScript files: `snake_case.gd`
- Godot scenes: `snake_case.tscn`
- Classes: `PascalCase`
- Functions and variables: `snake_case`
- Constants: `UPPER_SNAKE_CASE`
- Signals: past-tense or state-transition names such as `health_changed`
- Objective IDs: stable `snake_case` strings
- Groups: `snake_case` names

## Epic to Architecture Mapping

| Epic | Architecture Surface |
|---|---|
| Narrative Objective Framework | Scenario controller, objective Resource, objective sequence |
| Village Objective Content | Scene-authored objectives, resources, interactables |
| Tornado Arc Presentation | Tornado controller and HUD/audio integration |
| Player and Narrative HUD | `ui/`, scenario signals, player health signals |
| Difficulty and Narrative Balance | Tornado presets, objective gates, smoke tests |
| Regression and Playtest | Smoke tests and deterministic reset |
| Scenario Framework Foundation | Reusable objective/interaction/shelter seams only |

## Implementation Patterns

### Scenario Run Pattern

The scenario controller is the integration root. It:

- Starts a difficulty run.
- Clears stale outcome state.
- Calls reset on all run-owned systems.
- Mirrors run-owned signals into the HUD.
- Stops gameplay damage and physics wind on win or defeat.

### Objective Pattern

Objectives are declarative definitions completed by scene-owned actors:

1. Objective sequence activates the next objective.
2. A scene interactable or trigger validates the objective id.
3. The actor emits `objective_completed`.
4. The sequence advances once.
5. Duplicate completion is ignored.

No objective-specific node may directly win or defeat the run.

### Hazard and Shelter Pattern

Shelter zones and hazard zones expose read-only state:

- Shelter nodes provide an exposure multiplier.
- Hazard nodes provide bounded influence.
- The player/requesting system combines the values.
- Hazards do not mutate health or objective state directly.

### Physics Pattern

- Wind is sampled in `_physics_process`.
- Continuous forces are applied in `_physics_process`.
- Render/UI state may be updated in `_process`.
- Physics forces remain bounded and mass-scaled where appropriate.
- Prop and debris impact damage remains deduplicated by the existing wind-prop mechanism.

## Consistency Rules

### Code Organization

- One gameplay responsibility per script.
- Keep scene wiring in `main.gd` or a dedicated scenario controller.
- Keep objective story data declarative.
- Avoid autonomous nodes that directly control unrelated systems.

### Error Handling

- Use `push_warning()` for recoverable unknown presets or stale optional content.
- Use `push_error()` for invalid required objective targets or broken scene configuration.
- Required run state failure prevents that run from continuing.
- Recoverable optional content failure logs and degrades to survival-only state.
- Players receive only clear gameplay-facing messages, not internal warnings.

### Logging

- Use Godot console logs for development.
- Log run start, phase transition, objective completion, defeat, and win.
- Log unknown presets and invalid objective configuration.
- Do not log per-physics-step data in normal builds.
- Debug state and diagnostics remain behind a development-only flag.

### Configuration

- Immutable game constants remain in GDScript constants.
- Difficulty values remain explicit and testable.
- Objective text and objective targets use Resource data.
- User settings, if added later, use Godot project/user settings rather than global code.

### UI Communication

- HUD nodes subscribe to scenario, player, tornado, and objective signals.
- HUD nodes do not mutate gameplay state.
- Start, objective, and result panels own only presentation state.

## Data Architecture

V1 has no database, cloud save, or runtime persistence.

Objective Resource data is the only new authored data format. Scene references or stable objective ids link Resource entries to world actors. The scenario resets transient state entirely in memory.

## Performance Considerations

- Target 60 FPS.
- Preload the one village scene and its authored resources.
- Keep the tornado field bounded to the existing 13-unit radius.
- Limit physics props and detached chunks to authored and bounded lists.
- Update UI at render cadence, not for every physics force.
- Expose hard-mode reset and objective smoke tests for headless validation.

## Development Environment

### Prerequisites

- Godot 4.8 stable or a compatible Godot 4 release
- GDScript support
- Existing `game/project.godot`
- Godot headless CLI for smoke tests

### AI Tooling

No engine-specific MCP server is selected for V1. It can be added later without changing the architecture.

### Setup Commands

```bash
godot --headless --path game --editor --quit
godot --headless --path game --script res://tests/smoke_test.gd
```

## Architecture Decision Records

### ADR-1: Hybrid State Ownership

**Decision:** Use a scenario controller for lifecycle and local node ownership for gameplay state.

**Why:** It preserves the existing prototype structure while preventing global-state coupling.

**Consequences:** Scene wiring must be explicit; reset order must be implemented and tested.

### ADR-2: Objective Resources

**Decision:** Store objective definitions in Godot Resources and sequence them with a dedicated controller.

**Why:** It makes objective content inspectable and avoids hardcoding story state into physics systems.

**Consequences:** The first objective types must prove the Resource contract before it expands.

### ADR-3: Signals-First Communication

**Decision:** Use typed signals for cross-system communication and direct calls only for known children.

**Why:** It decouples UI and objective systems while remaining simple for the one-block scope.

**Consequences:** Signal reset and duplicate-emission behavior require explicit tests.

### ADR-4: No V1 Persistence

**Decision:** Do not implement saves or persistent progression.

**Why:** The GDD defines a single replayable village-block scenario.

**Consequences:** Reset must fully restore every run-owned system.

## Validation

- **Engine compatibility:** Pass — existing project already uses Godot 4 and GDScript.
- **GDD coverage:** Pass — all V1 mechanics map to existing or new scene systems.
- **Scope:** Pass — no multiplayer, persistence, crafting, economy, or procedural generation.
- **Epic coverage:** Pass — every epic maps to an architecture surface.
- **Resetability:** Pass — reset ownership and order are explicit.
- **Cross-system coupling:** Pass — signals and explicit scene references replace global dependencies.
- **Future disaster reuse:** Limited — reusable objective, interaction, and shelter seams are retained without implementing another disaster.

---

_Generated through the GDS Architecture Workflow._
