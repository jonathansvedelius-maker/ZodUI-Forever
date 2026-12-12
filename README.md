# ZodUI for WoW Forever

![A hooded adventurer follows a golden trail towards a castle](ZodUI/tools/art/banner.jpg)

**ZodUI** is a companion suite for WoW Forever in one window (`/zod`), sixty-one small modules each with its own switch: session and XP stats, loot log and rolls, gold, your characters, reputation turn-ins, a map search, a dungeon guide, the dungeons worth running for their quests, alerts and more. See [ZodUI/README.md](ZodUI/README.md).

### Six looks for EllesmereUI

An optional extra, **ZodUI_Ellesmere**: six looks for EllesmereUI's unit frames (`/zodeui`). Ashen Light has painted frames, portrait rings, effects and bar textures; Halo is soft and clean, with a dark round outline and thin lines; Signal is flat and numbers first, with no portraits, grey party and raid bars that turn red, and the missing health shown; Linear is quiet and near-black, with hairline edges and a status ring by each frame; Enamel is raised graphite tiles lit from the top; TWW is the flat green of The War Within, green bars on dark grey with gold on the frame under the mouse. ZodUI's own window follows the same look by default (Settings > General > Look). See [ZodUI/Ellesmere/README.md](ZodUI/Ellesmere/README.md).

![Ashen Light: ornate unit frames for EllesmereUI, with a frame for every class, effects and more painted styles](ZodUI/Ellesmere/docs/showcase.png)

![Halo: soft, clean unit frames for EllesmereUI, with a dark round outline, the party, the raid and the glows to choose](ZodUI/Ellesmere/docs/halo-showcase.png)

## Installera (svenska)

1. Gå till **[Releases](../../releases/latest)** och ladda ner `ZodUI-….zip`.
2. Packa upp den i `World of Warcraft\_forever_\Interface\AddOns\`.
   Du ska få mappen `AddOns\ZodUI`, alltså inte `AddOns\ZodUI-0.64.0\ZodUI`.
3. Installera de här addonen också:
   - **Rekommenderas:** ForeverDungeonJournal, för dungeon-kartorna och dungeon-uppdragen i ZodUI (`/zod dungeons`).
   - **Rekommenderas:** Questie med QuestieDB, som visar ZodUI:s questöverblick var uppdragen lämnas in och görs (`/zod quests`).
   - **Valfritt:** Forever Leveling BiS (ZodUI:s Hand-me-downs och uppgraderingar i Loot shout) och Codex Forever (Alt-klick på föremål).
   - **Valfritt:** `ZodUILoad-….zip` från samma release, om du vill se vilka addons som laddar långsammast (`/zod load`). Packa upp den bredvid ZodUI; mappen heter `!!!ZodUILoad` så att spelet laddar den först.
   - **Valfritt:** `ZodUI_Ellesmere-….zip` från samma release, om du använder EllesmereUI: sex utseenden för dina unit frames, de målade Ashen Light, mjuka Halo, platta Signal, stilla Linear, upphöjda Enamel och gröna TWW, med en egen EllesmereUI-profil för varje (`/zodeui`). ZodUI:s eget fönster följer med i samma utseende (Settings > General > Look). Se [ZodUI/Ellesmere/README.md](ZodUI/Ellesmere/README.md).
4. Starta spelet. Klicka på **AddOns** vid karaktärsvalet och kolla att allt är påslaget.
5. I spelet: `/zod` öppnar ZodUI.

**Uppdatera:** ta bort den gamla mappen `ZodUI` och packa upp den nya.

## Install (English)

Download `ZodUI-….zip` from **[Releases](../../releases/latest)** and unpack it into `World of Warcraft\_forever_\Interface\AddOns\`, so you get `AddOns\ZodUI`. ForeverDungeonJournal (dungeon maps and `/zod dungeons`) and Questie with QuestieDB (where your quests are, `/zod quests`) are recommended; Forever Leveling BiS and Codex Forever are optional. In the game: `/zod`. Optional: unpack `ZodUILoad-….zip` from the same release too (its folder is `!!!ZodUILoad`, so the game loads it first), and `/zod load` shows which addons load slowest. Also optional, for EllesmereUI users: `ZodUI_Ellesmere-….zip` gives your unit frames six looks, painted Ashen Light, soft Halo, flat Signal, quiet Linear, raised Enamel and green TWW, each with an EllesmereUI profile of its own (`/zodeui`), and ZodUI's own window follows the look (Settings > General > Look).

## Undead Route is retired

Undead Route, the leveling route that used to ship here, ends with ZodUI 0.77.0. Questie and the quest tracker already show where to go; what was its own (which dungeons are worth running, and where their quests start) is now `/zod dungeons` in ZodUI. You can delete `AddOns\UndeadRoute`.

## License

[MIT](LICENSE), for ZodUI's own code and art. World of Warcraft and its names, maps and game data belong to Blizzard Entertainment; ZodUI is a fan project and is not affiliated with Blizzard. EllesmereUI and the other addons named here have licenses of their own.
