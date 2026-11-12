# Verification

Checked on 2026-11-12 with EU4 1.37.5 and Harmony mainline `daf21a47` plus the local `province.area`, live `country.governing_capacity` and extension-text tooltip capabilities. This mod needs them; they are not present in released Harmony 0.1.4.

## Repeatable tests

From this repository, with the matching Harmony command line tool:

```powershell
eu4-harmony test mod
```

13 tests pass. They exercise the actual batch code: area deduplication, a company province excluding its whole area, development/cost/key ordering, skipping an oversized area, exact capacity fill, fresh capacity reads, already-exceeded capacity, an unknown cost stopping state creation, individual failures, country changes, duplicate clicks, pause retention, session reset and four-language result text selection.

## Hidden-game run

One independently claimed, hidden and silent test game was used. No player's files or installed framework were changed. The mod's real three-button window was opened through its entry button and clicked through the test game's own input capability.

- Castile: abandonment completed 8 areas and skipped the capital area. The state button then completed 8 areas, preserving territorial cores. Capacity after restoration was 116.000 of 400.000; both batches left the date unchanged and the game paused.
- A targeted Galicia comparison, 28 development: territory cost 7.000; predicted statehood increment 7.000; actual half-core state cost 14.000. Live country capacity changed by exactly 7.000 immediately, without a game day or an explicit cache refresh. The timing of the game's own cached-field writes was not measured.
- Great Horde: the raze button completed 2 provinces and skipped 15 cores. Province 295 changed from 6/6/5 to 4/4/3, and 297 from 2/2/1 to 1/1/1. Time stayed paused.
- Castile's mixed `cape_of_good_hope_area`: owned province 1177 belonged to a company, owned 1179 did not. The state button's result explicitly logged `CT_TRADE_COMPANY: 1`; the whole area was skipped. Other 9 areas were already states.

Detailed native evidence and screenshots are in the accompanying Harmony worktree's `docs/research/area-governing-cost.md` and `docs/prototype-log/2026-11-12-convenience-tools.md`.

## Grouped window and result tooltip

A second independent claim, `convenience-ui`, tested the 508 by 320 GUI-unit window with its grouped headings, native icons, side-by-side state buttons and separate Raze button. Its result line is empty before an operation. Make states reported 0 done, 9 skipped and 0 failed on the initial Castile state set; hovering the actual result text showed the translated already-state reason and count in the native tooltip. Close, Esc and title dragging worked, and the result survived closing and reopening. Time stayed paused on 1444.11.11.

![The grouped native window](images/window.png)

![The single result line and its tooltip](images/result-tooltip.png)

The claim was restarted with each player language. English used Segoe UI, Japanese Yu Gothic UI and Korean Malgun Gothic; Chinese retained the inherited custom fonts. All four showed the complete mod title, group headings, three button labels, single-line 0/9/0 summary and reason tooltip without clipping or missing glyphs at the tested frame size and UI scale. The native Close button and the underlying game followed the inherited Chinese playset.

Language screenshots: [English](images/window-english.png), [Japanese](images/window-japanese.png), [Korean](images/window-korean.png). The matching Harmony run record is `docs/prototype-log/2026-11-12-convenience-ui.md`.

No batch rules were changed for the interface. The existing tests also check that the result stays on one line, that reason tooltips are translated, and that session reset clears both fields. All four localisation files have the same 22 keys. Area scanning does not sum national capacity; each eligible state uses the separate live country-capacity read immediately before its command and again after success. A failed required read on either side ends state creation, as the regression test verifies.

## Reviewed capacity interface

A focused hidden-game follow-up used local `province.area` results and separate integer-thousandth `country.governing_capacity` reads. Galicia was prepared as territory costing 7000, with live national used capacity 210500 and predicted state increment 7000. The actual mod button completed 1 state, skipped 8 and failed 0; its area cost became 14000 and the live total 217500, without advancing the date or resuming time. The smoke claim was released without a crash. The accompanying Harmony record is `docs/prototype-log/2026-11-12-convenience-reviewed-capacity.md`.

A different, visible claim is retained for the user's requested hands-on trial until they finish. It starts at untouched Castile 1444.11.11 with the tool open, no batch executed and a local initial save for restoring the setup. That trial is not an automated verification run and its outcome is not yet recorded.

## Limits

The capacity boundary and exact fill were tested against capability answers, not by filling a live country's capacity to its limit. Large countries, total-conversion maps, strongly discounted costs crossing the 1% floor, and scripted effects changing unrelated governing modifiers were not tested in the running game. An unverifiable cost stops state creation; a result differing from the projection stops further states. No attempt is made to reverse an already executed native command.

The UI run inspected the four languages at the inherited frame size and UI scale with 0/9/0 result counts. Other UI scales, very large counts and arbitrarily long reasons were not exhaustively checked. Both claims were released with no crash; the status command then reported no held test games. Raw captures and temporary capture scripts were removed, retaining only the evidence images, ordinary build caches and the claim tool's seven-day logs. The development copy is not installed or published.
