---
title: 'Implement procedural tornado city district'
type: feature
ticket: ''
created: '2026-12-13'
status: built
baseline_revision: '5e48143e3beac50c5570778e7dc1f8689d3d8a54'
route: full
route_source: auto
risk: high
review: quick
review_source: pinned
lenses_ran:
  - quick
review_loop_iteration: 0
context:
  - '_bmad-output/planning-artifacts/gdds/gdd-kataklysm-2026-12-13/city-district-spec.md'
  - '_bmad-output/planning-artifacts/gdds/gdd-kataklysm-2026-12-13/gdd.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** REQ-01–REQ-08

**Problem:** The current game is a fixed, mostly one-storey graybox with 60/90/120-second storm presets. It does not deliver the agreed enterable, replayable town district or five-minute storm experience.

**Approach:** Replace the fixed district with a constrained procedural town, add enterable multi-storey building archetypes and world-readable navigation, and align storm pacing, shelter, and destruction with the city specification. Preserve existing player controls and objective content; this change defines the city and survival space, not its objective sequence.

## Boundaries & Constraints

**Always:** REQ-01 Every difficulty run is five minutes with 60s calm, 90s forming, 90s dangerous, 60s extreme; difficulty changes intensity, not duration. REQ-02 Every run generates a new winding compact-European town street network and building arrangement. REQ-03 Use tight streets, short alleys, playable risky courtyards, route loops, alternate exits, 60–90s calm-condition crossing, and a safe spawn with at least two clear routes. REQ-04 Select one signature landmark from the specified four-type pool; navigation uses landmarks/signs/street identity, not a minimap. REQ-05 A majority of occupied buildings are enterable, typically 3–4 storeys, with recognizable archetypes and usable stairs. REQ-06 Wind shifts frequently with clear cues; geometry, cover, height, and damage create changing exposure and degrading shelter; tornado pursuit remains weak and does not track exact hidden-player coordinates. REQ-07 Object movement, structural failure, and route blockage arise from physical forces and obstruction, at small and large scales; no scheduled closures or timer-driven debris removal. REQ-08 Major blockages can reroute but must not soft-lock the player; flying debris can cause serious injury.

**Never:** Define or rewrite the objective sequence/narrative; add a minimap, authored timed collapse beats, another disaster, multiplayer, or persistent progression; replace existing FPS cursor behavior; fake route closures or debris clearing with timers.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-02 | Generate a run | Start or restart | A valid new layout, spawn, building set, and landmark are ready before play | Report generation failure; do not start a broken run |
| REQ-03 | Unsafe or disconnected layout candidate | Candidate lacks spawn exits or alternate paths | Candidate is rejected/regenerated before the run begins | Bound retries and surface a clear error if no valid district can be produced |
| REQ-05 | Enter a generated building | Player uses a visible entrance and stairs | Floors are walkable and connected; exits remain legible | Invalid archetype/connection fails validation rather than silently sealing player |
| REQ-07 | Structural debris intersects a route | Storm damages a structure and debris moves | Collision geometry determines blockage; physics may later move debris | No scripted road state or timer-based removal |
| REQ-08 | Route becomes obstructed | One path closes during a run | At least one alternate route remains available | Fail generation/test if no alternate escape route exists |

</frozen-after-approval>

## Code Map

- `game/scenes/main.gd` -- `setup_world()` currently creates fixed ground, roads, square, and 16 buildings; `start_event()` resets run state; `_physics_process()` applies binary shelter. Replace fixed map construction and integrate generation/reset while preserving menu, cursor, and objective wiring.
- `game/scripts/destructible_building.gd` -- `configure()`, `reset_building()`, `build_staged_house()`, `evaluate_collapse()`, `collapse()`, `spawn_chunk()`, and `provides_shelter()` implement the current one-storey staged shell and hard-coded collapse. Reuse local shelter/building ownership where valid; remove difficulty/phase-scripted failure behavior.
- `game/scripts/tornado_controller.gd` -- `configure()`, `_process()`, `get_wind_at()`, and `apply_wind_to_prop()` own duration, phase, tornado path, and wind. Preserve the reusable field model; replace old durations and add signaled wind changes and weak pursuit.
- `game/scripts/wind_prop.gd` -- `reset_prop()`, physics bounds, and impact handling own loose debris. Preserve reset/damage contracts; remove behavior that contradicts physical persistence.
- `game/scripts/player_controller.gd` -- reuse FPS motion, health, wind/shelter setters, and reset. Avoid changes to cursor/input contracts.
- `game/tests/smoke_test.gd` -- extend existing smoke coverage for generation, phase timing, connectivity, building circulation, reset, and physical route changes.
- `game/scenes/main.tscn` -- minimal entry scene; keep startup and scene ownership compatible.

