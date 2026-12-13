# Decision Log

## 2026-12-13

- **Decision:** Evolve the prototype into an objective-driven narrative game rather than a pure survival loop.
- **Decision:** Keep v1 inside the existing single-village-block scope.
- **Decision:** Narrative subject combines evacuation, rescue, investigation, infrastructure, and shelter responsibilities.
- **Decision:** A high building and bunker may serve as objective or shelter locations without expanding the world.
- **Decision:** Later disasters are a roadmap; v1 implements only the tornado.
- **Decision:** Preserve Easy, Normal, and Hard tornado presets and the existing duration/phase rules.
- **Decision:** Preserve 0-100 health, fall damage, debris impact damage, shelter attenuation, and staged-building collapse.
- **Decision:** Keep all design systems self-contained with no multiplayer, economy, crafting, procedural generation, or persistent progression.
- **Assumption:** Text prompts and one short objective sequence provide sufficient narrative presentation for v1.
- **Open:** The exact objective sequence should be selected during level design and playtest.

## 2026-12-13 - Town District Design

- **Decision:** Replace the fixed single-village-block map direction with a dense, procedurally generated town district. Generate a new winding street network and building arrangement each run.
- **Decision:** Use a compact European town identity with layered old and new buildings and graphic-novel arcade visuals under overcast daytime lighting.
- **Decision:** Use tight streets, short alleys, playable but risky courtyards, connected loops, occasional long sightlines, and landmarks/signs for navigation; no minimap.
- **Decision:** Most occupied buildings are enterable; typical buildings are 3–4 storeys. Interior layouts vary within recognizable building archetypes.
- **Decision:** Use a different signature landmark each run from the civic clock tower, market hall, old bell tower, and modern transit/civic building pool.
- **Decision:** Target a 60–90 second calm-condition district crossing and a random safe spawn with multiple clear exits.
- **Decision:** Every difficulty run lasts five minutes: 60 seconds calm, 90 seconds forming, 90 seconds dangerous, and 60 seconds extreme. Difficulty changes storm intensity, not duration.
- **Decision:** Wind direction changes frequently with clear warning. Street geometry creates wind funnels and temporary shelter pockets.
- **Decision:** The tornado has a weak, delayed player-area pursuit bias; it does not track exact player coordinates through walls.
- **Decision:** Buildings provide degrading shelter; upper floors are generally riskier. The player does not prepare or reinforce shelters.
- **Decision:** Destruction and route changes emerge from physical simulation at all object scales. Accumulated damage or an extreme gust may cause failure; collapse timing is not scripted.
- **Decision:** Physical debris blocks a route when it actually obstructs passage. Debris moves only through physical forces; no scheduled road closures or timer-driven reopening.
- **Decision:** Structural failure may be sudden, flying debris can cause serious injury, and the extreme phase can produce several nearby major failures without guaranteeing specific collapses.
- **Decision:** Major route blockages may force detours, but generated districts must retain alternate routes and avoid soft-locks.
- **Deferred:** Objectives, narrative sequence, exact district dimensions/building counts, simulation performance strategy, and implementation architecture.
- **Supersedes:** Earlier decisions in this log about a fixed village block, fixed tornado route/duration rules, staged building collapse as the desired city behavior, and exclusion of procedural generation.
