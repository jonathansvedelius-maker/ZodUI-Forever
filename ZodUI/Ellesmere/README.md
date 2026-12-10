# ZodUI Ellesmere Extension

![Ashen Light: ornate unit frames for EllesmereUI, with a frame for every class, effects and more painted styles](docs/showcase.png)

![Halo: soft, clean unit frames for EllesmereUI, with a dark round outline, the party, the raid and the glows to choose](docs/halo-showcase.png)

The Ashen Light and Halo looks for EllesmereUI on WoW Forever. `/zodeui` opens the settings in EllesmereUI's panel;
`/zodeui on`, `off` and `status` work without it.

- Bar and border textures, in EllesmereUI's own texture lists
- 48 frame styles for the unit and party frames, 45 of them painted with a ring of their own, in a full and a slim edition: one for each class ("My class" picks yours on every character), the factions, twenty heroes and more; a moving light; round portraits for player and target
- A style for each frame, if you like: your class on yourself, red on enemies. Frames on the cast bars too, and all of it follows when you resize your frames
- Effects that tell you something: low health (the party's too), low mana, a target nearly dead, aggro, combat, resting, elites, death and a new level. Combat and aggro light up only in a group, unless you turn off Calm while solo. `/zodeui effects` shows them all
- The suite: painted metal round the rest of the screen, in five themes (Ashen Throne, Moonwell, Gravebound, Sunforged, Scarlet Hex) with gems in your class colour. Wings beside the action bars (or a thin frame: Slim action bars), frames on the minimap, the chat, the damage meters, the raid and the tooltips, caps on the cast bars
- A second look, Halo: soft and clean. The frames get EllesmereUI's own dark outline with round corners (from the Halo profile, below) and no metal; the portraits sit in a thin ring and the suite is in thin lines with bare corners (no gems), both in the same soft dark, and so are ZodUI's own panels when ZodUI is there. A line that glows in your class colour (or by who it is) is there to choose under Ornaments. Choose it under Ornaments, Look, or Presets, Halo; Ashen Light is a click back
- Seamless swapping: `/zodeui look` switches between the looks (`/zodeui halo`, `/zodeui ashen`), and each comes back as you left it. Every EllesmereUI profile keeps its own look and styles, and they follow when EllesmereUI switches profile, by hand or for a spec
- A profile of its own for each look (Presets, EllesmereUI profiles): the first click makes it from the profile in use, and EllesmereUI asks you to confirm the import; after that the click switches to it. The Halo profile is soft all over: a dark outline with EllesmereUI's own round corners on the unit frames, their auras, the nameplates and the raid and party frames, and Halo Smooth on every bar. The same dark outline goes round the action buttons, the cooldown icons and the cast bar where they had EllesmereUI's light grey (a border you coloured yourself keeps its colour), and the cast bar gets one gold fill with the spell and time on the bar, as the game's. Each look's profile puts its own bar on every bar, Ashen Glass for Ashen Light (resource, cast, GCD, swing, XP, reputation, data and meter bars too). No profile is ever written over: a taken name gets a number ("Halo 2"). "Update the profile's look" makes one we made again from itself, with the look's latest borders and corners; the rest of it stays as you left it
- ZodUI's own window, cards and buttons in the same look: ZodUI 0.87.0 or later is told which look is on, and with its Settings > General > Look on "Follow EllesmereUI's look" (the default) it offers a /reload to wear it
- A button that makes a ZodUI Suite copy of your EllesmereUI profile, with room for the metal: bars, chat, minimap and meters come in from the screen's edge, and texts off the borders. The profile you have is not changed
- A button that makes an Ashen Light copy of your EllesmereUI profile

What it may touch in EllesmereUI, and why: [docs/FEASIBILITY.md](docs/FEASIBILITY.md).
It lives in ZodUI's repo as `Ellesmere/` and is installed as the folder `ZodUI_Ellesmere`.

Tests: `node tools/run.js` (also checks the installed EllesmereUI; run it after an EUI update).
Textures: `python tools/textures.py`; the painted styles: `python tools/painted.py` and `python tools/rings.py`; the bars: `python tools/bars.py`; the effects' light: `python tools/effects.py`; the suite: `python tools/suite.py` (needs scipy too); Halo's lines and ring: `python tools/halo.py`.
