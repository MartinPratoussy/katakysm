---
title: 'Village District and FPS Cursor'
type: 'feature'
created: '2026-12-13'
status: 'done'
baseline_commit: bdc28cf
context:
  - '{project-root}/_bmad-output/planning-artifacts/gdds/gdd-kataklysm-2026-12-13/gdd.md'
  - '{project-root}/_bmad-output/planning-artifacts/gdds/gdd-kataklysm-2026-12-13/game-architecture.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The prototype is visually limited to a small single block and mouse capture only begins after choosing a difficulty button.

**Approach:** Build an authored medium-size village district around a dangerous village square, with school/clinic, radio/radar, bunker, and evacuation landmarks. Improve FPS mouse capture so selecting difficulty or clicking back into the game returns control to captured mode.

## Boundaries & Constraints

**Always:** Keep one bounded handcrafted district, preserve existing player, tornado, damage, shelter, and objective behavior, and use built-in meshes without external assets.

**Ask First:** Adding another disaster, changing event durations or damage rules, or adding a second district.

**Never:** Add procedural terrain, multiplayer, external assets, persistent progression, or unrestricted destruction.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|----------|----------------|
| Start a run | Player chooses difficulty | District loads, player captures mouse, first objective becomes visible | If window is not focused, capture is retried on focus |
| Click in run window | FPS run is active and cursor is visible | Mouse returns to captured FPS mode | Do not recapture defeated/outcome menu |
| Escape | Captured FPS run | Cursor becomes visible | Re-clicking the window restores capture |
| Window refocus | Captured run was unfocused | Mouse capture returns | If run ended, keep menu cursor visible |
| Four landmarks | District is loaded | School/clinic, radio, bunker, evacuation markers are reachable | Invalid objective target remains blocked |
| Village square | Player enters open square | Square remains highly exposed; routes lead to buildings/shelter | No objective requires standing in it at peak wind |

</frozen-after-approval>

## Code Map

- `game/scenes/main.gd` -- expanded district, objective markers, mouse capture/refocus behavior, and HUD.
- `game/scripts/player_controller.gd` -- Escape mouse release and captured-motion behavior.
- `game/scripts/tornado_controller.gd` -- bounded district-scaled tornado field if required for the larger map.
- `game/tests/smoke_test.gd` -- district size/landmark and mouse-capture regression checks.

## Tasks & Acceptance

**Execution:**
- [x] `game/scenes/main.gd` -- replace the 50-unit block with a clustered 220-300 unit district and central exposed square.
- [x] `game/scenes/main.gd` -- configure four mandatory objective markers: school/clinic, radio/radar, bunker, evacuation.
- [x] `game/scenes/main.gd` -- capture mouse on run start, window focus, and left-click re-entry; keep cursor visible at menus/outcome.
- [x] `game/scripts/player_controller.gd` -- preserve clear FPS camera behavior while Escape releases the cursor.
- [x] `game/tests/smoke_test.gd` -- verify district landmarks, objective targets, and mouse capture state transitions.

**Acceptance Criteria:**
- Given a run starts, when the difficulty button is selected, then the cursor is captured and camera look is FPS-style.
- Given Escape releases the cursor, when the player left-clicks the active game window, then captured FPS mode is restored.
- Given the game loses and regains focus, when a run is active, then captured mouse mode is restored.
- Given the district loads, when the player inspects the scene, then square, school/clinic, radio, bunker, evacuation, and ring buildings are present.
- Given the objective chain starts, when all markers load, then each mandatory target is registered and reachable.

## Spec Change Log

- **Review findings:** Tornado coverage, menu Escape capture, out-of-order reach markers, and restart reset were missing or unsafe.
- **Amendment:** Expanded tornado orbit for district coverage, gated Escape to active play, disabled inactive objective markers, and reset tornado center/victory state.
- **Known-bad state avoided:** Tornado routes that miss outer landmarks, cursor recapture in menus, premature objective completion, and stale victory state after restart.
- **KEEP:** The tornado field radius remains bounded and existing difficulty/damage rules remain unchanged.

## Design Notes

Use concentric/clustered streets around the central square. Place residential and service buildings in the ring, with roads continuing from the square toward each objective. Scale the tornado field for the district only enough to cover the map's objective routes.

## Verification

**Commands:**
- `godot --headless --path game --editor --quit` -- expected: project imports and parses without errors.
- `godot --headless --path game --script res://tests/smoke_test.gd` -- expected: all district and cursor checks pass.

## Suggested Review Order

**District layout**

- Expand the ground, roads, central square, ring buildings, and district landmarks.
  [`main.gd:44`](../../game/scenes/main.gd#L44)

**Objective routing**

- Configure the four mandatory objectives and gate markers to the active target.
  [`main.gd:269`](../../game/scenes/main.gd#L269)

**FPS cursor**

- Restore capture on left-click and focus, while Escape remains active-run-only.
  [`main.gd:361`](../../game/scenes/main.gd#L361)

- Prevent Escape from recapturing after defeat or in menus.
  [`player_controller.gd:55`](../../game/scripts/player_controller.gd#L55)

**Storm coverage**

- Reset district-scaled tornado orbit and preserve bounded wind.
  [`tornado_controller.gd:24`](../../game/scripts/tornado_controller.gd#L24)

**Regression coverage**

- Verify district targets, cursor transitions, tornado reach, and out-of-order markers.
  [`smoke_test.gd:325`](../../game/tests/smoke_test.gd#L325)
