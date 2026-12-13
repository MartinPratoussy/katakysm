---
title: 'Restore First-Person Camera Look'
type: 'bugfix'
created: '2026-12-13'
status: 'done'
route: 'one-shot'
---

# Restore First-Person Camera Look

## Intent

**Problem:** Mouse look did not work during play because the full-screen HUD could consume pointer events before the player's `_unhandled_input` handler received them.

**Approach:** Handle captured mouse motion in `_input`, before GUI event handling, while preserving the existing Escape behavior. Tornado force tuning remains deferred as a separate task in [deferred work](./deferred-work.md).

## Suggested Review Order

**Mouse input**

- This receives mouse motion before GUI controls can consume it.
  [`player_controller.gd:39`](../../game/scripts/player_controller.gd#L39)

- This gates look on capture and clamps vertical camera rotation.
  [`player_controller.gd:43`](../../game/scripts/player_controller.gd#L43)

**Regression checks**

- This covers mouse-look rotation, pitch limits, and visible-cursor behavior.
  [`smoke_test.gd:67`](../../game/tests/smoke_test.gd#L67)
