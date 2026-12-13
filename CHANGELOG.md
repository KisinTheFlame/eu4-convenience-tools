# Changelog

## 0.3.1

Requires Harmony **1.3.9** or later.

- Reduced idle frame overhead by caching widget property writes and only repainting when the open window's state actually changes (returning immediately when both windows are closed).
- Smoothed out frame spikes when opening the **Batch build** window and during batch building by scanning one building per frame on open and capping per-frame skipped-province checks with cached treasury reads.

## 0.3.0

Requires Harmony **1.3.9** or later.

- Added an **Economy / Batch build...** entry opening a dedicated batch-building window that mirrors the active vanilla or mod building panel layout (with pagination for tall mod panels and live buildable counts per slot).
- **Batch build** supports three modes (**Build to max**, **Build fixed count**, and **Keep treasury reserve**), an **Include subjects** toggle, generic **Manufactory** trade-good resolution, benefit-per-cost candidate ranking, and live treasury verification before and after each build.
- Added **Switch all tributaries' tribute** to **Subject management** with the six native tribute buttons (None, Ducats, Adm, Dip, Mil, Manpower), following vanilla rules for Mandate of Heaven, subject type, 1-month cooldown, and positive yearly amount while skipping already-matching tributaries.
- Updated UI translations in English, Simplified Chinese, Traditional Chinese, Japanese, and Korean.

## 0.2.0

Requires Harmony **1.2.0** or later.

- Added a **Subject management** section to the **Convenience Tools** panel with side-by-side **Divert trade** and **Cancel divert trade** batch actions.
- **Divert trade** checks each subject's live liberty desire and predicted interaction change so enabling divert trade never pushes a subject to or above the disloyalty threshold.
- **Cancel divert trade** disables divert trade on all active subjects regardless of loyalty.
- Updated UI translations in English, Simplified Chinese, Traditional Chinese, Japanese, and Korean.

## 0.1.0

First release on the Steam Workshop.

- Added the native-style **Convenience Tools** window attached to the panel button strip beside the minimap.
- Added one-click country-wide **Make states** (ordered by owned area development, skipping trade company areas and skipping areas that do not fit remaining governing capacity), **Abandon states** (respecting vanilla capital and eligibility checks), and **Raze** (using vanilla costs, rewards, and cooldowns).
- Automatically pauses before execution and shows a concise one-line summary with a detailed skipped-reasons tooltip.
- Added UI translations in English, Simplified Chinese, Traditional Chinese, Japanese, and Korean.
