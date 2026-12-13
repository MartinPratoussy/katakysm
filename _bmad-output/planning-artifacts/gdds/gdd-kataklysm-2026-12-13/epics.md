# Kataklysm - Development Epics

## Epic 1: Narrative Objective Framework

Create a small objective-state system that starts an objective, tracks progress, announces completion, and advances to the next objective.

- Preserve survival win/loss independently of objective completion.
- Support reach, interact, locate, and optional rescue-style objective types.
- Expose objective state to the HUD and end state.

## Epic 2: Village Objective Content

Author a short objective sequence inside the existing village block.

- Use existing buildings and shelter locations.
- Keep one objective at a time visible.
- Place objectives to teach wind and shelter before the peak.
- Provide at least one optional objective for ending quality or rating.

## Epic 3: Tornado Arc Presentation

Improve the legibility of forming, peak, and dissipation states.

- Preserve event durations and phase proportions.
- Connect visual and audio feedback to phase and wind strength.
- Keep all forces bounded and deterministic.

## Epic 4: Player and Narrative HUD

Improve the first-person interface into a game presentation.

- Keep health, event timer, phase, wind, and current objective readable.
- Present objective introductions and completion feedback clearly.
- Add a structured result screen for victory, defeat, and objective completion.

## Epic 5: Difficulty and Narrative Balance

Verify Easy, Normal, and Hard across the objective sequence.

- Ensure Hard differs materially from Normal and Easy.
- Prevent mandatory objectives from routinely requiring lethal exposure.
- Keep fall, impact, health, and shelter rules unchanged.

## Epic 6: Regression and Playtest

Extend the existing smoke suite and establish manual playtest coverage.

- Protect existing physics, damage, difficulty, and collapse behavior.
- Verify objective progression and reset behavior.
- Run headless import and smoke tests.
- Record a repeatable playtest result for Normal and Hard.

## Epic 7: Scenario Framework Foundation

Build only the reusable seams needed for a future multi-disaster campaign.

- Separate objective progression from tornado implementation.
- Treat shelter, evacuation, investigation, and rescue as scenario components.
- Keep the framework small and v1-specific; do not implement another disaster.
