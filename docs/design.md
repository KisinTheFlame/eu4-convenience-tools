# Design

Status: initial release agreed on 2026-11-12; subject divert trade agreed on 2026-12-07.

Convenience Tools is an independent Harmony mod for finite, country-wide operations. It adds one extension window with grouped action buttons. It follows the game's checks and effects and operates only on the player's own territory and subjects. Multiplayer is outside the project's foreseeable scope.

## Operations

1. Abandon every state the game permits. Deduplicate by area; do not bypass the capital, conversion or other native restrictions.
2. Make states without exceeding current governing capacity. Do not finish territorial cores. Exclude an area if any owned member belongs to a trade company. Sort by owned total development descending, additional governing cost ascending, and finally stable area key. Skip an area that does not fit and continue. Leave no arbitrary reserve. If the next capacity change cannot be determined reliably, stop state creation.
3. Raze every owned province the game permits. Keep the original costs, rewards and cooldowns. Do not add a separate power-cap policy.
4. Enable subject divert trade (`divert_trade`) across the player's subjects in stable tag order, skipping subjects that do not offer the interaction, are already diverting trade, are refused by native checks, or whose projected liberty desire (`raw + liberty_desire_change` in integer thousandths) would reach or exceed the game's disloyalty threshold (`disloyal_at`, 50% in vanilla) with no arbitrary reserve. Recheck live liberty desire after each enable; if an unexpected change or disloyalty occurs, record the reason and continue without reverting already executed native commands.
5. Cancel subject divert trade (`divert_trade`) across all of the player's subjects in stable tag order that currently have it active and may cancel it, regardless of loyalty.

## Interaction

Clicking immediately pauses the game and starts work. No preview, second confirmation, selection, exclusion list, stop button or additional settings. A finite batch may span frames so that it fits Harmony's task time limit. Commands recheck eligibility; individual refusals do not stop unrelated commands. A finished batch reports the operation's name and succeeded, skipped and failed counts on one fixed-height line. Before an operation that line is empty; its native tooltip holds the reasons after completion (or a translated "No subjects" message when the player has no subjects). Time remains paused for the player to resume.

The native blue-and-gold window groups Make states and Abandon states side by side under State management, Raze under Conquest, and Divert trade and Cancel divert trade side by side under Subject management. All headings use existing game icons. The window can be dragged and dismissed with its Close button or Esc. The layout has no dynamic resizing or extra controls.

Do not let a pending batch act for another country or session. Nothing is persisted to saves. Provide Simplified Chinese, Traditional Chinese, Japanese, Korean and English texts; other player languages use English.

## Boundaries

The extension owns selection, ordering and finite batching. Harmony supplies general province, area, capacity, subject liberty desire and native-command capabilities; it does not contain this mod's country-wide policy. The original game and the player's files are not changed by development tests.
