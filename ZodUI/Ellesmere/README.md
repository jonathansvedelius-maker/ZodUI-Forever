# ZodUI Ellesmere Extension

![Ashen Light: ornate unit frames for EllesmereUI, with a frame for every class, effects and more painted styles](docs/showcase.png)

The Ashen Light theme for EllesmereUI on WoW Forever. `/zodeui` opens the settings in EllesmereUI's panel;
`/zodeui on`, `off` and `status` work without it.

- Bar and border textures, in EllesmereUI's own texture lists
- 27 frame styles for the unit and party frames, 24 of them painted with a ring of their own, in a full and a slim edition: one for each class ("My class" picks yours on every character), the factions and more; a moving light; round portraits for player and target
- A style for each frame, if you like: your class on yourself, red on enemies. Frames on the cast bars too, and all of it follows when you resize your frames
- Effects that tell you something: low health (the party's too), low mana, a target nearly dead, aggro, combat, resting, elites, death and a new level. Combat and aggro light up only in a group, unless you turn off Calm while solo. `/zodeui effects` shows them all
- A button that makes an Ashen Light copy of your EllesmereUI profile

What it may touch in EllesmereUI, and why: [docs/FEASIBILITY.md](docs/FEASIBILITY.md).
It lives in ZodUI's repo as `Ellesmere/` and is installed as the folder `ZodUI_Ellesmere`.

Tests: `node tools/run.js` (also checks the installed EllesmereUI; run it after an EUI update).
Textures: `python tools/textures.py`; the painted styles: `python tools/painted.py`; the bars: `python tools/bars.py`; the effects' light: `python tools/effects.py`.
