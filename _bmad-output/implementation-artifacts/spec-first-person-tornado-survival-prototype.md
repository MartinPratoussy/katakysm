---
title: 'First-Person Tornado Survival Prototype'
type: 'feature'
created: '2026-12-13'
status: 'done'
baseline_commit: NO_VCS
context:
  - '{project-root}/_bmad-output/forge-natural-disaster-first-person-simulation/forge-natural-disaster-first-person-simulation.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The clarified game idea has no playable implementation yet. Its first scenario needs to demonstrate whether surviving a tornado in a responsive village block is engaging.

**Approach:** Create a standalone Godot 4 first-person prototype in `game/`. The player survives one tornado event through movement, shelter, and health management while wind moves debris and can destroy a small number of staged buildings.

## Boundaries & Constraints

**Always:** Keep this a self-contained, playable village-block scenario. Prioritize readable, repeatable arcade physics over computational fluid dynamics. The tornado forms, peaks, weakens, and dissipates. The player can be lifted, fall, and take damage from falls and fast-moving debris. Winning means remaining alive until the event ends. Buildings provide shelter; loose props and detached building chunks can become projectiles.

**Ask First:** Obtain approval before adding another disaster, expanding beyond the single block, adding external assets or dependencies, or changing the approved difficulty, health, damage, or collapse rules.

**Never:** Add multiplayer, persistent progression, procedural city generation, realistic fluid simulation, or an unrestricted general-purpose destruction system. Buildings use a small set of staged chunks, not arbitrary geometry fracture.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Start event | Player selects Easy, Normal, or Hard | Easy lasts 60s, Normal 90s, Hard 120s; each uses 1/6 forming, 2/3 peak, 1/6 dissipation. Wind strength rises by difficulty. | Unknown preset safely uses Normal and reports a warning. |
| Fall damage | Player lands after a fall of 3m or less | No fall damage. | N/A |
| Fall damage | Player lands after a fall over 3m | Remove 10 HP per additional meter (e.g. 4m removes 10 HP); clamp health to 0–100. | N/A |
| Debris impact | Loose prop or detached chunk hits player at 8m/s or less | No debris damage. | N/A |
| Debris impact | Loose prop or detached chunk hits player above 8m/s | Remove 15 HP; clamp health to 0–100. | N/A |
| Defeat | Health reaches 0 | Stop survival play and show a clear defeat state. | Do not allow health below 0 or continue applying gameplay damage. |
| Extreme wind | Hard event reaches peak intensity | Staged chunks can detach and at least one designated test building can fully collapse. | Detached chunks remain bounded physics objects; no runaway spawning. |

</frozen-after-approval>

## Code Map

- `game/project.godot` -- standalone Godot 4 project settings and main-scene entry.
- `game/scenes/main.tscn` -- village block, player, tornado, HUD, and difficulty/start flow.
- `game/scripts/player_controller.gd` -- first-person movement, camera, lifting, landing, and health.
- `game/scripts/tornado_controller.gd` -- difficulty presets, event phases, wind field, and event completion.
- `game/scripts/destructible_building.gd` -- staged building integrity, chunk detachment, and collapse.
- `game/scripts/wind_prop.gd` -- wind-driven loose props and safe impact reporting.
- `game/tests/smoke_test.gd` -- headless checks for phase timing, damage boundaries, defeat, and collapse.

## Tasks & Acceptance

**Execution:**
- [x] `game/project.godot` -- create a standalone Godot 4 project -- keep the new prototype isolated from BMad configuration and artifacts.
- [x] `game/scripts/player_controller.gd` -- implement first-person movement, wind lift, fall measurement, and 100 HP -- make survival and damage legible to the player.
- [x] `game/scripts/tornado_controller.gd` -- implement Easy/Normal/Hard event durations, phase progression, and increasing wind strength -- ensure every run reaches dissipation and a win state if the player survives.
- [x] `game/scripts/destructible_building.gd` and `game/scripts/wind_prop.gd` -- implement shelter behavior, wind-driven props, and staged chunk collapse -- make extreme wind visibly affect the block without unrestricted destruction.
- [x] `game/scenes/main.tscn` -- assemble the village block, player, tornado, difficulty selection, and readable HUD -- provide a playable start-to-outcome loop without external assets.
- [x] `game/tests/smoke_test.gd` -- test damage thresholds, phase transitions, defeat clamping, and staged collapse -- guard the I/O boundaries above.

