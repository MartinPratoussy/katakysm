---
title: "Kataklysm - City District Design Specification"
project: "Kataklysm"
created: "2026-12-13"
updated: "2026-12-13"
status: "Design direction agreed; implementation details remain for architecture"
---

# City District Design Specification

## Purpose and Scope

Define the V1 town district and how it supports a five-minute first-person tornado survival run. This document captures player-facing design intent, not engine architecture or a fixed objective sequence.

The district must feel like a dense, explorable place that changes under a physically simulated storm. It should support route choice, temporary shelter, readable danger, and replay through a newly generated layout each run. Objectives and their narrative content will be designed separately.

## Experience Goals

- Make the town feel compact, lived-in, and navigable without a minimap.
- Let players move between tight streets, short alleys, courtyards, and enterable multi-storey buildings.
- Make shelter useful but temporary, with danger readable through the world.
- Let destruction emerge from storm forces and physical interactions rather than scheduled map events.
- Keep each generated layout fresh while preserving a consistent architectural and visual identity.

## Run Structure

Every difficulty uses a five-minute run. Difficulty changes storm intensity, not duration.

| Elapsed time | Phase | Intended experience |
|---|---|---|
| 0:00–1:00 | Calm opening | The town is readable; the player can orient and choose a route before severe danger. |
| 1:00–2:30 | Storm forming | Wind and debris build, direction changes become a concern, and exposed routes grow risky. |
| 2:30–4:00 | Dangerous | Strong gusts, worsening shelter, and accumulating damage make movement and cover choices urgent. |
| 4:00–5:00 | Extreme destruction | The storm reaches its harshest intensity; severe debris and multiple nearby structural failures are possible. |

The phase boundaries are pacing targets for the run, not instructions to trigger specific collapses or close particular roads. A run ends at five minutes if the player is still alive; death remains a loss condition.

## District Identity and Layout

### Architectural and Visual Identity

- **Place:** A compact European town with layered old and new construction.
- **Urban character:** Close-set street fronts, older painted masonry and plaster, shutters, balconies, tile roofs, newer apartment blocks, modern storefronts, signs, and utility details.
- **Art direction:** Graphic-novel arcade. Use bold building silhouettes, dramatic shadow shapes, saturated accents, and damage states that read clearly at a glance. Materials should remain recognizable; detail must not become visual noise.
- **Lighting:** Overcast daytime. Storm cover may reduce brightness, but streets, entrances, signs, and navigation landmarks remain legible.

### Procedural Layout

Generate a new street network and building arrangement on each run. Procedural variety must follow a town grammar rather than produce an unconstrained maze.

The generator must produce:

- A winding old-town network, not a regular grid.
- Tight streets as the dominant street character, punctuated by occasional openings and longer sightlines.
- Use close-set block-front parcels with 5–6 m local streets and only a central cross of 12 m avenues.
- Reserve larger openings only for short alleys, squares, courtyards, landmark clearance, and objective access.
- Keep adjacent street facades continuous except for intentional openings no wider than 2.5 m.
- Short alleys and playable inner courtyards. Courtyards are useful but risky pockets, not guaranteed safe routes.
- Connected route loops and alternate ways around major blocks. A collapse may close a route, but the district should provide alternate paths through streets, alleys, courtyards, or buildings.
- A calm-condition district crossing time of approximately 60–90 seconds on foot.
- A random safe starting point with at least two clear route options and a recognizable nearby street-level cue.
- A single signature landmark selected per run from the landmark pool below.

Street identities and the landmark should provide orientation in-world. Do not rely on a minimap, compass, or objective arrow to make the generated town navigable. Provide occasional landmark sightlines through the winding streets; the landmark need not be visible from every location.

### Landmark Pool

Select one dominant landmark per generated district:

- Civic clock tower.
- Market hall with a distinctive roof.
- Old bell tower.
- Modern transit or civic building.

Place it as a functional part of the town near useful routes, with sightlines that appear and disappear as the player moves. Street-level color, signage, and facade identity supplement the skyline anchor.

## Buildings and Interiors

