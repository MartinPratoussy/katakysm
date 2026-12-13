---
title: "Kataklysm - Game Design Document"
game_type: "survival"
platforms:
  - "PC"
created: "2026-12-13"
updated: "2026-12-13"
---

# Kataklysm - Game Design Document

**Author:** Marti
**Game Type:** survival
**Target Platform(s):** PC

---

## Executive Summary

### Core Concept

Kataklysm is a first-person tornado survival game set in a dense, procedurally generated European town district. Each run lasts five minutes. The player navigates tight streets, alleys, courtyards, and enterable multi-storey buildings as a physically simulated storm intensifies and reshapes routes through destruction.

The prototype establishes responsive arcade physics: wind moves props, debris can injure or displace the player, and shelter reduces exposure. V1 grows that survival loop into a readable, replayable town experience with systemic destruction. The city's objective sequence and narrative content will be designed separately.

### Target Audience

- Players interested in environmental danger, first-person survival, and disaster stories.
- Players who enjoy learning through visible cause-and-effect rather than dense simulation systems.
- Solo PC players seeking short, tense, replayable sessions.

### Unique Selling Points (USPs)

- A first-person tornado experience where sheltering, movement, and timing remain meaningful while the town physically reacts.
- A fresh winding town layout each run, with enterable multi-storey buildings and in-world navigation.
- A readable arcade-simulation approach where destruction emerges from physical cause and effect rather than scheduled map events.
- A scenario framework that can later support more natural disasters without changing the short-session structure.

---

## Goals and Context

### Project Goals

- Evolve the prototype into a complete five-minute first-person tornado survival experience in a dense town district.
- Make procedural layouts navigable, replayable, and coherent through consistent spatial and architectural rules.
- Make enterable buildings and changing shelter meaningful without making interiors permanently safe.
- Preserve readable survival rules and physics-driven destruction while difficulty changes storm intensity, not run duration.

### Background and Rationale

The prototype currently supports first-person movement, wind and debris, health, fall and impact damage, shelter, building damage, and win/defeat states. The V1 city direction supersedes the earlier single-block, fixed-map scope. The five-minute run, procedural district, enterable buildings, and physical destruction are design requirements; objective sequencing remains open for later design.

---

## Core Gameplay

### Game Pillars

1. **Survive through spatial choices.** Streets, alleys, courtyards, floors, and shelter offer different risks as the storm changes.
2. **Read the storm in the world.** Wind shifts are telegraphed; landmarks, signs, debris, and damage communicate changing conditions.
3. **Let destruction emerge.** Storm forces and physical interactions—not scripted closures—determine what breaks and how routes change.
4. **Make every run a fresh town.** Generated layouts vary while preserving recognizable architecture and navigable town grammar.

### Core Gameplay Loop

1. Enter a newly generated district and orient using its streets, signs, and skyline landmark.
2. Choose a route through exposed streets, alleys, courtyards, and enterable buildings.
3. Read the changing wind and storm cues; move between temporary shelter and exposed routes.
4. React to debris and physical damage as collapses alter the available paths.
5. Survive the five-minute storm or lose when health reaches 0.
6. Replay in a newly generated town with a different layout.

### Win/Loss Conditions

- The player wins by remaining alive until the five-minute run ends.
- The player loses when health reaches 0.
- Objective and narrative conditions are not defined by the city specification and must not be treated as locked V1 requirements.

---

## Game Mechanics

### Primary Mechanics

**Tornado event**

- Every difficulty run lasts five minutes.
- The pacing is 60 seconds calm, 90 seconds forming, 90 seconds dangerous, and 60 seconds extreme destruction.
- Difficulty changes storm intensity, not duration.
- Wind direction changes frequently and every shift is telegraphed.
- Narrow streets can funnel wind; corners, lee-sides, courtyards, and interiors create temporary shelter pockets.
- The tornado has a weak, delayed bias toward the player's general area, with variation and no exact tracking through walls.

**Player movement and exposure**

