# Workshop publication

Convenience Tools maintains two Steam Workshop channels aligned with Harmony:

- **Beta channel** (`beta_published_file_id = 3838535796`, friends-only): requires Harmony beta (`3837775887`).
- **Public channel** (`published_file_id = 0` until Harmony 1.0.0 launch day): will be created alongside Harmony 1.0.0 and Regional Combat so all three launch fresh together and form an official Workshop collection.

## Localized titles and descriptions

| Steam language | Title | Description |
| --- | --- | --- |
| English | Convenience Tools — One-Click Make States, Abandon States & Raze (Harmony) | [description.english.bbcode](description.english.bbcode) |
| Simplified Chinese | 便捷工具 Convenience Tools — 一键全国建州 · 拆州 · 焚掠（和鸣 Harmony 生态） | [description.schinese.bbcode](description.schinese.bbcode) |
| Traditional Chinese | 便捷工具 Convenience Tools — 一鍵全國建州 · 拆州 · 焚掠（和鳴 Harmony 生態） | [description.tchinese.bbcode](description.tchinese.bbcode) |
| Japanese | 便利ツール Convenience Tools — 一括ステート化・解除・略奪（Harmony 対応） | [description.japanese.bbcode](description.japanese.bbcode) |
| Korean | 편의 도구 Convenience Tools — 원클릭 주 설정 · 해제 · 약탈 (Harmony) | [description.korean.bbcode](description.korean.bbcode) |

## Media generation

Run `python workshop/media/build.py` to generate the beta cover (`thumbnail-beta.png`, < 1 MiB) and three 1920×1080 showcase slides (`01-native-panel.png`, `02-vanilla-rules.png`, `03-multilingual-ecosystem.png`) into `target/workshop-media/` from the clean source artwork and screenshots in `docs/images/` and `mod/thumbnail.png`. Generated slides are not tracked in Git.

## Packaging and uploading

Use [upload.ps1](upload.ps1) to build covers, validate and package `mod/`, stamp channel-specific `descriptor.mod` metadata (`Convenience Tools` vs `Convenience Tools (Beta)`), and generate a safe SteamCMD VDF (which never overwrites localized titles, descriptions, or visibility on updates):

```powershell
# Dry-run beta packaging and VDF generation (no SteamCMD call):
.\workshop\upload.ps1 -Channel beta -DryRun

# Update the existing beta Workshop item (3838535796):
.\workshop\upload.ps1 -Channel beta -User <steam-login> -Note "Update beta build"

# On Harmony 1.0.0 launch day: create the new private public item and record its ID in workshop/item.toml:
.\workshop\upload.ps1 -Channel public -User <steam-login> -Create

# After backfilling all three public IDs across item.toml, READMEs, and descriptions:
.\workshop\upload.ps1 -Channel public -User <steam-login> -Note "Initial public release for Harmony 1.0.0"
```

Then set Steam **Required Items** to Harmony's public ID, apply all 5 localized titles/descriptions + 3 showcase slides, and switch visibility to Public together with Harmony 1.0.0 and Regional Combat.
