# ZodUI

A companion suite for WoW Forever. One window, opened with `/zod`, and sixty-two small modules behind it. Each module has its own switch and settings under **Settings**.

ZodUI leaves action bars, unit frames, bags and nameplates to the addons that already do them. It covers what you check and do between fights while leveling.

![ZodUI's window: Home with a card for every module, in Ashen Light, and the same window in Halo, Enamel and TWW](docs/zodui-showcase.png)

## Addons it needs

ZodUI runs on its own. Two parts need another addon and do nothing without it; two more get better with one. The module's settings and **Settings > General** say whether each one is installed:

| Addon | Needed for |
|---|---|
| Forever Leveling BiS (better with) | Leveling stat weights by class and level for Hand-me-downs and Loot shout's upgrades. Without it: NaowhForever BiS's weights, simulated on Forever; without both, ZodUI's own, worked out from how the game turns stats into damage (`Core/Weights.lua`). |
| ForeverDungeonJournal | The Dungeon guide's maps of Forever's dungeons and of those the game has no map for (Zul'Farrak, Sunken Temple and more). The game's own maps need nothing. |
| Codex Forever | Alt-click on an item opens it in Codex, and the search ends with a Codex line |

## Modules

| Module | What it does | Starts |
| --- | --- | --- |
| Session | XP per hour, time to the next level, quests and deaths this session, and a log of how long every level took | on |
| History | A diary with one line per day played: time, XP, quests, levels, gold and deaths, and a chart of the last two weeks | on |
| Loot | What you looted this session and what a merchant pays for it | on |
| Loot rolls | The game's Need / Greed boxes as one stack of cards: every open roll, a timer, your buttons, and everyone's pick and roll in their class colours; marks an upgrade for you, and names the ZodUI player in your group it helps most; the winner stays a moment and the Rolls page keeps them all. `/zod rolls test` | on (off next to HolyRollForever) |
| Gathering | Every vein, herb and skin you gather: what it gave, where and when, what today's is worth (Auctionator's price when it has one, else a merchant's) and how much an hour; a click sets a waypoint. `/zod gather` | on |
| Dungeon runs | Times every dungeon and raid visit and keeps its XP, gold and deaths; back in within five minutes continues the run; remembers who you ran with (tooltips, invites, whispers, `/zod runs note`) | on |
| Gold | Gold per character, a day-by-day ledger, and where the gold came from: loot, quests, merchants, mail and more | on |
| Characters | Level, zone, rested XP and when it is full, gold, professions, profession cooldowns (with a notice when one becomes ready while you play), hearthstone and lockouts of every character | on |
| Items | What every character carries and has in the bank, in one searchable list; the bank is read when you open it | on |
| To do | A list to tick off, one per character and one shared | on |
| Reminders | "In 20 minutes: check the auction"; shared by all characters, and said at login when it came due while you were away | on |
| Goals | How many of an item you want to collect, or how much gold to save up, with progress on Home and a message when you get there | on |
| Vendor | Sells grey items and repairs when you open a merchant, from the guild bank when it may; Shift skips it | on (off next to NaowhForever_QoL or EllesmereUIQoL) |
| Info bar | What the EllesmereUI and Naowh bars leave out: XP per hour, gold this session, quest count, open to-dos, the next reminder, new mail, speed | on |
| Tooltips | How many of an item you and your other characters have, what Vendor will sell, item level, your goal for it, whom a unit targets | on |
| Chat | Your name in gold, a sound when your name is said, words to watch for | on |
| Alerts | Bags nearly full, ammunition running low, rested XP gone, trainer and talent reminders on level-up | on |
| Reputation | Standing and progress with every faction, and what you gained since login | on |
| Turn-ins | Reputation turn-ins (Argent Dawn, Cenarion Circle, Thorium Brotherhood, Timbermaw Hold, Morrowgrain): how many of each you have in bags, bank and on your other characters, and how many turn-ins that makes. Counts with Items | on |
| Invites and duels | Declines duels, joins groups of friends and guild members, can take resurrections and summons | off |
| Away timer | Counts how long you are away, and says it when you are back | on |
| Mail | A Take all button on the mailbox; letters that ask for payment are left alone. Sending, an empty subject is filled with what you attach | on |
| Kills | The creatures that gave you XP, by name, today and in all | on |
| Deaths | When and where you died, and at what level; the spirit healer's cost and your corpse's distance; on Hardcore, the deaths the game announces | on |
| Zones | Time spent in each zone, the first visit, the levels gained there | on |
| Quests done | Every quest you hand in, with its XP and gold | on |
| Chat board | What the public channels sell, buy, offer and look for, on one page by kind and searchable, keeping service ads for two weeks; a click whispers the author. `/zod board`, `/zod board crusader` | on |
| Group match | A notice when a group needs your role for a dungeon at your level. `/zod groups test` | on |
| Recap | Each new week, last week in numbers; coming back after an hour, where you stopped and what waits. `/zod recap` | on |
| Hand-me-downs | A Bind on Equip item that is no upgrade for you but is one for another of your characters is said, and named again at the mailbox (with Forever Leveling BiS). `/zod handouts` | on |
| Milestones | Small achievements of your own from what ZodUI keeps: levels, quests, dungeons, finds, gold, zones, levels without dying. `/zod milestones` | on |
| Guild leaderboard | This week's levels, quests, dungeons and purple finds of everyone in your guild who runs ZodUI. `/zod top` | on |
| Quest overview | Your quest log as a plan on the screen: how many quests are ready and where to hand them in, and where to do the rest, in a short walking order from where you stand. A click sets a waypoint. Places come from QuestieDB, else the game's own map. Above the plan, Next steps: the zone with the most quests left at your level (with QuestieDB), weighed by how fast you level there, the dungeon to run now (with ForeverDungeonJournal) and your next class quest; built from open sources, weighed against each other and tuned to our own taste. `/zod quests`, `/zod quests panel`, `/zod route off` | on |
| Map search | Search the map for a place, a service (`@bank`, `@trainer mage`, `@inn`, `@flight`, `@vendor`, `@repair`, `@auction`), an NPC, a quest in your log, or coordinates (`42 65`, `Elwynn 42 65`), nearest first; a click sets a waypoint. NPCs and services need QuestieDB. `/zod map <what>` | on |
| Dungeon quests | The dungeons worth running at your level for the quests you have left there, the ones with blue rewards first, and where each quest starts; it says so when you stand in a zone where one starts. Reads ForeverDungeonJournal's quest lists. Also a panel on the screen; a click on a quest sets a waypoint. `/zod dungeons`, `/zod dungeons sfk`, `/zod dungeons panel` | on |
| Dungeon prep | Entering a dungeon lists your quests for it, and with others in your group who run ZodUI, which they have too and which of theirs you lack. `/zod prep`, `/zod prep share` | on |
| Group quests | Out in the world, with others in your group who run ZodUI: the quests you share and how far each of you is, the ones you can share with those who lack them, and the ones they have that you lack. `/zod groupquests`, `/zod groupquests share` | on |
| Travel | Your hearthstone and when it is ready, and the portals mages offer in chat right now. `/zod travel`, `/zod travel uc` | on |
| Loot rules | `/zod rules` says your group's loot rules in its chat; a Need on a Bind on Equip item against them is told to you and kept, and grouping with that player again reminds you. `/zod rules log` | on |
| Group listings | The Group Finder only shows your own layer: `/zod lfg sfk tank heal` lists your group, or you, on every layer for 15 minutes over a hidden chat channel, and other ZodUI players see it on the Chat board and in Group match. `/zod lfg`, `/zod lfg stop` | on |
| Dungeon guide | The game hides where you stand inside a dungeon, so this shows the dungeon's own map with the route drawn on: entrance, then each boss in turn. It turns to your floor, moves on when a boss dies, and marks about where you are from the room and your last kill. Draw mode fixes the line; Share/Take pass it on as one line of text. Every classic dungeon and Forever's own, 35 guides; wings of one instance (Scarlet Monastery, Dire Maul, Stratholme, Blackrock Spire) are told apart by map, room, boss kill or a button. Maps the client lacks come from ForeverDungeonJournal when it is on. `/zod guide`, `/zod guide sfk`, `/zod guide rfk`, `/zod guide gy` (lib, arm, cath), `/zod guide draw`, `/zod guide export` | on |
| Healer mode | Joining a group as its healer puts on your healing equipment set (the game's own sets), and leaving the group puts back what you wore; swaps asked for in combat wait for it to end. `/zod healer set <name>`, `/zod heal` | on |
| Seal reminder | For paladins: "No seal!" on the screen while you have none up, in a fight or with an enemy targeted. `/zod seal test` | on |
| Buff back | When another player gives you a class buff, a button (or a key) gives them your own buff back: paladins, priests, mages and druids. Strangers are only named with friendly nameplates on. `/zod buffback test` | on |
| Quest items | Vendor never sells an item a quest in your log asks for; the tooltip names the quest | on |
| Break reminder | A nudge after a while of play without a pause | off |
| Skill-ups | Today's skill points on Home; weapon skills far under the most your level allows, and a notice when you pick up such a weapon | on |
| Screenshots | Purple loot, a first visit to a zone, a new standing | off |
| Guild loans | Who you lent gold to and who you owe; shared with guild members who run ZodUI, who agree to each loan and to it being paid back. `/zod loans` | on |
| Pet coach | For hunters: mood, loyalty, food, training points and XP on Home; notices; a key that feeds the pet; your stabled pets and which foods each eats (tooltips, `/zod pet`) | on |
| Guild crafters | Who in your guild knows a recipe, online first: `/zod crafters` and a shift-clicked recipe; ZodUI in the guild answers with their characters who know it, alts too | on |
| Loot shout | Says your purple and better loot in guild chat with its link, once you choose it on the Welcome page; also green or blue upgrades for you if you switch that on. At most one line a minute. `/zod shout test` | on |
| Raid planner | Calendar events for two weeks with a notice before each; who of your characters is saved or free for each dungeon and raid; who to ask along from the people you ran with; who came to your raids and what was won. `/zod raids` | on |
| Leveling coach | XP per played hour; when you reach the next level, your level goal and 60; your best zones; when each character is fully rested; the level your quest log takes you to. `/zod coach` | on |
| Story | Your character's life day by day: levels, first visits, dungeons and who came along, deaths, good finds, new standings. `/zod story`, `/zod story export` | on |
| Guild network | ZodUI in your guild talks to each other: rares and world bosses someone sees in your zone (`/zod guild rares`, `/zod guild way`), who else has a quest (`/zod guild quest`), who runs ZodUI (`/zod guild`) | on |
| Game settings | A few of the game's own settings, put back when unticked | off |
| Object glow | A pillar of light on quest objects (gold) and chests (blue) near you, so you don't walk past them; the game shows one object at a time. With NaowhForever_QoL's Glimmer on, it leaves the game's settings and what Glimmer lights up to Glimmer. `/zod spotter test` | off |
| Rest stop | Logging out outside an inn or a city is said while the game counts down, with a click that cancels it; eating or drinking, a notice and a sound the moment you are full | on |
| Reagents | Says when you run low on the reagents your class's spells use (Ankh, Soul Shards, runes, Rebirth seeds, powders, candles, symbols), from the level each spell is learned, and names them on Home. `/zod reagents`, `/zod reagents skip <name>` | on |
| Quest cleanup | The grey and failed quests in your log and the quest items no quest needs any more, on one page; a click gives one up or destroys it, after a question. Says when the log is nearly full. `/zod cleanup` | on |

A module starts switched off when an installed addon already does its job: the Info bar and Invites next to NaowhForever_QoL, and Vendor next to NaowhForever_QoL or EllesmereUIQoL. Settings says so on that module's page, and you can switch it on anyway. The two item-count lines in tooltips start unticked next to NaowhForever_QoL for the same reason.

## Look and sharing

Under **Settings > General**: an accent colour (gold, your class colour or one of five others), the Look (Ashen Light, with gold frames, Halo, a dark outline with round corners on flat dark grey, Enamel, raised graphite lit from above with an electric blue accent, or TWW, flat and square with one hairline edge; by default it follows ZodUI_Ellesmere's look, and a new one shows after /reload, which ZodUI offers), the window's size, whether the window closes when a fight starts, whether windows, rows and numbers animate (Animations), and whether alerts show as ZodUI's own notices or as the game's red error text, and whether they are read aloud with the game's text to speech. The search box above the module list finds a setting by any word in its name.

The search box in the title bar (or `/zod find linen`) looks through everything at once: pages, settings, items, to-dos, reminders, goals and characters. Click a result to go there.

## Widgets on the screen

![ZodUI's widgets on the screen: to-dos, reminders, goals, session, the quest plan with Next steps, dungeons worth running, gold, characters and the leveling coach](docs/widgets-showcase.png)

What a module knows can sit on the screen itself, so you do not have to open the window for it. To do, Reminders and Goals start there, one under the other down the left, and show only while they have something to say:

- **To do**: your open to-dos; a click ticks one off.
- **Reminders**: each one counting down, with a bar for how far along the wait is; a click removes one that rang.
- **Goals**: a bar for each goal.
- **Session**, **Next up**, **Bags and gear**, and one for every module that has a card on Home (Gold, Characters, Reputation, Loot, Dungeon runs and the rest).

Each widget has its own edit mode: right-click it. It gets a gold frame to drag it by (the mouse wheel sizes it) and a panel with its size, width, lines, text size, background, title bar, border, what it does in a fight (stays, fades or hides), which way it grows, and the settings only it has. `/zod edit` does this for every widget at once, with a list to put widgets on the screen or take them off; the **Widgets** page does the same from the window. Shift-drag a widget's title to move it without edit mode.

`/zod widgets goals on` and `/zod widgets goals off` switch one from chat, `/zod widgets list` names them, and `/zod todo buy arrows` adds a to-do without opening the window.

`/zod unlock` shows a gold box for each ZodUI frame that sits on the screen by itself (the notices, the info bar). Drag the boxes where you want them, then `/zod lock`. `/zod reset` puts everything back.

`/zod export` gives all your settings as one line of text to keep or pass on, and `/zod import` takes such a line. Only settings travel, never gold, notes or anything about a character.

## Commands

Every command below is also a button on the Commands page (`/zod commands`, under ZodUI in the window's list), so none of them needs typing.

| Command | |
| --- | --- |
| `/zod` | Open or close the window |
| `/zod session`, `history`, `loot`, `rolls`, `runs`, `gold`, `alts`, `items`, `rep`, `notes`, `remind`, `goals`, `settings` | Open that page |
| `/zod <module> on` or `off` | Switch a module, for example `/zod databar on` |
| `/zod remind 20 check the auction` | A reminder in 20 minutes |
| `/zod export`, `/zod import` | Your settings as text, and taking over such a text |
| `/zod find <text>` | Search pages, settings and what the modules hold |
| `/zod unlock`, `/zod lock` | Drag the notices, the info bar and the loot rolls into place |
| `/zod edit`, `/zod edit goals` | Edit the widgets on the screen: all of them, or one |
| `/zod widgets`, `/zod widgets goals on` | Choose which widgets are on the screen |
| `/zod todo buy arrows` | Add a to-do from chat; `/zod todo daily ...`, `/zod todo weekly ...` |
| `/zod remind 21:30 raid` | A reminder for a time of day |
| `/zod remind every 30 stretch` | A reminder that repeats |
| `/zod remind snooze` | Ten more minutes for the reminders that rang |
| `/zod remind login check the mail` | A reminder for the next time you log in |
| `/zod remind list`, `/zod remind clear` | List the reminders, remove the ones that rang |
| `/zod goals 60 linen cloth` | Add a goal; `/zod goals level 30` or `/zod goals gold 100` |
| `/zod rolls test` | Two sample loot rolls; `/zod rolls clear` forgets the kept ones |
| `/zod vendor sell <item>`, `keep`, `forget`, `list` | Items Vendor always sells, or never sells |
| `/zod chat watch sfk` | Watch for a word in say, yell and the channels; also `unwatch`, `whispers`, `mentions` |
| `/zod report` | Today in chat; `/zod report party` or `guild` says it there |
| `/zod played` | Time played on all characters |
| `/zod commands` | Every command as buttons, with fields for names and shift-clicked items |
| `/zod safe`, `/zod safe off` | Every module off to find a problem, and back |
| `/zod reload` | Reload the interface |
| `/zod where` | Where you stand; `/zod where party` or `/zod where guild` says it there |
| `/zod setup` | Every module's switch on one page |
| `/zod news` | What each version added |
| `/zod test` | Show a sample notice |
| `/zod notices` | The last notices again |
| `/zod version` | The version and how many modules are on |
| `/zod rem`, `/zod his` ... | A page opens from the first three letters of its name |
| `/zod modules` | List the modules and whether they are on |
| `/zod errors` | What failed since login; `/zod errors clear` forgets it |
| `/zod perf` | What ZodUI itself costs while you play, by module and event: `/zod perf start`, `/zod perf`, `/zod perf stop` |
| `/zod load` | Which addons take longest to load, slowest first, with the average over the last five loads; `/zod load all` lists every one; `/zod load login` what each addon then costs from login until ten seconds in the world. Needs the companion addon `!!!ZodUILoad` (in `LoadTimer/`), which loads before all others |
| `/zod reset` | Put the windows back where they started |

The minimap button opens the window (right-click: Settings). ZodUI is also in the addon compartment, and under Options > Keybindings > ZodUI you can bind keys to open it, to search, to open the to-do list, to unlock the frames and to edit the widgets.

## Development

The addon runs outside the game in two ways. Both can use the Lua VM that `npm ci` in `tools` installs.

**Tests.** `node tools/run.js` loads the files the `.toc` lists against a stub of the WoW API and runs every test; `node Ellesmere/tools/run.js` does the same for ZodUI_Ellesmere. `tools/publish.ps1` runs both and publishes nothing when one fails.

- `tools/test.lua` plays through one session from top to bottom, each part on top of the last.
- Each file in `tools/tests` starts ZodUI afresh as often as it likes (`login()`, in `_world.lua`), so it can be run alone: `node tools/run.js kept`. New tests go there. `kept.lua` guards the saved data: any list ZodUI trims needs a check that the newest stays.
- The stub is strict: a widget has only the methods and scripts its kind has in the game, and an event or global nobody knows fails the run. If the game does have it, add it to `EVENTS` or `W.absent` in `tools/stub.lua`.
- With [LuaJIT](https://luajit.org) on the PATH, or its path in `LUAJIT`, the tests run there in seconds; without it they run in the VM from npm, in a minute or two.

**Dungeon guide routes.** The guide's lines follow the corridors because `tools/trace_routes.py` traced them on ForeverDungeonJournal's copies of the dungeon maps (the same pictures the guide shows): the map's sharpest edges are its walls, what reaches the picture's border without crossing one is the parchment outside, and the way between two steps is the cheapest one inside, kept to the middle of the corridors. It writes `ns.GUIDE_TRACED` at the end of `Modules/GuideData.lua` and a picture of every floor with its lines to look over. After changing a route: `node tools/dumpguides.js > guides.json`, then `python -I tools/trace_routes.py guides.json "<WoW>/_forever_/Interface/AddOns/ForeverDungeonJournal/Media" <folder for the pictures>` (needs Pillow, numpy, scipy and scikit-image).

**Secret values.** From `tools`, `npm run taintlint` checks ZodUI, ZodUI_Ellesmere and LoadTimer with [taintlint](https://github.com/bettogamer/taintlint) for uses of secret values (arithmetic, comparisons or table keys on values the game may hide) against the WoW Forever API. It follows values only inside one function, so a value passed on through `ns.*` helpers is not checked. A finding judged safe gets a `-- taintlint: allow SVxxx (reason)` comment on its line.

**Benchmark.** `node tools/run.js --bench` times the hot paths (a frame, a trade chat line, loot, bags, XP, tooltips, the open window) and profiles them by module and event with the same profiler as `/zod perf`. The VM is far slower than the game's Lua, so the numbers compare one version with another, not with the game.

**Deploy and release.** `tools/deploy.cmd` (or `deploy.ps1`) copies ZodUI and its companions into the game, `tools/release.ps1` zips them, and `tools/publish.ps1` publishes them to the public repo `ZodUI-Forever` with a clean history and a release; `tools/public-README.md` is that repo's README.

**Preview.** From `tools`, `node preview/server.js` draws the window in a browser at http://localhost:8378 with a made-up character (`tools/preview-env.lua`).

Neither replaces a look in the game: the stub is my reading of the API, not the client's.

### Adding a module

A module is one file in `Modules/`, listed in the `.toc`:

```lua
local ADDON, ns = ...

local M = ns:NewModule("example", {
    title = "Example",
    desc = "One sentence for the Settings page.",
    defaults = { enabled = true, loud = false },
    options = { { type = "check", key = "loud", label = "Be loud" } },
})

function M:OnEnable() end           -- at login when on, and when switched on
M:On("PLAYER_LEVEL_UP", function(self, event, level) end)  -- only runs while the module is on
function M:Card() return { title = "Example", lines = { { "Left", "Right" } } } end  -- a card on Home
```

`ns.AddPage` adds a page to the window; `Core/Window.lua` lists the option types. Handlers run guarded, so a module that fails is reported by `/zod errors` and the others keep working.

## For addon authors: plugging into ZodUI

Another addon can add a module, a page, a Home card, Next up lines, search results, commands and movable frames to ZodUI, and build its frames with ZodUI's look. Everything for that is on `ZodUI.api`; `Core/API.lua` lists it with an example. Check `ZodUI.api.level` (now 1) before using it.

## Left to EllesmereUI and NaowhForever

Since 0.28.0 ZodUI no longer does what those suites already do: a fight timer and quest automation (NaowhForever_QoL), map coordinates and `/way` (EllesmereUI), clickable web addresses in chat (EllesmereUIChat), level, gold, bags, durability, hearthstone, zone, coordinates, frame rate and the clock on a bar (EllesmereUI DataBars), item and spell ids in tooltips (Naowh Global Copy), and the worn-gear warning (Naowh Durability).
