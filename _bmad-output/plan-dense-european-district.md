---
title: 'Redesign dense European district generation'
type: feature
ticket: ''
created: '2026-12-13'
status: in-progress
baseline_revision: '3bfb6e264d66310cc9096869fa5b36c800865dd9'
route: full
route_source: auto
risk: high
review: ''
review_source: ''
lenses_ran: []
review_loop_iteration: 0
context:
  - '_bmad-output/planning-artifacts/gdds/gdd-kataklysm-2026-12-13/city-district-spec.md'
  - '_bmad-output/planning-artifacts/gdds/gdd-kataklysm-2026-12-13/gdd.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The current generator scatters only 20 random occupied buildings plus four special buildings across a 260 m square. Independent uniform placement with 96 random retries, 3 m collision margins, and 8 m roads favors isolated lots; candidate validation rejects overlap instead of filling street-facing parcels. `TownBuilding` then limits almost every structure to the same 3–4-storey shell and flat roof, with archetype changing mainly its color.

**Approach:** Replace rejection-sampled building placement with irregular block and street-frontage parcel generation, using narrow local streets, rare wider avenues, close-set facades, and small intentional openings. Give the generated buildings genuinely different footprints, 2–10-storey height bands, European architectural archetypes, roofs, and facade details while preserving navigable interiors, objectives, route alternatives, and the five-minute storm.

## Boundaries & Constraints

**Always:** Keep the district compact and within its existing playable bounds; use the existing safe-spawn, landmark, objective, route-loop, and 60–90 second crossing contracts. Narrow streets dominate, with only one or two wider avenues. Generated buildings must form close, street-aligned fronts rather than random isolated placements. Provide low (2–3), medium (4–6), and tall (7–10) storey structures, and visibly distinguish traditional, modern, residential, commercial, office, and mixed-use forms. Preserve usable access and the existing destruction/shelter behavior for enterable buildings. Bound generation attempts and surface failure instead of starting an invalid run.

**Never:** Increase the district size to create apparent density; replace the town with a uniform grid or duplicate one building at different scales; remove existing objectives, FPS controls, storm pacing, or route safety; add scheduled destruction or a minimap.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|---------------|---------------------------|----------------|
| REQ-01 | Generate a district | Any supported seed | A valid dense block layout with at least 96 buildings, at least 65% of eligible block frontage occupied, continuous street-front groupings, narrow local streets, and only occasional wider avenues | Reject invalid candidates within the bounded retry limit and report failure |
| REQ-02 | Generate building stock | Different seeds and parcel roles | Low-, mid-, and tall-rise height bands and multiple visibly distinct European building archetypes, footprints, and roof/facade treatments appear | Invalid dimensions or heights fail candidate validation |
| REQ-03 | Navigate and restart | Player starts or starts another run | Existing spawn exits, loops, crossing-time target, landmarks, objective locations, and building entrances remain valid after generation | Invalid routes or occupied objective sites reject the layout |
| REQ-04 | Populate dense scene | High building count with enterable interiors | Generated geometry remains bounded and the smoke suite completes without unbounded retries or node growth between runs | Reset frees prior generated scene objects |

</frozen-after-approval>

## Code Map

- `game/scripts/town_district_generator.gd` -- `build_candidate()` places four fixed and 20 occupied buildings; `find_open_position()` uses random samples over ±112 m; `aabb_overlap()` adds a 3 m gap; `building_overlaps_roads()` excludes wide 8 m corridors. These are the root causes to replace with street/block parcels and compact local road widths. `validate_layout()`/`validate_building_specs()` must validate the new geometry while retaining loops, safe exits, courtyard, landmark, and crossing checks. `create_roads()`, `add_road_segment()`, and `create_buildings()` render the accepted layout.
- `game/scripts/town_building.gd` -- `configure_archetype()` currently chooses only three or four storeys; `build_staged_house()` creates a single rectangular shell and repeated stairs; `add_facade_details()` provides repeated windows and a simple shop awning. Extend its existing generation path for distinct heights, footprints, roof silhouettes, balconies, windows, and styles without breaking floor connectivity or collapse behavior.
- `game/tests/smoke_test.gd` -- `test_village_district_and_cursor()` assumes at least 24 lots and checks non-overlap, crossing, entrances, and restart behavior. Replace sparse-layout assumptions and add seed-based density, frontage, road-width, height-band, archetype, and reset assertions.
- `_bmad-output/planning-artifacts/gdds/gdd-kataklysm-2026-12-13/city-district-spec.md` and `gdd.md` -- update the building/layout guidance to reflect the new 2–10-storey, dense-frontage direction while retaining playable circulation and town grammar.
- `game/scenes/main.gd` -- consumes generator `buildings`, `spawn_position`, `key_positions`, and `district_layout`; preserve these contracts unless tests demonstrate a necessary, narrowly scoped adjustment.

## Tasks & Acceptance

**Execution:**
- [ ] `game/scripts/town_district_generator.gd` -- replace random point placement with irregular block-front parcels and narrow connected streets; maintain special objective buildings, courtyards, landmark clearance, safe exits, and valid crossing metrics.
- [ ] `game/scripts/town_building.gd` -- derive diverse building footprints, storey bands, archetypes, roofs, and facade features from parcel data; preserve enterable circulation and keep scene complexity bounded for the denser map.
- [ ] `game/tests/smoke_test.gd` -- verify the 96-building minimum, 65% eligible-frontage ratio and gap limit, narrow/local versus avenue widths, seeded archetype/height diversity, navigation/objective contracts, and clean regeneration across a representative seed range.
- [ ] `_bmad-output/planning-artifacts/gdds/gdd-kataklysm-2026-12-13/city-district-spec.md`, `gdd.md` -- update directly related city and building guidance to match the approved density and height ranges.

**Acceptance Criteria:**
- REQ-01: WHEN the generator activates a district, it shall contain at least 96 buildings within the existing bounds, with at least 65% of eligible block frontage occupied by buildings and no unmarked gaps wider than 2.5 m between adjacent facades.
- REQ-02: WHEN representative seeds are generated, each layout shall include 2–3, 4–6, and 7–10-storey buildings and at least four visibly distinct architectural archetypes.
- REQ-03: WHEN the player starts or restarts a run, the generated layout shall retain two clear spawn routes, alternate street routes, the 60–90 second crossing target, and correctly positioned objective targets.
- REQ-04: WHEN the smoke suite generates and replaces districts across the seed range, it shall pass density and geometry validation without leaks of prior generated children or unbounded retry behavior.

## Implementation Notes

## Plan Change Log

## Review Triage Log

## Design Notes

Retain the existing map scale: the prior crossing-time contract implies a substantial walking route, and expanding the bounds would worsen the sparse-neighborhood problem. Generate buildings from block sides rather than choosing independent world positions; reserve only explicit alleys, squares, courtyard access, and objective/landmark clearances as gaps. Measure frontage as the sum of facade widths divided by eligible block-side length, excluding those intentional openings. Keep the 2–10 storey mix seeded and guaranteed per valid district, not dependent on luck. Reuse shared geometry/material resources and avoid per-window/per-step node proliferation as building counts rise.

## Verification

**Commands:**
- `godot --headless --path game --editor --quit` -- expected: project imports and parses without errors.
- `godot --headless --path game --script res://tests/smoke_test.gd` -- expected: all legacy controls/objective/physics tests and new density, frontage, variety, route, and regeneration assertions pass.
