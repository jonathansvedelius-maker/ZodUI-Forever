# Feasibility: theming EllesmereUI on WoW Forever

Checked 2026-12-07 against the **installed** EllesmereUI 10.0.7 (plugin API **7**) and the GitHub `main` branch
(commit `27760c6`, plugin API **8**). Where the two differ, only what the installed version has is used unguarded.

EllesmereUI's licence is "all rights reserved": this addon contains none of its code or art.

## Supported (used)

| Wish | How | Evidence |
|---|---|---|
| Statusbar textures | LibSharedMedia `statusbar`; EUI lists them as `sm:<name>`, late ones too | `EllesmereUI.AppendSharedMediaTextures` |
| Border textures on EUI's own frames | LibSharedMedia `border`; EUI draws them as a backdrop edge of 12, 16, 24 or 32 | `GetBorderTextureList`, `ResolveBorderTexture`, `ApplyBorderStyle` |
| Settings pages, live preview | `RegisterPlugin`, `getHeaderBuilder`, `EllesmereUI.Widgets` | `PLUGINS_API.md` |
| A themed EUI profile | `ExportProfile` -> `DecodeImportString` -> `EncodePayload` -> `ImportProfileInteractive`: a **new** profile the player confirms in EUI's own import page | `EllesmereUI_Profiles.lua` |

## Works, but not promised by EllesmereUI (used, and fails quietly)

| Wish | How | If EUI changes it |
|---|---|---|
| Ornaments on unit frames | Our own frame, a child of the **named** unit frame (`EllesmereUIUnitFrames_Player`, ...). Follows its visibility, fading and scale with no hooks | The name is gone: that ornament is not made; `/zodeui status` says so |
| Ornaments on party frames | The same, on the secure header's buttons (`ERFPartyHeaderUnitButton1` to `5`, `ERFPartySelfButton`). EUI makes all of them as it loads, so none appears in a fight | As above |
| Frames on cast bars | Our own frame, a child of the holder of `frame.Castbar` (read only) or of `ERB_CastBarFrame` | No frame on that cast bar |
| Fitting to a changed size | `OnSizeChanged` on **our** frame, which is anchored to EUI's | The fit waits until EUI's options close |
| Party low health | The button's `unit` attribute (read only) and the game's own health events | That light stays dark |
| The suite's wings and frames (Suite.lua) | Our own frames, children of named ones (`EABBar_MainBar`, `EllesmereUIDMFrame1`, `EllesmereUIRaidFrameContainer`, `Minimap`, `GameTooltip`). Where they are is read out of combat (`GetLeft` and so on) | That part is not drawn; `/zodeui status` names one that failed |
| A frame on the chat panel | The panel has no name: its place is worked out from `ChatFrame1` and EUI's margins and set on `UIParent`. Nothing is anchored to the chat window, which would taint it | The frame lies a little off; a setting moves its top |
| Nameplate styles, the size, the level and marks, and "Reapply look", live (Live.lua) | The same settings as the import, made on a copy from `ExportProfile`, handed to the public `EllesmereUI.ApplyProfileData` (the step EUI's import uses: it fills what the copy leaves out with EUI's defaults) and drawn with `RefreshAllAddons(true)`, as EUI's own profile switch. On trial until kept; undone from a copy taken before. Never the font, window skins or a module's style, which EUI takes only at a reload. EUI's spec overrides are put on again by the refresh: a setting they hold stays theirs, and is said | `ApplyProfileData` or `RefreshAllAddons` gone: the import with its reload, as before |
| Tuning, your own nameplate styles, snapshots, situations (Profile.lua, Plates.lua, Snapshots.lua, Situations.lua) | The same live path: a copy from `ExportProfile`, changed or saved in ZodUI's own SavedVariables, handed back to `ApplyProfileData` and drawn with `RefreshAllAddons(true)`. Situations switch with `SwitchProfile` (ns.SwitchTo) at a change of zone kind, never in combat. Never the font, Unlock Mode layout or window skins | Greyed: "needs an EllesmereUI that takes changes live" |
| A look's own profile made live (Profile.lua, MakeLookProfile) | The public `EllesmereUI.SaveCurrentAsProfile(name)` (copies the profile in use and switches to it, as EUI's own "save as"), then the look live; undone with `SwitchProfile` back and `DeleteProfile` | `SaveCurrentAsProfile` gone: the import with its reload, as before; `DeleteProfile` gone: the copy stays and is said |
| Live preview when a page first opens | `EllesmereUI:SetContentHeader`, as EUI's own pages do; `getHeaderBuilder` only serves a page shown again | The preview shows on the second visit only |
| Profile preset | Sets known keys (`healthBarTexture`, `borderTexture`, ...) in unit tables the profile already has | EUI ignores a key it doesn't know; the old profile is untouched |

## Not supported or fragile (not used)

| Approach | Why not |
|---|---|
| A theme or unit frame renderer API | There is none. `EUI_Appearance_Themes.lua` is EUI's own, with no registration |
| Replacing art inside a unit frame, EUI's portrait, power bar or the cast bar's own art | Only reachable through private fields (`ns`, `frame._x`) |
| Adding to EUI's built-in border list | `_builtinBorderTextures` is private; companion art (seams, rings) is for built-in styles only |
| Border gradients on our textures | Only for EUI's built-in styles (`gradientBackdrops`) |
| `RegisterBorderDefaults("unitframes", ...)` | Public, but it would **replace** EUI's own table |
| Writing `EllesmereUIDB` directly | Skips EUI's backup, migrations and reload handling |
| Hooking EUI functions or frame scripts | Forbidden by `PLUGINS_API.md`; EUI names the addon in a popup |
| Nameplates and each raid member's frame | Pooled or secure-header frames that can be made in combat; no stable names to rely on |

## An own unit frame module?

**Not justified.** The bars, borders and ornaments above give the Ashen Light look on EUI's frames. Own unit frames
would have to redo health with secret values, auras, cast bars, click-casting and vehicle swaps, for looks alone.
The one piece worth owning is the **portrait medallion**: a plain texture with a ring that needs nothing secure.
