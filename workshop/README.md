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

1. Check and package the mod with Harmony's CLI:
   ```powershell
   eu4-harmony check mod
   eu4-harmony package mod --out target/workshop/content
   ```
2. For a **beta** update (`3838535796`), keep `name="Convenience Tools (Beta)"`, `remote_file_id="3838535796"`, and `target/workshop-media/thumbnail-beta.png` in the staged package.
3. For the **public** launch, create the new item with `publishedfileid "0"` (and `visibility "2"` initially), record the assigned IDs in `workshop/item.toml`, update all 5 descriptions and both READMEs with the public Harmony & Regional Combat IDs, re-run `python workshop/media/build.py`, upload the final package, set Steam **Required Items** to Harmony's public ID, apply all 5 localized titles/descriptions + 3 showcase slides, and switch visibility to Public together with Harmony 1.0.0.