- The player retains first-person movement and direct steering.
- Base walking speed is 4 m/s and sprint speed is 10 m/s; the typical 260 m primary-road crossing takes about 65 seconds at walking speed, before wind or detours.
- Exposed wind adds bounded drift and lift.
- Shelter reduces wind exposure, but protection degrades as the storm damages the building.
- Upper floors are generally riskier due to greater exposure.
- Player health remains clamped from 0 to 100.

**Damage**

- Falls over 3 m remove 10 health per additional meter.
- Loose props or detached chunks hitting at 8 m/s or less deal no damage.
- Impacts above 8 m/s remove 15 health.
- Duplicate impact hits should be deduplicated or cooled down to prevent accidental instant defeat.

**Objects and structures**

- Destruction is systemic and physics-driven across object scales, from small props to major structures.
- Accumulated storm damage or an extreme gust can cause structural failure; timing and outcomes vary with physical conditions.
- Failures can be sudden. No specific building is scheduled to collapse.
- The extreme phase can produce several nearby major failures, but does not guarantee a fixed set of collapses each run.
- Debris blocks a route when it physically obstructs passage; physical forces determine whether debris later moves.
- Major structural wreckage is a hard barrier while it blocks a route. Reroutes are possible, but the district must not soft-lock the player.
- Flying debris can cause serious injury; avoidance combines reactions, cover, and route choice.

**Narrative objectives**

- Objectives and narrative content are intentionally deferred for a later design pass.
- The generated district should support future spatial objectives without requiring any specific building, route, or sequence in this specification.

### Controls and Input

- WASD or equivalent for movement.
- Mouse for view control.
- Shift for sprint.
- Space for jump.
- Context action for objective interactions.
- Esc for difficulty menu and pause/cursor behavior.

---

## Survival Game Specific Elements

### Resource Gathering and Crafting

No resource gathering or crafting is planned for v1. Kataklysm's resources are the player's health, time, shelter, and route choice.

### Survival Needs

- Health is the only persistent player vitals system.
- Shelter is an environmental protection state, not an inventory resource.
- No hunger, thirst, temperature, sleep, or sanity systems are included.

### Environmental Threats

- A five-minute storm with calm, forming, dangerous, and extreme phases.
- Directional and inward wind forces.
- Wind funneling through streets and shifting shelter pockets.
- Physics-driven object movement and structural collapse.
- High-speed debris impact.
- Fall damage after wind or debris displacement.

### Base Building

No construction or base-building system is planned. Existing buildings serve as fixed shelter locations.

### Progression and Technology

- Runs use Easy, Normal, and Hard intensity settings; all last five minutes.
- Replayability comes from newly generated street networks, building arrangements, and storm outcomes.
- No permanent stat progression or tech tree is planned.

### World Structure

- A procedurally generated, winding European town district with tight streets, short alleys, and playable risky courtyards.
- A new street network and building arrangement each run, constrained by a consistent navigable town grammar.
- A dense block-parcel layout with 5–6 m local streets, a central 12 m avenue cross, at least 96 placements, and at least 65% occupied block frontage.
- A guaranteed seeded mix of 2–3, 4–6, and 7–10-storey buildings with at least four visually distinct European archetypes.
- A single variable signature landmark per run, chosen from a defined landmark pool.
- Most occupied buildings are enterable; layouts guarantee 2–3, 4–6, and 7–10-storey structures and recognizable European architectural interior archetypes.
- In-world navigation uses landmarks, signs, and street identity rather than a minimap.

---

## Progression and Balance

### Player Progression

There is no permanent character progression. Players build familiarity with the town's visual language and survival decisions while each run presents a new layout. Narrative and objective progression will be designed separately.

### Difficulty Curve

- All difficulties use the same five-minute phase schedule.
- Easy should be readable and forgiving for learning shelter and debris behavior.
- Normal should balance exposure, timing, and environmental pressure.
- Hard should make wind and physical destruction meaningfully more dangerous while retaining player control.
- The storm escalates through the dangerous phase and reaches its harshest pressure during the final extreme minute.

