# Undead Route

A step-by-step 1-60 leveling route for WoW Forever, for every race and class of both factions. Type `/route`.

It says where to level now and what to do there: the quests of each hub in a walking order, the hand-ins in the order
you pass their givers, your class quests, and which dungeons are worth running for their quests and blue rewards.
An arrow on screen points at the next step, a small tracker lists the next few, and the minimap button opens it all.

## Addons it needs

Undead Route ships no quest data of other addons. At login it builds its quest list from the ones you have installed:

| Addon | Needed for |
|---|---|
| [ForeverDB](https://www.curseforge.com/wow/addons/forever-db) | The quest list itself: every quest, its giver, where it is handed in, who can take it |
| ForeverDungeonJournal (recommended) | Dungeon quest rewards, and the objectives of class quest chains |
| ZodUI (optional) | Its look, and its record of quests you handed in |

Without ForeverDB the route still names the zones and hubs, and says at login which addons are missing.
`/route data` lists them, each marked on or missing.

Building the list takes a few seconds, so it is kept between logins (in your own saved variables, on your computer
only) and built again only when ForeverDB, ForeverDungeonJournal, Undead Route or the route's maps change. With a
kept list ForeverDB is not loaded at all, which saves its loading time and memory. `/route rebuild` forgets the
kept list; the next `/reload` builds it again.

## The quest recorder

As you play, Undead Route records what the game shows of each quest you take: who gives it and where, its rewards and
XP, where its objectives move on, and who takes it in. These recordings are laid over the quest list, and a quest the
list lacks is added. They are kept for your whole account, in
`WTF\Account\<account>\SavedVariables\UndeadRoute.lua`, and hold no names, only side, race and class.
`/route record` says what is kept; `/route record off` pauses it.

To share them: send that file to whoever builds the addon, who puts it in `recordings/` and runs
`node tools/record.js`; the next version ships them in `Recorded.lua`.

## Commands

`/route` opens the route. `/route tracker`, `/route minimap` and `/route arrow` show or hide the tracker, the minimap
button and the arrow. `/route record` and `/route data` are above. `/route motion` turns the animations off or on. `/route help` lists the rest.

## Development

The addon's own code is loaded in this order: `Motion.lua` (how windows and rows animate), `Route.lua` (the stage
list and the route's logic, no frames), `Window.lua` (the window, the tracker, the arrow), `Guide.lua` (the
step-by-step guide) and `Core.lua` (reminders, the minimap button, events and `/route`). They share no locals: the
later ones take what they use from `ns.I` and `ns.Motion`. `Motion.lua` is the same file as ZodUI's
`Core/Motion.lua`; ZodUI's `tools/run.js` fails when the two differ.

`node tools/run.js .` runs the tests against a stub of the WoW API. They use `Generated.lua`, a local copy of the quest
list built by `node tools/lua.js tools/gen.lua "<WoW>/_forever_/Interface/AddOns" Generated.lua` from the addons
installed on that machine (ForeverDB is needed, the others are read when they are there); it is never shipped or
committed. The test of the ForeverDB reader uses real rows copied into `tools/foreverdb-sample.lua`.
`node tools/icon.js` draws the arrow; `tools/icons.py` in the ZodUI repo makes the icon.