**Acceptance Criteria:**
- Given a fresh launch, when the player starts on any difficulty, then they can move in first person around one village block and see the selected event phases and health.
- Given the player survives the selected event, when the tornado dissipates, then play reports a win; given health reaches 0 first, then play reports defeat.
- Given a fall or debris impact at each stated boundary, when damage is resolved, then health changes exactly as specified in the I/O matrix and never leaves 0–100.
- Given the tornado reaches peak intensity, when wind affects the village, then loose props move, shelter reduces exposure, and Hard mode can fully collapse at least one designated building into staged chunks.
- Given a headless test run, when all gameplay boundary cases are exercised, then the smoke test exits successfully and reports failures with a non-zero exit code.

## Design Notes

Use built-in meshes and materials for a readable graybox; no art pipeline is required. Implement wind as a bounded, distance-based force around a moving tornado path, with phase and difficulty controlling the force cap. Use named presets: Easy 0.75x, Normal 1.0x, Hard 1.35x wind strength. The same phase proportions apply to all durations. Keep the two demonstration buildings composed of pre-authored chunks; no runtime mesh fracture.

## Verification

**Commands:**
- `godot --headless --path game --editor --quit` -- expected: project imports and parses without errors.
- `godot --headless --path game --script res://tests/smoke_test.gd` -- expected: all smoke checks pass with exit code 0.

**Manual checks:**
- Run `game/` in Godot and verify first-person movement, shelter, visible wind/debris, event phase feedback, health, win/defeat states, and staged collapse on Hard.

## Suggested Review Order

**Playable loop**

- This entry point assembles the world and connects gameplay systems.
  [`main.gd:1`](../../game/scenes/main.gd#L1)

- This flow resets the scene and starts the chosen difficulty.
  [`main.gd:196`](../../game/scenes/main.gd#L196)

- This loop applies wind and shelter, then updates the HUD.
  [`main.gd:210`](../../game/scenes/main.gd#L210)

**Tornado simulation**

- These presets define event durations and wind scaling.
  [`tornado_controller.gd:9`](../../game/scripts/tornado_controller.gd#L9)

- This loop advances phases and evaluates wind effects.
  [`tornado_controller.gd:47`](../../game/scripts/tornado_controller.gd#L47)

- This function bounds the moving tornado's local wind field.
  [`tornado_controller.gd:101`](../../game/scripts/tornado_controller.gd#L101)

**Player and structural damage**

- This controller implements first-person movement and wind response.
  [`player_controller.gd:1`](../../game/scripts/player_controller.gd#L1)

- These methods reset health and apply damage thresholds.
  [`player_controller.gd:92`](../../game/scripts/player_controller.gd#L92)

- This gate reserves structural collapse for extreme Hard-mode wind.
  [`destructible_building.gd:83`](../../game/scripts/destructible_building.gd#L83)

- This method detaches bounded staged chunks.
  [`destructible_building.gd:91`](../../game/scripts/destructible_building.gd#L91)

- This check defines shelter coverage.
  [`destructible_building.gd:141`](../../game/scripts/destructible_building.gd#L141)

- This handler reports impacts and bounds loose debris.
  [`wind_prop.gd:33`](../../game/scripts/wind_prop.gd#L33)

**Supporting config and tests**

- This suite exercises damage, difficulty, phase, reset, and collapse.
  [`smoke_test.gd:1`](../../game/tests/smoke_test.gd#L1)

- This config points Godot at the main scene.
  [`project.godot:4`](../../game/project.godot#L4)

- This minimal scene binds the entry script.
  [`main.tscn:1`](../../game/scenes/main.tscn#L1)