### Economy and Resources

There is no economy or collectible resource economy. A run's core outcome is survival; objective-related outcome systems remain undecided.

---

## Level Design Framework

### Level Types

- One procedurally generated town district per run.
- A connected winding street network with short alleys, risky courtyards, and alternate routes.
- Enterable multi-storey buildings that provide temporary, degrading shelter.
- See [city-district-spec.md](./city-district-spec.md) for the complete district design requirements.

### Level Progression

The map is generated anew for each run. The player starts at a safe location with multiple clear route options, orients using local identity and a signature skyline landmark, then adapts as wind and physical destruction change exposure and route availability. This specification does not define objective beats.

---

## Art and Audio Direction

### Art Style

Use a graphic-novel arcade style for a layered old-and-new European town under overcast daytime light. Bold silhouettes, dramatic shadows, vivid accents, distinctive signs, and readable damage communicate location and danger without visual clutter. Preserve clear street, entrance, shelter, and landmark readability.

### Audio and Music

- Wind intensity that follows tornado phase and distance.
- Wind direction changes communicate through consistent world cues.
- Debris, impacts, structural failure, and route changes sound and read as consequences of physical events.
- A restrained soundtrack or soundscape that increases tension without masking wind and collision cues.

---

## Technical Specifications

### Performance Requirements

- Sustain 60 FPS on the target PC development hardware.
- Keep storm forces and physical object counts within a performance budget established during implementation.
- Generate and initialize a valid district before active play begins.
- World state must reset correctly between runs, including generated layout and physical damage.

### Platform-Specific Details

- Godot 4 first-person PC build.
- Keyboard and mouse input.
- No multiplayer or external asset dependency in v1.

### Asset Requirements

- Existing built-in meshes and materials may be used until production assets are justified.
- Modular visual language for layered European facades, street fronts, rooftops, signs, alleys, and courtyards.
- Recognizable building archetypes with enterable floors, stairs, and interior room sets.
- Variable signature landmark assets for the civic clock tower, market hall, old bell tower, or modern transit/civic building.
- Player HUD and objective UI will be specified separately.
- Tornado, prop, shelter, and destruction presentation.

---

## Development Epics

The existing [epics.md](./epics.md) predates the agreed procedural district and five-minute run direction. Reconcile its implementation scope with this GDD and [city-district-spec.md](./city-district-spec.md) before production planning. Objective design remains a separate future decision.

---

## Success Metrics

### Technical Metrics

- 60 FPS sustained during peak-Hard play on the target PC.
- No force, spawning, health, or damage values outside approved bounds.
- Scene import succeeds headlessly.
- Smoke suite exits successfully.
- Run state resets cleanly, and each new run can initialize a valid generated district.

### Gameplay Metrics

- Players can orient themselves without a minimap using the generated town's streets, signs, and landmark.
- Players can identify temporary shelter and react to telegraphed wind shifts.
- A generated district supports a 60–90 second calm-condition crossing and multiple viable routes.
- Hard is materially more intense than Normal and Normal more intense than Easy, while all runs last five minutes.
- Physical damage and route changes read as consequences of the storm rather than scheduled map events.

---

## Out of Scope

- A second disaster type in v1.
- Objective sequence and narrative content for this district; these will be designed later.
- Multiplayer.
- Persistent progression, crafting, inventory, economy, or tech trees.
- Realistic fluid simulation.
- Long campaigns and endgame systems.

---

## Assumptions and Dependencies

- V1 graybox target: a typical 260 m primary-road crossing at 4 m/s walking speed, supported by at least 96 occupied buildings and dense block-frontage generation; generated layouts keep the calm-condition crossing within 60–90 seconds.
- [OPEN: Reconcile the current architecture document and implementation epics with the procedural district and physics-driven destruction direction before production planning.]
- [ASSUMPTION: "The long-term vision is to reuse objective, shelter, evacuation, and hazard systems across later disaster scenarios, but Kataklysm is not a second-disaster or campaign build in v1."]
