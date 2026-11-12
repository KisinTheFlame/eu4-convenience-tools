# Workshop release draft

The independent item's local publication sources. No item has been created or uploaded. The supporting Harmony capabilities are in [Harmony's pull request](https://github.com/KisinTheFlame/eu4-harmony/pull/183); its actual publicly released version must be known before this mod is uploaded.

## Prepared resources

| Steam language | Title | Description |
| --- | --- | --- |
| english | Convenience Tools | [English](description.english.bbcode) |
| schinese | 便捷工具 | [Simplified Chinese](description.schinese.bbcode) |
| japanese | 便利ツール | [Japanese](description.japanese.bbcode) |
| koreana | 편의 도구 | [Korean](description.koreana.bbcode) |

- [Cover](../mod/thumbnail.png): 1024 by 1024 PNG below 1 MB. [The renderer](render-cover.py) composes the verified English controls with the unhovered native footer and the native panel texture; it does not alter the source evidence screenshots.
- [Item metadata](item.toml): item id 0 until Steam creates it; required item [Harmony, 3837775887](https://steamcommunity.com/sharedfiles/filedetails/?id=3837775887). The minimum version is deliberately empty pending Harmony's release. The descriptions retain the corresponding `{{HARMONY_MIN_VERSION}}` draft marker.
- [Private-item build template](item.vdf.in): the same SteamCMD `workshop_build_item` fields used by Harmony, with separate item identity and content. It has no credentials.
- The mod descriptor names Harmony as a load dependency and includes the cover. A descriptor dependency does not set Steam's Required Items relation; set that on the item's owner page too.

## Existing tools and the remaining steps

Harmony's command line tool can check and package arbitrary extension mods:

```powershell
eu4-harmony check mod
eu4-harmony package mod --out target/workshop/content
```

The package contains only the descriptor, cover, manifest, Lua and four localisation files; tests, docs and publication sources stay out. This machine already has SteamCMD in `%LOCALAPPDATA%\eu4-harmony-dev\steamcmd\steamcmd.exe`.

Harmony's `cargo xtask workshop-upload` is specific to Harmony: it fixes the title, item id, native binaries, clean-master version checks and framework tag. Do not use it for this mod. Reuse SteamCMD itself with an independent VDF instead. `item.vdf.in` is a template, not a ready-to-run upload instruction.

Before uploading:

1. Confirm the public Harmony release includes area costs, live national capacity and text tooltips. Fill `minimum_harmony_version` in `item.toml`, replace the draft marker in every description, and update both READMEs to that exact requirement. The manifest's `api_version = "0.3"` identifies the capability catalogue; it does not express a minimum framework release. No unsupported manifest field is added.
2. Recheck and rebuild the final package. Render a concrete VDF from the template with absolute content/cover paths, English description text and published file id 0 for initial creation. Keep visibility 2 while finishing the page.
3. Run SteamCMD's `+login <account> +workshop_build_item <vdf> +quit` in the user's interactive terminal. The user enters any password or Steam Guard challenge themselves. Never read saved credentials or fill a challenge for them.
4. SteamCMD writes the new item id into the concrete VDF. Record it in `item.toml` and the descriptor's `remote_file_id`; repackage and update the same item with that id. Do not create another item.
5. On the item's owner page, set each language's title and description, add Harmony 3837775887 under Required Items, and verify the intended game tags, cover and visibility. SteamCMD's VDF does not set those four language variants or the required-item relation. Publish only once the released dependency and final package are in place.

No GitHub repository is needed for this upload. The mod's git history stays local until a remote and its visibility are explicitly chosen.
