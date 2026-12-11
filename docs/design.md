# Design

Status: initial release agreed on 2026-11-12; subject divert trade agreed on 2026-12-07; batch building construction agreed and refined on 2026-12-11.

Convenience Tools is an independent Harmony mod for finite, country-wide operations. It adds a main extension window with grouped action buttons and a separate native batch-building window. It follows the game's checks and effects and operates only on the player's own territory and subjects. Multiplayer is outside the project's foreseeable scope.

## Operations

1. Abandon every state the game permits. Deduplicate by area; do not bypass the capital, conversion or other native restrictions.
2. Make states without exceeding current governing capacity. Do not finish territorial cores. Exclude an area if any owned member belongs to a trade company. Sort by owned total development descending, additional governing cost ascending, and finally stable area key. Skip an area that does not fit and continue. Leave no arbitrary reserve. If the next capacity change cannot be determined reliably, stop state creation.
3. Raze every owned province the game permits. Keep the original costs, rewards and cooldowns. Do not add a separate power-cap policy.
4. Enable subject divert trade (`divert_trade`) across the player's subjects in stable tag order, skipping subjects that do not offer the interaction, are already diverting trade, are refused by native checks, or whose projected liberty desire (`raw + liberty_desire_change` in integer thousandths) would reach or exceed the game's disloyalty threshold (`disloyal_at`, 50% in vanilla) with no arbitrary reserve. Recheck live liberty desire after each enable; if an unexpected change or disloyalty occurs, record the reason and continue without reverting already executed native commands.
5. Cancel subject divert trade (`divert_trade`) across all of the player's subjects in stable tag order that currently have it active and may cancel it, regardless of loyalty.
6. Batch-build a chosen building (including the generic `"manufactory"` slot resolved per province by trade good, or any custom mod building shown in the game's building panel) in one of three independent modes:
   - **Build to max**: build until out of treasury or eligible province slots.
   - **Build count (`N`)**: build up to `N` buildings (default `5`, min `1`, native peace-treaty `[-][+]` selector: left-click `±1`, Shift `±5`, right-click/Ctrl `±10`). Finishes cleanly with a summary if fewer than `N` provinces are buildable.
   - **Build keeping reserve (`X`)**: build without letting treasury fall below `X` ducats (default `500`, min `0`, native peace-treaty gold `[-][+]` selector: left-click `±100`, Shift `±10`, right-click/Ctrl `±1000`). Expensive provinces that would breach `X` are skipped so cheaper provinces later in the ranking can still be built.

   Candidates are ordered strictly by macrobuilder `benefit_per_cost` descending, province total development descending, and province ID ascending. An optional session checkbox ("Include subjects", off by default) mixes subject provinces into the same ranking. Never destroy existing buildings to free slots; native in-place upgrades follow the game's rules; no minimum-benefit threshold is added. Each build command checks live integer-thousandth treasury and province options beforehand and re-reads live treasury immediately afterwards; on an unexpected treasury anomaly (no deduction, reserve breach, or mismatched deduction) the batch stops further builds without reverting already executed commands.

## Interaction

Clicking an action button immediately pauses the game and starts work. No preview, second confirmation, exclusion list, or stop button. A finite batch may span frames so that it fits Harmony's task time limit. Commands recheck eligibility; individual refusals do not stop unrelated commands. A finished batch reports the operation's name and succeeded, skipped and failed counts on one fixed-height line. Before an operation that line is empty; its native tooltip holds the reasons after completion (or a translated empty-list message when applicable). Time remains paused for the player to resume.

The native blue-and-gold main window groups Make states and Abandon states side by side under State management, Raze under Conquest, Divert trade and Cancel divert trade side by side under Subject management, and a Batch build entry button under Economy. Opening Batch build dynamically builds a separate native blue-and-gold sub-window via `game.window.define` from `building.panel()` so the left side mirrors the active game and mods' own building panel 1:1 (category banners, icons, localized headings, upgrade arrows, and building buttons with buildable counts beneath each icon; tall mod panels paginate cleanly at category-row boundaries). Unavailable/locked buildings stay in place disabled. On the right side sit the selected building name, its buildable province count, a native "Include subjects" checkbox, and three visually separated framed cards (one per mode) with native peace-treaty `[-][+]` number selectors. Both windows can be dragged and dismissed with Close or Esc.

Do not let a pending batch act for another country or session. Batch-build selection, `N`, `X`, and Include subjects persist within the same session across closing and reopening the sub-window, and reset on a new session; nothing is persisted to saves. Provide Simplified Chinese, Traditional Chinese, Japanese, Korean and English texts; other player languages use English.

## Boundaries

The extension owns selection, ordering, UI controls and finite batching. Harmony supplies general province, area, capacity, subject liberty desire, building catalog/panel/candidate evaluation, dynamic window layout definition, and native-command capabilities; it does not contain this mod's country-wide policy. The original game and the player's files are not changed by development tests.
