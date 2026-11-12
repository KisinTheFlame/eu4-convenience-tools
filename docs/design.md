# First release design

Status: agreed by the owner on 2026-11-12; built locally and tried the same day, with limits in [testing.md](testing.md).

Convenience Tools is an independent Harmony mod for finite, country-wide operations. It adds one extension window with three buttons. It follows the game's checks and effects and operates only on the player's own territory. Multiplayer is outside the project's foreseeable scope.

## Operations

1. Abandon every state the game permits. Deduplicate by area; do not bypass the capital, conversion or other native restrictions.
2. Make states without exceeding current governing capacity. Do not finish territorial cores. Exclude an area if any owned member belongs to a trade company. Sort by owned total development descending, additional governing cost ascending, and finally stable area key. Skip an area that does not fit and continue. Leave no arbitrary reserve. If the next capacity change cannot be determined reliably, stop state creation.
3. Raze every owned province the game permits. Keep the original costs, rewards and cooldowns. Do not add a separate power-cap policy.

## Interaction

Clicking immediately pauses the game and starts work. No preview, second confirmation, selection, exclusion list, stop button or additional settings. A finite batch may span frames so that it fits Harmony's task time limit. Commands recheck eligibility; individual refusals do not stop unrelated commands. A finished batch reports the operation's name and succeeded, skipped and failed counts on one fixed-height line. Before an operation that line is empty; its native tooltip holds the reasons after completion. Time remains paused for the player to resume.

The native blue-and-gold window groups Make states and Abandon states side by side under State management, followed by Raze under Conquest. Both headings use existing game icons. The window can be dragged and dismissed with its Close button or Esc. The layout has no dynamic resizing or extra controls.

Do not let a pending batch act for another country or session. Nothing is persisted to saves. Provide Simplified Chinese, Japanese, Korean and English texts; other player languages use English.

## Boundaries

The extension owns selection, ordering and finite batching. Harmony supplies general province, area, capacity and native-command capabilities; it does not contain this mod's country-wide policy. The original game and the player's files are not changed by development tests.