## Tasks & Acceptance

**Execution:**
- [x] `game/scripts/town_district_generator.gd`, `game/scenes/main.gd` -- generate and validate a fresh navigable district, safe spawn, street identity, courtyards, and one landmark per run; reject invalid candidates before activation.
- [x] `game/scripts/town_building.gd` (or existing building script), `game/scenes/main.gd` -- add reusable 3–4-storey enterable archetypes, walkable floors, stairs, clear entrances/exits, and variable interior arrangements while keeping most occupied buildings enterable.
- [x] `game/scripts/tornado_controller.gd`, `game/scenes/main.gd`, `game/scripts/player_controller.gd` -- implement five-minute phases, intensity presets, frequent telegraphed shifts, street exposure/shelter variation, and weak pursuit without wall tracking.
- [x] `game/scripts/destructible_building.gd`, `game/scripts/wind_prop.gd` -- replace designated timed collapse with physics-driven damage/failure and persistent physical debris whose collision determines route obstruction; retain serious debris impact and run reset behavior.
- [x] `game/tests/smoke_test.gd` -- cover REQ-01–REQ-08 including invalid layout rejection, restart generation/reset, no soft-lock, entrance/floor connectivity, and no timer-driven debris changes.

**Acceptance Criteria:**
- REQ-01: WHEN any difficulty starts, the run shall last 300 seconds with phase boundaries at 60, 150, and 240 seconds; difficulty shall vary intensity only.
- REQ-02: WHEN separate runs are generated, the system shall produce new street and building arrangements while retaining the specified town grammar and landmark pool.
- REQ-03: WHEN a district is activated, it shall meet the spawn, route, crossing-time, alley, courtyard, and loop constraints.
- REQ-04: WHEN the player navigates the district, landmarks, signs, and street identity shall provide orientation without a minimap.
- REQ-05: WHEN the player enters an occupied building, the majority of such buildings shall expose connected 3–4-storey interiors with usable stairs.
- REQ-06: WHEN wind shifts, the environment shall telegraph the change and local geometry/height/shelter shall affect exposure; hidden players shall not be tracked exactly through walls.
- REQ-07: WHEN storm forces damage structures or move debris, failures and route obstruction shall follow physical outcomes rather than scripted closure timers.
- REQ-08: WHEN destruction blocks a route, the player shall retain an alternate viable path; debris hazards shall be able to cause serious injury.

## Implementation Notes

Implemented a graybox procedural district, multi-storey building shells and stairs, five-minute tornado pacing, directional wind warnings, structural damage, and physics-driven debris. Generation now checks bent road paths, courtyard clearance, building placement, alternate paths, and distinct exits from the selected spawn. The art and interiors remain prototype geometry; peak-Hard performance and hands-on stair traversal still need playtesting.

## Plan Change Log

- Review fixes: corrected crossing distance to use generated road paths, moved the courtyard off primary routes, checked distinct exits from the actual spawn, relocated objective markers after regeneration, displayed the active opening phase, and removed nested stair collision bodies on collapse. Added deterministic seed-range, restart, and collapse assertions; import and headless smoke checks pass.
## Review Triage Log

- **medium — patch, fixed:** `town_district_generator.gd` used crossing data that could reject layouts and the courtyard could intersect roads. Crossing time now uses generated edge paths; courtyard placement avoids roads; bounded generation passes 100 deterministic seeds and prior failure seeds.
- **medium — patch, fixed:** `main.gd` regenerated building key positions without moving objective markers. Existing markers now follow the new positions, covered by restart assertions.
- **false:** The raycast collider mismatch claim is disproved by the passing `test_urban_wind_cover_and_hidden_pursuit` assertion that the configured upwind building reduces the cover factor; the query returns the physics body used in the `buildings` array.
- **medium — patch, fixed:** `main.gd` displayed FORMING despite `tornado.configure()` setting CALM. It now renders the configured phase, covered by the smoke suite.
- **medium — patch, fixed:** `TownBuilding` placed stairs in nested `StaticBody3D` nodes that survived `DestructibleBuilding.collapse()`, leaving intact stair collision after structural failure. Collapse now frees direct static-body children; the smoke suite verifies the ramp is gone after a physics frame.

## Design Notes

Keep the physical simulation authoritative for object motion and route obstruction. Procedural layout validation may reject/reset a generated layout before play; it must not script storm outcomes during a run. Reuse current interaction/objective targets without adding or specifying objectives. Exact physical tuning and performance limits should be validated against the existing 60 FPS target.

## Verification

**Commands:**
- `godot --headless --path game --editor --quit` -- expected: project imports and parses without errors.
- `godot --headless --path game --script res://tests/smoke_test.gd` -- expected: all legacy controls/objective/physics checks and new city acceptance checks pass.
