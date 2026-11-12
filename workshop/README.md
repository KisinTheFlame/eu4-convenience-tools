# Workshop publication

The independent item's publication sources. [Convenience Tools](https://steamcommunity.com/sharedfiles/filedetails/?id=3838535796), version 0.1.0, is uploaded and **friends-only**. It requires the released [Harmony 0.1.5](https://steamcommunity.com/sharedfiles/filedetails/?id=3837775887). The four language variants and Required Items relation have been saved and verified on the owner page.

## Publication resources

| Steam language | Title | Description |
| --- | --- | --- |
| english | Convenience Tools | [English](description.english.bbcode) |
| schinese | 便捷工具 | [Simplified Chinese](description.schinese.bbcode) |
| japanese | 便利ツール | [Japanese](description.japanese.bbcode) |
| koreana | 편의 도구 | [Korean](description.koreana.bbcode) |

- [Cover](../mod/thumbnail.png): 1024 by 1024 PNG below 1 MB. The selected illustration is [D, modern editorial](../design/cover-candidates/2026-11-13/D-modern-editorial.png), generated with Codex CLI. The [original and production notes](../design/cover-candidates/2026-11-13/README.md) preserve the full-quality source; the upload copy uses a 256-color palette to meet Steam's size limit. `render-cover.py` produced the previous screenshot-based cover and is not used for the current cover.
- [Item metadata](item.toml): item id 3838535796; required item [Harmony, 3837775887](https://steamcommunity.com/sharedfiles/filedetails/?id=3837775887); minimum Harmony version 0.1.5. All four descriptions contain that released version.
- [Friends-only build template](item.vdf.in): separate item identity and content, with no credentials. Visibility `1` is Steam's [`k_ERemoteStoragePublishedFileVisibilityFriendsOnly`](https://partner.steamgames.com/doc/api/ISteamRemoteStorage#ERemoteStoragePublishedFileVisibility). Preserve it in future updates; `0` would make the item public and `2` would make it private.
- The mod descriptor names Harmony as a load dependency and includes the cover. This is separate from Steam's Required Items relation, which has also been verified.

## Updating the existing item

Harmony's command line tool can check and package arbitrary extension mods:

```powershell
eu4-harmony check mod
eu4-harmony package mod --out target/workshop/content
```

The package contains only the descriptor, cover, manifest, Lua and four localisation files; tests, docs and publication sources stay out. This machine already has SteamCMD in `%LOCALAPPDATA%\eu4-harmony-dev\steamcmd\steamcmd.exe`.

Harmony's `cargo xtask workshop-upload` is specific to Harmony: it fixes the title, item id, native binaries, clean-master version checks and framework tag. Do not use it for this mod. Use SteamCMD with an independent VDF instead. `item.vdf.in` is a template, not a ready-to-run upload instruction.

Before uploading an update:

1. Confirm the required Harmony version is released. Keep `minimum_harmony_version`, all descriptions and both READMEs consistent. The manifest's `api_version = "0.3"` identifies the capability catalogue; it does not express a minimum framework release.
2. Recheck and rebuild the package. Render the concrete VDF with absolute content and cover paths, the English description, **published file id 3838535796**, and **visibility 1**. The existing local `target/workshop/update.vdf` uses those values. Do not reuse initial-creation or review VDFs, or set the item id to 0.
3. Run SteamCMD's `+login <account> +workshop_build_item <vdf> +quit` in the user's interactive terminal. The user enters any password or Steam Guard challenge themselves. Never read saved credentials or fill a challenge for them.
4. Verify the same item, language variants, Harmony Required Items relation and friends-only visibility. SteamCMD's VDF does not configure all language variants or that required-item relation.

No GitHub repository is needed for this upload. The mod's git history stays local until a remote and its visibility are explicitly chosen.

## Owner-page verification

Creation and the final content update both returned SteamCMD `Success`. The final descriptor contains `remote_file_id="3838535796"`. The item was initially uploaded as a private draft; its current owner-page state was verified through Steam client UI Automation on 2026-11-13:

- [x] English title and description match the English source; the Simplified Chinese, Japanese and Korean variants were saved and read back, with server save confirmations and language update times.
- [x] **Required Items** contains Harmony, item 3837775887. The relation was saved and appears on the item page.
- [x] The item page displays **Friends Only**. This was already set when the page was opened and was preserved, not changed to Public.

No further owner-page settings are pending. These settings did not require another item creation or a content upload. All future uploads must use item 3838535796 and preserve friends-only visibility unless the owner explicitly requests a change.
