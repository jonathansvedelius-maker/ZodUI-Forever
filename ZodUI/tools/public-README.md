# ZodUI and Undead Route for WoW Forever

![A hooded adventurer follows a golden trail towards a castle](ZodUI/tools/art/banner.jpg)

Two addons for WoW Forever:

- **ZodUI**: a companion suite in one window (`/zod`): session and XP stats, loot log and rolls, gold, your characters, a dungeon guide, alerts and more. See [ZodUI/README.md](ZodUI/README.md).
- **Undead Route**: a step-by-step 1-60 leveling route for every race and class (`/route`). See [UndeadRoute/README.md](UndeadRoute/README.md).

### Ashen Light for EllesmereUI

An optional extra, **ZodUI_Ellesmere**: painted frames, portrait rings, effects and bar textures for EllesmereUI's unit frames (`/zodeui`). See [ZodUI/Ellesmere/README.md](ZodUI/Ellesmere/README.md).

![Ashen Light: ornate unit frames for EllesmereUI, with a frame for every class, effects and more painted styles](ZodUI/Ellesmere/docs/showcase.png)

## Installera (svenska)

1. Gå till **[Releases](../../releases/latest)** och ladda ner `ZodUI-….zip` och `UndeadRoute-….zip`.
2. Packa upp båda i `World of Warcraft\_forever_\Interface\AddOns\`.
   Du ska få mapparna `AddOns\ZodUI` och `AddOns\UndeadRoute`, alltså inte `AddOns\ZodUI-0.64.0\ZodUI`.
3. Installera de här addonen också:
   - **Behövs för Undead Route:** [ForeverDB](https://www.curseforge.com/wow/addons/forever-db). Rutten läser sin uppdragslista ur den.
   - **Rekommenderas:** ForeverDungeonJournal, för dungeon-kartorna i ZodUI och dungeon-belöningarna i rutten.
   - **Valfritt:** Forever Leveling BiS (ZodUI:s Hand-me-downs och uppgraderingar i Loot shout) och Codex Forever (Alt-klick på föremål).
   - **Valfritt:** `ZodUILoad-….zip` från samma release, om du vill se vilka addons som laddar långsammast (`/zod load`). Packa upp den bredvid de andra; mappen heter `!!!ZodUILoad` så att spelet laddar den först.
   - **Valfritt:** `ZodUI_Ellesmere-….zip` från samma release, om du använder EllesmereUI: Ashen Light-ramar och porträtt på dina unit frames (`/zodeui`). Se [ZodUI/Ellesmere/README.md](ZodUI/Ellesmere/README.md).
4. Starta spelet. Klicka på **AddOns** vid karaktärsvalet och kolla att allt är påslaget.
5. I spelet: `/zod` öppnar ZodUI och `/route` öppnar rutten. `/route data` visar om uppdragslistan hittades.

**Uppdatera:** ta bort de gamla mapparna `ZodUI` och `UndeadRoute` och packa upp de nya.

## Install (English)

Download both zips from **[Releases](../../releases/latest)** and unpack them into `World of Warcraft\_forever_\Interface\AddOns\`, so you get `AddOns\ZodUI` and `AddOns\UndeadRoute`. Undead Route needs [ForeverDB](https://www.curseforge.com/wow/addons/forever-db); ForeverDungeonJournal is recommended; Forever Leveling BiS and Codex Forever are optional. In the game: `/zod`, `/route`, and `/route data` to check the quest list was found. Optional: unpack `ZodUILoad-….zip` from the same release too (its folder is `!!!ZodUILoad`, so the game loads it first), and `/zod load` shows which addons load slowest. Also optional, for EllesmereUI users: `ZodUI_Ellesmere-….zip` puts Ashen Light frames and portraits on your unit frames (`/zodeui`).

## Help the route

Undead Route records the quests you take as you play: no names, only side, race and class. Send your
`WTF\Account\<account>\SavedVariables\UndeadRoute.lua` to the author, and the next version will know those quests better.
