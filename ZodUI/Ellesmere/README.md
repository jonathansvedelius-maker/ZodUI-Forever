# ZodUI Ellesmere Extension

The Ashen Light theme for EllesmereUI on WoW Forever. `/zodeui` opens the settings in EllesmereUI's panel;
`/zodeui on`, `off` and `status` work without it.

- Bar and border textures, in EllesmereUI's own texture lists
- 27 frame styles for the unit and party frames, 24 of them painted with a ring of their own: one for each class ("My class" picks yours on every character), the factions and more; a moving light; round portraits for player and target, and a crest you move in Unlock Mode
- A button that makes an Ashen Light copy of your EllesmereUI profile

What it may touch in EllesmereUI, and why: [docs/FEASIBILITY.md](docs/FEASIBILITY.md).
It lives in ZodUI's repo as `Ellesmere/` and is installed as the folder `ZodUI_Ellesmere`.

Tests: `node tools/run.js` (also checks the installed EllesmereUI; run it after an EUI update).
Textures: `python tools/textures.py`; the painted styles: `python tools/painted.py`.
