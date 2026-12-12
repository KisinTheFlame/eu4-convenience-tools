# Convenience Tools

A single-player Europa Universalis IV 1.37.5 mod built on Harmony. Open **Convenience Tools** from the panel button strip to run country-wide batch operations:

- **Abandon states**. Uses the game's checks, leaving the capital state and any other ineligible state alone. State cores become territorial cores, as in the base game.
- **Make states**. Leaves every area containing an owned trade company province alone. Tries areas by owned development, highest first; ties prefer lower additional governing cost, then the area's content key. An area that does not fit is skipped. Does not core provinces or reserve spare capacity.
- **Raze**. Uses the game's rules, costs, rewards and cooldowns.
- **Divert trade** / **Cancel divert trade**. Enables divert trade across eligible subjects in stable tag order using live liberty desire and predicted interaction deltas so no subject is pushed to or above the disloyalty threshold, or cancels divert trade across all active subjects regardless of loyalty.
- **Switch all tributaries' tribute**. Switches all tribute-paying subjects in sorted tag order to None, Ducats, Adm, Dip, Mil, or Manpower using the game's native checks (Mandate of Heaven, subject type, 1-month cooldown, and positive yearly amount), skipping non-tributaries and already-matching tributaries without refreshing cooldown.
- **Batch build**. Opens a dedicated window mirroring the active vanilla or mod building panel layout (with pagination for tall mod panels). Ranks buildable provinces by benefit per cost (with generic Manufactory trade-good resolution and an optional **Include subjects** toggle), supports building to max, building a fixed count, or keeping a treasury reserve, and verifies treasury changes around every build.

A click pauses the game and starts the operation immediately. There is no preview or second confirmation. The game stays paused afterward. Ineligible objects are skipped; a single result line names the operation and its counts, with reasons in its tooltip. The state buttons sit together above separate conquest, subject management, and economy groups; Close and Esc dismiss the window. A change of session or player country ends the batch. Operations do not resume after loading a save or reloading the extension.

Texts are provided in English, Simplified Chinese, Traditional Chinese, Japanese and Korean. Other player languages fall back to English. Multiplayer is not supported.

## Requirements and local use

Requires [Harmony](https://steamcommunity.com/sharedfiles/filedetails/?id=3850559443) **1.3.9 or later** ([GitHub](https://github.com/KisinTheFlame/eu4-harmony)), with its `version.dll` installed as Harmony's instructions describe. Also see [Regional Combat](https://steamcommunity.com/sharedfiles/filedetails/?id=3850559487) ([GitHub](https://github.com/KisinTheFlame/eu4-regional-combat)) from the same Harmony ecosystem.

Enable Convenience Tools in your Paradox Launcher playset (Harmony itself does not need to be in your playset). For local use, enable `mod/` as a local Paradox mod alongside Harmony. The mod requests no sensitive capabilities and contains no native code or base-game rule overrides.

Run its tests with a matching Harmony command line tool:

```powershell
eu4-harmony test mod
```

`mod/eu4-harmony/lua/batch.lua` holds the finite batch rules. `main.lua` owns the window and session lifecycle. The tests run the same batch code against capability answers and the extension in Harmony's fake game.

See [the agreed design](docs/design.md), [verification and its limits](docs/testing.md), [the Workshop release guide](workshop/README.md), [the changelog](CHANGELOG.md), and [the Chinese README](README.zh-CN.md).

## License

Licensed under the [MIT License](LICENSE).