- A majority of standard occupied buildings are enterable; purely decorative structures are exceptions, not the norm.
- Generated buildings span 2–10 storeys: low-rise 2–3 storeys, mid-rise 4–6, and tall structures 7–10. The seeded mix keeps all three bands represented.
- Building density must preserve close, street-aligned facades, at least 96 building placements, and at least 65% occupied frontage across eligible block sides.
- Every valid layout is based on seeded irregular block parcels rather than independent random point placement.
- Traditional, modern, residential, commercial, office, and mixed-use forms receive visibly distinct footprints, roofs, and facade treatments.
- Interior layouts vary between runs within recognizable building archetypes. A shop remains legible as a shop; an apartment remains legible as an apartment. Do not randomize rooms into maze-like obstacle courses.
- Enterable buildings provide coherent floor-to-floor circulation, including usable stairs. Entrances and exits must be visually legible from the street and within the interior.
- Building types should support distinct street fronts and interiors, including older homes, shopfronts with upper-floor residences, apartments, civic buildings, and newer mixed-use structures.
- Buildings provide temporary shelter. Shelter degrades as storm exposure and damage increase; entering a building is a risk trade, not immunity.
- Upper floors are generally riskier than lower floors because of greater exposure. This is a tendency, not a guarantee that every ground-floor room is safest.
- The player does not prepare or reinforce shelters in this V1 loop. Survival depends on choosing routes, rooms, timing, and when to leave.

## Storm, Wind, and Shelter

- Wind direction changes frequently. Every direction change is clearly telegraphed through consistent world cues before the new direction takes effect.
- Narrow streets can funnel gusts. Building corners, lee-sides, courtyards, and interiors can create temporary shelter pockets. These pockets change as the wind direction changes.
- The tornado has a weak, delayed bias toward the player's general area, with enough variation to feel uncertain rather than directly controlled. When the player is indoors or out of sight, it retains only a weak pursuit bias; it must not track exact player coordinates through walls.
- Readability cues include the funnel's movement when visible and consistent environmental signals such as flags, loose paper, dust, and vegetation responding to wind.
- Wind strength and shelter value escalate across the run, but local exposure depends on street orientation, cover, height, building condition, and storm direction.

## Physical Destruction and Route Change

Destruction is systemic and physics-driven. The same physical cause-and-effect governs objects at different scales, from small loose props to major structures. The simulation, not a scripted collapse schedule, determines what breaks, moves, and where it lands.

- Building failure can result from accumulated storm damage or an extreme gust. The exact timing and outcome vary with the physical situation.
- Structural failure may be sudden. The game is not required to provide a countdown before a failure.
- During the extreme phase, the storm must be capable of producing several nearby major failures, but it does not force a fixed set of buildings to collapse every run.
- A road or alley is blocked when physical debris actually obstructs it. There are no scheduled, location-specific closures.
- Debris can move when physical forces act on it. It does not disappear or reopen a route merely because a timer or scripted event says so.
- Major collapsed structures are hard route barriers while they obstruct passage. Small loose objects remain distinct from impassable structural wreckage.
- Destruction can significantly change routes and temporarily cut off a direct path. The generated district must offer alternate routes; a dangerous detour is acceptable, an unresolvable soft-lock is not.
- Flying debris can cause serious injury. Avoidance combines movement reactions to smaller hazards with cover and route choices against larger hazards.
- Current damage and structural distress should be communicated through the changed physical environment and presentation, but major failures are not guaranteed to be telegraphed.

## Objectives and V1 Boundaries

This district specification does not define the game's objectives, narrative sequence, or HUD guidance. Those will be decided later. The town should be spatially flexible enough to host future objectives without making any particular route or building mandatory now.

The district is for one tornado survival experience. Other disasters, multiplayer, persistent progression, and shelter-construction mechanics are outside this specification.

## Acceptance Criteria for a District

1. A run lasts five minutes on every difficulty, with the phase schedule defined above; difficulty affects intensity rather than duration.
2. Each run generates a new winding street network and building arrangement while retaining the district's visual grammar.
3. Calm-condition crossing time is approximately 60–90 seconds on foot.
4. The spawn is safe, has at least two clear route options, and is near a recognizable street-level cue.
5. The district has tight streets, short alleys, playable risky courtyards, connected loops, and occasional longer sightlines.
6. A single landmark is selected from the defined pool and is glimpsed from multiple useful routes.
7. A majority of standard occupied buildings are enterable, representative layouts include 2–3, 4–6, and 7–10-storey structures, and interiors use recognizable archetypes with coherent stairs.
8. Upper floors are generally more exposed, shelter degrades over time, and no preparation mechanic is required.
9. Wind direction changes frequently with clear warnings; street geometry and cover produce changing funnels and shelter pockets.
10. Structural damage, collapse, debris movement, and route obstruction emerge from physics rather than timed or hand-authored closure events.
11. Physical blockages can reroute the player, but the district remains escapable through alternate routes.
12. The town remains navigable through environmental landmarks, signs, and street identity without a minimap.

## Deferred Design and Production Decisions

The following are intentionally not fixed by this design pass: exact district dimensions and building counts; the generator's internal implementation; per-object physical parameters and performance strategy; exact damage thresholds; HUD and objective design; and detailed asset production requirements. These require prototyping, architecture, and playtesting without changing the decisions above.
