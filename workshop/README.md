# Workshop publication

Convenience Tools maintains two Steam Workshop channels aligned with Harmony:

- **Beta channel** (`beta_published_file_id = 3838535796`, friends-only): requires Harmony beta (`3837775887`).
- **Public channel** (`published_file_id = 0` until Harmony 1.0.0 launch day): will be created alongside Harmony 1.0.0 and Regional Combat so all three launch fresh together and form an official Workshop collection.

## Localized titles and descriptions

Configured in [workshop.toml](workshop.toml) (beta appends ` (Beta)` automatically):

| Steam language | Title | Description |
| --- | --- | --- |
| English | Convenience Tools · powered by Harmony | [description.english.bbcode](description.english.bbcode) |
| Simplified Chinese | 便捷工具 · 由 Harmony 驱动 | [description.schinese.bbcode](description.schinese.bbcode) |
| Traditional Chinese | 便捷工具 · 由 Harmony 驅動 | [description.tchinese.bbcode](description.tchinese.bbcode) |
| Japanese | 便利ツール · powered by Harmony | [description.japanese.bbcode](description.japanese.bbcode) |
| Korean (`koreana`) | 편의 도구 · powered by Harmony | [description.korean.bbcode](description.korean.bbcode) |

## Media generation

Run `python workshop/media/build.py` to generate the beta cover (`thumbnail-beta.png`, < 1 MiB) and three 1920×1080 showcase slides (`01-native-panel.png`, `02-vanilla-rules.png`, `03-multilingual-ecosystem.png`, each < 1 MiB) into `target/workshop-media/` from the clean source artwork and screenshots in `docs/images/` and `mod/thumbnail.png`. Generated slides are not tracked in Git.

## Packaging and uploading

Use [upload.ps1](upload.ps1) to build covers and slides, validate and package `mod/`, stamp channel-specific `descriptor.mod` metadata (`Convenience Tools` vs `Convenience Tools (Beta)`), and upload through the signed-in desktop Steam client via `eu4-harmony workshop` (no SteamCMD):

```powershell
# Dry-run beta packaging (no Steam call):
.\workshop\upload.ps1 -Channel beta -DryRun

# Update the existing beta Workshop item (3838535796) and sync localized pages, slides, tags & required items:
.\workshop\upload.ps1 -Channel beta -Note "Update beta build" -SyncPage

# On Harmony 1.0.0 launch day: create the new private public item and record its ID in workshop.toml and item.toml:
.\workshop\upload.ps1 -Channel public -Create

# After backfilling all three public IDs across item.toml, workshop.toml, READMEs, and descriptions:
.\workshop\upload.ps1 -Channel public -Note "Initial public release for Harmony 1.0.0" -SyncPage

# Sync page metadata only or inspect live item status:
eu4-harmony workshop sync-page --config workshop\workshop.toml --channel beta
eu4-harmony workshop status --config workshop\workshop.toml --channel beta
```
