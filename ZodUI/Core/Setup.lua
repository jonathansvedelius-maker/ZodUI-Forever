local ADDON, ns = ...
local T = ns.T

-- Two pages that are about ZodUI itself.
--   Modules: every module with its switch on one page, for picking what runs.
--   What's new: what each version added. Not in the list on the left; the
--   button in the title bar and /zod news open it.

local ROW = 26

ns.AddPage({
    key = "setup", title = "Modules", order = 99, group = "ZodUI",
    Build = function(page, f)
        local w = ns.PAGE_W
        local intro = T.Text(f, "GameFontHighlightSmall", T.DIM)
        intro:SetPoint("TOPLEFT", 0, -4)
        intro:SetWidth(w)
        intro:SetText("Tick what you want ZodUI to do. Each module has more under Settings.")
        local commands = T.Button(f, "All commands", 120, function() ns.Show("commands") end)
        commands:SetPoint("TOPRIGHT", 0, 0)
        local panel = T.Panel(f, T.PANEL)
        panel:SetPoint("TOPLEFT", 0, -26)
        panel:SetSize(w, ns.PAGE_H - 26)
        local scroll, child = T.Scroll(panel)
        scroll:SetPoint("TOPLEFT", 1, -4)
        scroll:SetSize(w - 2, ns.PAGE_H - 34)
        child:SetSize(w - 2, #ns.order * ROW)
        page.checks, page.descs = {}, {}
        for i, m in ipairs(ns.order) do
            local check = T.Check(child, m.title, 180, function(on)
                if on then m:Enable() else m:Disable() end
                page:Refresh()
            end)
            check:SetPoint("TOPLEFT", 10, -(i - 1) * ROW - 3)
            page.checks[m.key] = check
            local desc = T.Text(child, "GameFontHighlightSmall", T.MUTED)
            desc:SetPoint("TOPLEFT", 200, -(i - 1) * ROW - 6)
            desc:SetWidth(w - 214)
            desc:SetHeight(14)
            desc:SetWordWrap(false)
            page.descs[m.key] = desc
        end
    end,
    Refresh = function(page)
        for _, m in ipairs(ns.order) do
            page.checks[m.key]:SetChecked(m.enabled)
            -- One line has room for the first sentence; pointing at the module shows all of it.
            local desc = m.desc or ""
            local first = desc:match("^(.-%.)%s") or desc
            page.checks[m.key].tip = desc ~= "" and desc or nil
            local text = (m.plugin and ("|cff999999From " .. m.plugin .. ".|r ") or "") .. first
            if m.db.conflict and not m.enabled then text = T.Paint(m.db.conflict .. " does this too. ", T.DIM) .. text end
            for _, addon in ipairs(m.needs or {}) do
                if m.needsAll and not ns.AddOnLoaded(addon) then
                    text = T.Paint("Needs " .. ns.NEEDS[addon].name .. ". ", T.RED) .. text
                end
            end
            if m.enabled and m.unsupported then text = T.Paint("Does nothing on this game client. ", T.RED) .. text end
            page.descs[m.key]:SetText(text)
        end
    end,
})

-- Newest first. One line per thing a player would notice.
ns.NEWS = {
    { "0.96.0", {
        "A new install acts for nobody until told to: selling grey items, repairing, saying loot in guild chat and keeping your group role are yours to switch on, on the Welcome page (/zod welcome). Nothing you have now changes.",
        "The list on the left is shorter: History and Loot hold their logs, and open them when you are there. Settings stays in sight at the foot, and a gear in the title bar opens the settings of the page you are on.",
        "Click a notice to go where it points: a finished quest to its hand-in, a rare to a waypoint, the rest to their page. Right-click only puts it away. Notices that can wait are held until a fight is over (Settings > General > Notices).",
        "Removed a to-do, the reminders that rang, a dungeon run or the goals you reached by mistake? The notice puts them back. A loan is marked paid only after a second click.",
        "Dungeon quests has a page: every dungeon at your level with the quests you have left, where to pick each up and the blue rewards. Click a quest for a waypoint.",
        "Pages that show a list in two ways have both as tabs at the top right, and settings with several choices open a list to pick from.",
        "Enamel has its electric blue as accent and TWW its orange, unless you chose a colour of your own, and grey text is easier to read in both.",
        "What's new shows the latest versions first, with a button for the rest. /zod modules opens the switches, and a mistyped command suggests the right one.",
        "Players who share a first name are told apart by surname or realm, in the guild network, companions, lockouts, recipes and rested XP.",
        "Dungeon runs: a reset copy of a dungeon is a run of its own, and a short look inside is no longer your fastest.",
        "Guild loans: nothing gets lost while the other one is offline, and agreeing to a loan is no longer taken for agreeing it is paid back.",
        "Auto-sell sells only what it listed, and guild repair and Take all say what really happened.",
        "Weekly to-dos stay ticked over New Year, and this week and last week are right when the clocks change.",
        "Levels without dying count from where ZodUI knows your deaths. Milestones you have stay.",
        "Gold mailed between your own characters is neither earned nor spent, and this session's gold survives a /reload.",
        "ZodUI does less work in the background, above all in busy chat and when you gain a level.",
        "Restart the game to get the new icons (a /reload is not enough for new files).",
    } },
    { "0.95.1", {
        "The Quests panel updates faster with QuestieDB. When only a kill or item count changes, it keeps the route and shows the new count. As you move, it remembers which quests share a camp.",
    } },
    { "0.95.0", {
        "Next steps at the top of the Quests panel: the zone with the most quests left at your level (with QuestieDB), weighed by how fast you level there; the dungeon to run now; and your next class quest. A click on the zone opens the map. Built from open sources, weighed against each other and tuned to our own taste. The panel's right-click menu switches it off, and /zod route off turns it off altogether.",
    } },
    { "0.94.0", {
        "For EllesmereUI (ZodUI_Ellesmere 0.18.0), fixed: choosing a look, or Switch to it, now always gives that look. A look with its own EllesmereUI profile switches to it, and that profile always comes with its look. Before, a look picked while in another look's profile was kept with that profile and came back in place of the one you asked for.",
        "For EllesmereUI: the Signal and Linear looks are gone. If you were on one, you are on Halo now; their EllesmereUI profiles stay until you delete them. ZodUI's own Linear look is gone too, and its flat, square look is now called TWW.",
        "For EllesmereUI: TWW's nameplates no longer have an orange glow round the target's plate. /zodeui profile tww (or Reapply look) puts it on your TWW profile.",
        "For EllesmereUI: a size for the nameplates (Nameplates in /zodeui, 50 to 150%), on whichever style you use: the bar, cast bar, texts, auras and icons together. 80 makes them four fifths.",
        "For EllesmereUI: Halo's own nameplates are back in the nameplate gallery as Halo (original): Halo Smooth bars, round corners, a dark outline. Halo (saved) keeps the larger Halo plates too.",
    } },
    { "0.93.0", {
        "Buttons say what they did: a tick and Done, Cleared or Restored for a moment after Clear, Start over, Reset or Defaults, and Failed in red when something went wrong. A second click meanwhile does nothing. Take all in the mailbox says Taking... while it works.",
        "Removed a reminder or a goal, or hid a card from Home, by mistake? The notice that says so puts it back with a click.",
        "Smoother to use: buttons light up softly under the mouse, those that throw something away turn red, tick boxes and the chosen row in a list are clearer, and - and + grey out at their ends. A soft shadow lifts the windows, notices and roll cards off the game; Settings > General > Soft shadow switches it off. The new shadow needs a restart of the game, not only /reload.",
        "For EllesmereUI (ZodUI_Ellesmere 0.17.0): the preview in /zodeui shows five party frames under You and Target, and the look and nameplate cards answer the mouse and mark the one in use with a tick.",
    } },
    { "0.92.2", {
        "For EllesmereUI: a nameplate gallery (ZodUI_Ellesmere 0.16.1). 15 nameplate styles to choose from apart from the look, under Nameplates in /zodeui, with the level and the elite and rare marks on any of them. Your profile's own nameplates are kept: \"The look's own\" brings them back.",
        "For EllesmereUI: TWW's party and raid names and health percent are easier to read: the name at the top, the percent in orange in the middle. /zodeui profile tww to make its profile again.",
        "Fixed: switching to another EllesmereUI profile brings its look along at once, in ZodUI too. Before, it could take a second try, or ask for a reload later, after a hearthstone or a quest.",
    } },
    { "0.92.1", {
        "For EllesmereUI: TWW's nameplates show the level in its difficulty colour and the name above the bar, and the health percent in it, as in the other looks (ZodUI_Ellesmere 0.15.1). /zodeui profile tww to make its profile again.",
    } },
    { "0.92.0", {
        "For EllesmereUI: a sixth look, TWW (ZodUI_Ellesmere 0.15.0), the green UI from The War Within. Flat green bars on a dark grey ground with a 1 px black edge and no portraits; your own frames and target with the name and health inside the bar, target of target and focus in class colour, the raid as \"1-Name\" in class colour with a thin power bar, heals on the way in bright green, absorbs striped, a dead member red, gold on the frame under the mouse, and nameplates coloured by kind of enemy. /zodeui tww; /zodeui profile tww for its EllesmereUI profile.",
    } },
    { "0.91.0", {
        "For EllesmereUI: a fourth look, Linear (ZodUI_Ellesmere 0.14.0). Quiet and flat: near-black frames with a hairline edge a little lighter than the ground and small round corners, your own frames and target as a thin light bar, party and raid as dark cards that turn red as health runs out, one indigo accent for what you can act on (an enemy cast you can interrupt, the target's line), and a small status ring before the player's, the target's, the focus's and each party member's frame: a green tick at full health, a grey ring that fills in eighths, amber under 70%, red under 35%. /zodeui linear; its own EllesmereUI profile with /zodeui profile linear.",
        "For EllesmereUI: a fifth look, Enamel (ZodUI_Ellesmere 0.14.0). Raised graphite: a soft shadow under your frames, the target's, the focus's and each party member's, bars lit at the top and shaded at the bottom, small round corners, ivory health that turns red, an electric blue line on the target and on an enemy cast you can interrupt. /zodeui enamel; /zodeui profile enamel for its EllesmereUI profile.",
        "ZodUI's own window, cards and buttons in Linear too (Settings > General > Look, or Follow EllesmereUI's look): near-black, a round hairline edge and an indigo edge on the button under the mouse. Tip: bind Search ZodUI to Ctrl+K in the game's key bindings.",
        "ZodUI's own window, cards and buttons in Enamel too: graphite, a dark edge with small round corners, buttons lit from above, an electric blue edge on the one under the mouse.",
    } },
    { "0.90.0", {
        "For EllesmereUI: a third look, Signal (ZodUI_Ellesmere 0.13.0). Flat and square, no portraits and no glow: your frames and your target in class or reaction colour, party and raid bars plain grey that turn red as health runs out with the missing health as a small number, names in class colour, heals on the way in green, a dispellable debuff as a border in its colour, and an enemy cast amber when you can interrupt it, grey when no one can. /zodeui signal, or Presets, Signal; its own EllesmereUI profile under Presets, EllesmereUI profiles.",
        "For EllesmereUI: ZodUI_Ellesmere's settings (/zodeui) are rebuilt (0.13.0): the looks side by side to choose from, and only what applies to the look you are in.",
        "ZodUI's own window, cards and buttons in Signal too (Settings > General > Look, or Follow EllesmereUI's look): square, flat dark grey, one hairline edge.",
    } },
    { "0.89.0", {
        "Turn-ins (a new page under All characters): the reputation turn-ins of Argent Dawn, the Cenarion Circle, the Thorium Brotherhood and Timbermaw Hold, and Morrowgrain, with how many of each you have in your bags and bank and on your other characters, and how many turn-ins that makes. Home says when your bags hold enough for one.",
        "Characters: a notice when a profession cooldown (a transmute, Mooncloth) becomes ready while you play, on this character or another. Settings > Characters can switch it off.",
        "Group quests (/zod groupquests): with others in your group who run ZodUI, the quests you share and how far each of you is, the ones you can share with those who lack them (one button offers them all), and the ones they have that you lack.",
        "Leveling coach: what your quest log is worth. The XP of the quests ready to hand in, and of all of them, and the level each takes you to.",
        "Map search (/zod map): a place, a service (@bank, @trainer mage, @inn, @flight, @vendor, @repair, @auction), an NPC by name, a quest in your log, or coordinates (\"42 65\", \"Elwynn 42 65\"), nearest first. A click sets a waypoint. NPCs and services come from QuestieDB.",
    } },
    { "0.88.0", {
        "Loot rolls: a card says when the item is an upgrade for you, with how much (Forever Leveling BiS's word when it is installed, else the stat weights that Hand-me-downs and Loot shout use). ZodUI players in your group tell each other (with the Guild network on), so the card also names whom it helps more: \"Upgrade for you +12%, more for Ann +18%\". Hover the item for everyone it is an upgrade for. Settings > Loot rolls can switch it off.",
    } },
    { "0.87.0", {
        "ZodUI's own window, cards and buttons wear EllesmereUI's look: Halo gives them a dark outline with round corners on flat dark grey, with no gold frame, star or gem; Ashen Light keeps the gold frames. Settings > General > Look follows ZodUI_Ellesmere's look (0.11.6) by itself, or you pick one. A change shows after /reload, which ZodUI offers.",
    } },
    { "0.86.6", {
        "For EllesmereUI's Ashen Light: its profile puts Ashen Glass on every bar too, as Halo does with Halo Smooth: the resource, cast, GCD and swing bars, the XP and reputation bars, the data bars, the meters and the nameplates' (ZodUI_Ellesmere 0.11.5). It is done when the profile is made, or with Update the profile's look.",
    } },
    { "0.86.5", {
        "For EllesmereUI's Halo: the Halo profile puts Halo Smooth on every bar, not the unit frames' alone: the resource, cast, GCD and swing bars, the XP and reputation bars, the data bars, the meters and the nameplates' cast bar (ZodUI_Ellesmere 0.11.4). It is done when the profile is made, or with Update the profile's look.",
    } },
    { "0.86.4", {
        "For EllesmereUI's Halo: the corners round the minimap, chat, action bars and panels are bare, no coloured gems in them: one even soft dark all round (ZodUI_Ellesmere 0.11.3). The other looks keep their gems.",
    } },
    { "0.86.3", {
        "For EllesmereUI's Halo: ZodUI's panels on the screen (dungeons, quests, gold and the rest) have their edge, top line and glow in the same soft dark as the frames (ZodUI_Ellesmere 0.11.2). With any other look they are as before.",
    } },
    { "0.86.2", {
        "For EllesmereUI: Halo's frames show the Halo profile's dark round outline. The glowing line drawn over it, which hid it, is off (ZodUI_Ellesmere 0.11.1); choose a glow under Ornaments if you want it back. The portraits' rings and the lines round the minimap, chat and panels are in the same soft dark.",
    } },
    { "0.86.1", {
        "For EllesmereUI: a second look, Halo (ZodUI_Ellesmere 0.11.0). Thin lines that glow in your class colour instead of painted metal, on the frames, the portraits' rings and the rest of the screen. With By who it is, an enemy glows red and a friend gold. /zodeui, Presets, Halo; or Look under Ornaments. Ashen Light stays as it is.",
        "For EllesmereUI: swapping is seamless. /zodeui look switches between Ashen Light and Halo (or /zodeui halo, /zodeui ashen), and each look comes back as you left it. Every EllesmereUI profile keeps its own look and styles: switch profile, by hand or with your spec, and they follow.",
        "For EllesmereUI: a profile of its own for each look, under Presets, EllesmereUI profiles. The first click makes it from the profile you use, the next ones switch to it. Halo's is soft all over: a dark outline with round corners on the unit frames, buffs, debuffs, nameplates and raid and party frames. No profile is written over: a name that is taken gets a number. Update the profile's look brings a profile you made up to date, and keeps the rest of it.",
    } },
    { "0.86.0", {
        "Buff back: when another player gives you a class buff, a button offers to give them yours, one click or a key (Key Bindings, ZodUI). Paladins, priests, mages and druids. Strangers are only named with friendly nameplates on. /zod buffback test shows it, /zod unlock moves it. Restart the game to get it.",
    } },
    { "0.85.0", {
        "Seal reminder, for paladins: No seal! on the screen in a fight or with an enemy targeted. /zod seal test shows it, /zod unlock moves it. Restart the game to get it.",
        "Gathering log: every vein, herb and skin you gather, with what it gave, where and when, what today's is worth and how much that is an hour. Click one for a waypoint. /zod gather.",
        "For EllesmereUI: the minimap's frame fits it when the minimap sits close to the screen's edge (ZodUI_Ellesmere 0.10.3).",
    } },
    { "0.84.0", {
        "Dungeon quests has a panel on the screen: the dungeons worth running at your level, with the quests you have left there. Click a dungeon for its quests, and a quest for a waypoint to where it starts. Reads ForeverDungeonJournal; /zod dungeons panel hides it.",
        "For EllesmereUI: the suite's frame lies over the damage meters, not under them (ZodUI_Ellesmere 0.10.2).",
    } },
    { "0.83.1", {
        "For EllesmereUI: the caps on the cast bars fit their frame, without gaps (ZodUI_Ellesmere 0.10.1).",
    } },
    { "0.83.0", {
        "Quest overview: a panel on the screen with how many of your quests are ready, where to hand them in and where to do the rest, in a short walking order from where you stand. A click sets a waypoint. Places come from QuestieDB. /zod quests; /zod quests panel hides it. Restart the game to get it.",
        "For EllesmereUI: Slim action bars puts a thin frame round your action bars instead of the wings (ZodUI_Ellesmere 0.10.0; /zodeui, Suite).",
    } },
    { "0.82.0", {
        "New, for EllesmereUI: twenty heroes, portrait rings with matching frames (ZodUI_Ellesmere 0.9.0; /zodeui, Presets).",
    } },
    { "0.81.0", {
        "New, for EllesmereUI: Scarlet Hex, a preset in crimson and gold with portrait rings of its own (ZodUI_Ellesmere 0.8.0; /zodeui, Presets).",
    } },
    { "0.80.0", {
        "New, for EllesmereUI: the suite. ZodUI_Ellesmere 0.7.1 puts painted metal round the action bars, minimap, chat, damage meters, raid and tooltips, in four themes (/zodeui, Suite).",
        "It can also make a copy of your EllesmereUI profile with room for the metal. The profile you have is not changed.",
    } },
    { "0.79.2", {
        "Fixed, for EllesmereUI: the target's portrait could be larger than yours (ZodUI_Ellesmere 0.6.2).",
    } },
    { "0.79.1", {
        "For EllesmereUI: ZodUI_Ellesmere 0.6.1 lets you move each portrait by itself, sideways and up or down (Ornaments > Move each portrait).",
    } },
    { "0.79.0", {
        "For EllesmereUI: ZodUI_Ellesmere 0.6.0 puts frames on the cast bars, can give each unit frame a style of its own (your class on you, red on enemies: its new Styles page), follows when you resize your frames, and shows low health in the party. Update that addon too, and restart the game.",
    } },
    { "0.78.0", {
        "Ashen Light is ZodUI's look now, for everyone. The Forever and Modern looks and /zod look are gone; your accent colour is still yours (Settings > General).",
    } },
    { "0.77.1", {
        "For EllesmereUI: ZodUI_Ellesmere 0.5.4 shows the combat and aggro effects only in a group. Turn off Calm while solo (/zodeui, Effects) to have them alone too. Update that addon too.",
    } },
    { "0.77.0", {
        "Dungeon quests: /zod dungeons ranks the dungeons at your level by the quests you have left there, the ones with blue rewards first, and /zod dungeons sfk lists one dungeon's quests and where each starts. In a zone where one starts, it says so. The quests are read from ForeverDungeonJournal. The Leveling coach and Group finder alerts use it too.",
        "Undead Route is retired: Questie and the quest tracker already show where to go, and its dungeon advice lives on in Dungeon quests. Its Home card, widget and the lines Travel, Recap and Quest items took from it are gone. You can delete the UndeadRoute folder.",
    } },
    { "0.76.0", {
        "For EllesmereUI: ZodUI_Ellesmere 0.5.3 has effects that tell you something (low health, low mana, a target nearly dead, aggro, combat, resting, elites, death and a new level; /zodeui effects shows them), a slim edition of every painted frame, and 22 more bar textures. Slim frames are on from the start; Ornaments turns them off. Update that addon too, and restart the game.",
    } },
    { "0.75.0", {
        "For EllesmereUI: ZodUI_Ellesmere 0.4.0 has 24 painted frame styles with portrait rings, one for each class among them (My class picks yours on every character), frames on the party, a moving light and three more bar textures. Update that addon too, and restart the game.",
    } },
    { "0.74.0", {
        "For EllesmereUI: the optional addon ZodUI_Ellesmere puts Ashen Light frames and round portraits on its unit frames, and adds bar and border textures to its lists. /zodeui opens its settings.",
    } },
    { "0.73.0", {
        "A new look, Ashen Light: dark slate in gold frames, on every window, widget and notice. It is on now; /zod look forever or /zod look modern goes back (Settings > General > Look), and your accent colour is there too.",
        "Buttons show when they are pressed and when they can't be used, and notices are coloured by what they tell.",
    } },
    { "0.72.0", {
        "New art: an icon for every page in the list on the left, in your accent or the game's yellow, and a new ZodUI logo.",
        "Milestones have a medal: gold when reached, grey until then, and on the notice. In the Dungeon guide a skull marks each boss, grey once it is dead.",
    } },
    { "0.71.0", {
        "Widgets: what a module knows, on the screen itself. Your to-do list (tick a line off with a click), reminders counting down, goals as bars, the session, Next up, Undead Route, bags and gear, and every module that has a Home card. To do, Reminders and Goals start on the screen, down the left, and show only while they have something to say.",
        "Each widget has its own edit mode: right-click it. Drag it, size it with the mouse wheel, and set its width, lines, text size, background, title bar, what it does in a fight and its own settings. /zod edit does it for all of them at once, with a list to put widgets on the screen or take them off; the Widgets page does the same from the window.",
        "/zod todo buy arrows adds a to-do from chat (also /zod todo daily ... and weekly ...). /zod widgets goals on, /zod edit goals.",
    } },
    { "0.70.4", {
        "/zod load login ends with a check: how much of what the game counted for all addons was put on one. The !!!ZodUILoad companion (1.5.0) now reads only the addons that are busy each frame, so it costs less of the login it measures. Update the companion too.",
    } },
    { "0.70.3", {
        "Notices fade in more slowly (0.4 s), so you see them arrive.",
    } },
    { "0.70.2", {
        "Fixed: a character could be listed twice on the Characters page (the game sometimes gives no realm name at login). The copies are joined into one at your next login, and a character is now shown with its surname.",
        "/zod load login: the loading screen's share is now right after a /reload too (the game's profiler reports it a frame later than thought). Update the !!!ZodUILoad companion too.",
    } },
    { "0.70.1", {
        "/zod load login now includes what each addon cost in the loading screen, where the game runs both its loading and its login handlers, next to what it cost after; a /reload is no longer listed as a login. Update the !!!ZodUILoad companion too.",
    } },
    { "0.70.0", {
        "/zod load login lists what each addon costs from login until ten seconds in the world, counted frame by frame by the game's addon profiler. /zod load now also names the addon that loaded just before each one.",
    } },
    { "0.69.0", {
        "New: /zod load lists which addons take longest to load, slowest first, with the average over your last five loads. The timing comes from a small companion addon, !!!ZodUILoad, which loads before every other addon; install it next to ZodUI.",
    } },
    { "0.68.0", {
        "New: Rest stop. Logging out outside an inn or a city is said while the game counts down, with a click that cancels it; eating or drinking, a notice and a sound the moment you are full.",
        "New: Reagents. Running low on the reagents your class's spells use (Ankhs, Soul Shards, runes, Rebirth seeds, powders, candles, symbols) is said once and named on Home. /zod reagents",
        "New: Quest cleanup. A page with the grey and failed quests in your log and the quest items no quest needs any more; a click gives one up or destroys it, after a question. A nearly full log is said. /zod cleanup",
        "Skill-ups: a weapon skill far under the most your level allows is named on Home, and picking up such a weapon is said once.",
        "Object glow steps back for NaowhForever_QoL's Glimmer: while Glimmer is on, it keeps the game's settings and lights up what it shows, and Object glow only what Glimmer leaves out. Its settings page says which.",
    } },
    { "0.67.0", {
        "Smoother: the window fades in rising a little and sinks away when it closes (Escape too), a page's rows lift in one after another, folding resizes the window smoothly, notices rise in and the older ones glide down, and the gold total counts up. Settings > General > Animations turns it all off.",
    } },
    { "0.66.0", {
        "New: Object glow. A pillar of light rises from quest objects (gold) and chests (blue) near you, so you don't walk past them, with a sound the first time. Off until you switch it on; /zod spotter test lights up any object to try the look.",
    } },
    { "0.65.1", {
        "The group headings in the list on the left (This character, All characters, ...) have a colour of their own with the Forever look: your accent, or a warm tan with the gold accent.",
    } },
    { "0.65.0", {
        "Hand-me-downs and Loot shout's upgrades work without Forever Leveling BiS: they use NaowhForever's stat weights when it is there, else ZodUI's own, worked out from how the game turns stats into damage.",
    } },
    { "0.64.0", {
        "Settings say which other addon a part of ZodUI needs, and whether you have it: Forever Leveling BiS (Hand-me-downs, Loot shout's upgrades), ForeverDungeonJournal (the Dungeon guide's Forever maps) and Codex Forever (Alt-click on items). General lists all three.",
    } },
    { "0.63.2", {
        "Gold amounts leave out a unit that is 0: 25s, not 25s 0c.",
        "Forever look: notices have the game's tooltip edge in bronze.",
    } },
    { "0.63.1", {
        "The Look setting reads Forever or Modern, so it fits its button; the note under it says what each is.",
    } },
    { "0.63.0", {
        "Forever look: the game's red buttons with yellow text, and the game's own search and text boxes.",
        "Tables shade every other row, so a long list is easier to read along.",
    } },
    { "0.62.1", {
        "The game's frame is drawn under a window's texts and buttons for real now: Undead Route's tracker shows its first line and its fold button on the title band.",
    } },
    { "0.62.0", {
        "Forever look: the game's red X to close a window, and the list on the left in the game's yellow, with the open page in white.",
        "Changing the look or the accent colour asks to reload the interface, so the change is not missed.",
    } },
    { "0.61.0", {
        "Theme: Forever (the game's frames and warm colours) or Modern (flat dark grey), under Settings, General, Look, or /zod look forever and /zod look modern.",
    } },
    { "0.60.3", {
        "The game's frame sits under a window's texts (Undead Route's tracker shows its first line on the title band).",
    } },
    { "0.60.2", {
        "The game's window frame now shows: it is taken from the Options window, or from the game's standard window when that one is not laid out yet or another addon's skin emptied it. /zod look says which, and tries again.",
    } },
    { "0.60.1", {
        "Windows shorter than the game's frame (Undead Route's tracker) get it too, drawn smaller to fit.",
    } },
    { "0.60.0", {
        "ZodUI and Undead Route look like WoW Forever: the game's own window frame on the big windows and its warm dark colours everywhere else. Settings, General, Look switches back to the flat grey (after /reload).",
    } },
    { "0.59.0", {
        "Your group role stays the one you play: Deadly Boss Mods guesses it from your talents and on classic talents often makes you a healer; ZodUI puts it back. Settings, Group match, Keep my group role (it follows the one role you tick there).",
    } },
    { "0.58.0", {
        "Click a Quest done notice to pin the hand-in on the map (and in TomTom, when it is installed).",
        "A long notice wraps to a second line instead of being cut off.",
    } },
    { "0.57.0", {
        "Quest done says where to hand it in, with Undead Route installed: the hub, zone and spot, and who takes it when the route knows (\"Hand it in to Gar'Thok at Razor Hill, Durotar (51.9, 43.5)\").",
    } },
    { "0.56.5", {
        "Your level, name and class, group role and raid membership are read safely everywhere, so none of them can throw a \"secret value\" error.",
    } },
    { "0.56.4", {
        "No more \"secret boolean\" error from the Leveling coach timer: being away is read safely everywhere.",
    } },
    { "0.56.3", {
        "The corner size grip stops when you let go of the mouse button anywhere, also off the grip; before, a window could go on growing for ever.",
    } },
    { "0.56.2", {
        "Settings: the list scrolls only as far as needed to show the chosen module, also while searching, and an open Settings page follows a frame put back in unlock mode.",
    } },
    { "0.56.1", {
        "Unlock mode: right-click the info bar's box puts the bar back at the top too.",
        "The dungeon guide's Next and Back keys work outside a dungeon, on the guide you had last; with the module off they say so.",
        "Settings scrolls the list to the module it opens on.",
    } },
    { "0.56.0", {
        "Dungeon guide: keys for Next, Back and show/hide (Options > Keybindings > ZodUI), and the mouse wheel over the map steps through the route.",
        "Home: a Next up line opens its page when clicked; a line cut short shows all of it when you point at it.",
        "Settings opens on the module you looked at last, when Open the window on the page I had open last is on.",
        "Unlock mode: right-click a gold box to put just that frame back.",
        "Info bar: middle-click opens the to-do list, as on the minimap button.",
    } },
    { "0.55.4", {
        "Commands: the Loot rolls buttons follow the Loot rolls module, not Loot shout.",
    } },
    { "0.55.3", {
        "Characters: the hint's hover goes away with the hint when the module is off.",
    } },
    { "0.55.2", {
        "Notices and Home card values are measured afresh each time, so a longer one is never cut to a stub after a short one.",
        "Dungeon guide: /zod guide export says when nothing is drawn yet instead of giving a line the other end refuses.",
        "Story's Home card shows the newest event even when the newest day only had quests done.",
        "Characters: with many raid lockouts the hint names two and how many more; pointing at it shows them all.",
        "Hand-me-downs are said at the mailbox whenever the list changed, not only when its length did.",
        "Guild loans: the greyed buttons' tip also says that a right-click marks a loan paid back.",
    } },
    { "0.55.1", {
        "Home cards: a long value on the right no longer squeezes the words on the left; Story's card gives its last event the whole line.",
        "Notices are at most 440 px wide; a longer one ends in ... (the whole of it is in chat).",
        "Search keeps its best-first order (no sorting by heading), so Up and Down walk it as shown.",
        "Settings: labels end before their buttons, also with a larger text size.",
        "Dungeon guide: Share is greyed with nothing drawn, an empty route line is refused instead of wiping your own, and /zod guide draw unfolds the guide first. The fold button's tip says Unfold when folded.",
        "The settings box's reply no longer runs under its button.",
    } },
    { "0.55.0", {
        "Vendor: the junk is sold first and the repair comes after, so the grey items can pay for it.",
        "Story: its list keeps its diary order (no sorting by heading); the Home card counts today by the calendar and says when the last thing happened; the export box can be moved.",
        "Clearing the gold ledger or the roll list asks first; the gold one says it was done.",
        "Roll cards: shift-click the item to link it, ctrl-click to try it on, as on the game's own roll frame.",
        "History: point at a day in the chart for its date and its XP or play time.",
        "Dates read the same everywhere also in Gold, Milestones, chat lines and search; Zones sorts Time there by the time; Milestones shows 1,000 not 1000.",
        "Mail: Take all says when the mailbox is empty and shows on the inbox only. Hand-me-downs are said at the mailbox only when the list changed.",
        "Loot shout: upgrades are off at first, as they can be many lines in guild chat.",
        "Raids: 1 person you ran with is online.",
    } },
    { "0.54.0", {
        "Layout: things that sat a little wrong now line up. Board's search box ends inside the page; the Commands rows with many buttons fit; a roll card without Disenchant has no gap between Greed and Pass; hints on Loans, Items and Characters stop before the buttons beside them; What's new lines no longer run into each other.",
        "The controls at the top of Loot, Dungeons, Items and Modules are all as tall as the boxes beside them, and buttons in a row sit 6 px apart on every page.",
        "Loot: Best finds moves to the left when Clear is hidden.",
    } },
    { "0.53.1", {
        "Modules page: each module's line shows its first sentence; pointing at the module shows all of it.",
        "Columns given room for what they hold: Characters (Rested, Seen, Professions), Session (the values), Coach (At your pace).",
    } },
    { "0.53.0", {
        "Lists: the last column ends inside the list, clear of the scroll bar, on every page; before, on many pages a right-aligned number ran a few pixels under it.",
        "Commands: the buttons of a module that is off are greyed and say so.",
        "Settings taken over from a text take effect at once; only a new accent colour still needs /reload.",
        "After an update, the What's new button is marked until you open it, and a notice says ZodUI was updated (as does a first login's tip).",
        "Dungeon guide: how to draw is said in chat the first time only.",
    } },
    { "0.52.0", {
        "Text size (Settings > General) changes at once, without /reload. The accent colour still needs /reload.",
        "Guild loans: Paid back, Agree, Refuse and Forget are greyed until you choose a loan; Forget asks first; right-click a loan to mark it paid back; Enter moves on to the next box.",
        "Dungeon guide: outside a dungeon, /zod guide opens the guide you had last. With the guide hidden or folded, a boss kill's next step comes as a notice instead of a chat line.",
        "The level-up reminder (trainer, talent point) comes as a notice.",
        "The bag warning is said once; it comes back only after the bags had clearly more room, not each time you sell one thing and loot the next.",
    } },
    { "0.51.1", {
        "A list sorted by a column heading stays sorted that way after /reload.",
    } },
    { "0.51.0", {
        "Search: Up and Down choose a result while you type, Enter opens the one chosen.",
        "Reminders and Goals: right-click a row to remove it at once.",
        "Times and dates read the same on every page: just now, 5m ago, today 14:30, yesterday 14:30, 12 Nov 14:30, and the year only for an older date. Date columns sort by the date.",
        "The minimap and info bar tooltips also show gold this session and new mail, and leave out a reminder for the next login, like the bar.",
        "The info bar no longer twitches when a number on it changes every second.",
    } },
    { "0.50.0", {
        "Resize: drag the bottom-right corner of the ZodUI window or the dungeon guide to make it bigger or smaller; a double-click on the corner makes it normal size again. The window's size is the same as Settings > General > Window size, which now goes from 70% to 150%.",
        "Click a column heading in a list to sort by it, again for the other way round, a third time for the page's own order. Gold and numbers sort by their worth.",
        "Home cards: a long line stops before the value on its right instead of running under it.",
        "Notes: Escape while editing a line calls the edit off; a line too long for the list shows in full when you point at it.",
        "Goals and Reminders: the Remove button is greyed until you choose a row, and says so.",
        "Dungeons: a run with someone 13 minutes ago says 13m ago, not just now.",
    } },
    { "0.49.0", {
        "Pages remember how you left them after /reload: Items (this character, most first), Loot (best finds), Reputation (only those gained), History (play time), Characters (sort), Dungeons (by dungeon) and Notes (all characters).",
        "Those buttons say in their tooltip what the page shows now and what a click shows instead.",
        "Pointing at an item on the Items, Loot and Rolls pages shows the item's own tooltip; shift-click puts its link in the chat line. Items also opens in Codex Forever with Alt-click.",
        "The boxes on Guild loans, Goals and Reminders say what goes in them while empty, and Tab moves on to the next box.",
        "The away box can be moved with /zod unlock like the notices and the info bar.",
    } },
    { "0.48.0", {
        "The ZodUI window folds: the - button by the close button, or a double-click on the title bar, makes it a small box with the Undead Route's next step and what wants doing now. A click on a line opens its page; + shows the whole window again.",
        "Buttons that throw something away (Forget this character, Clear the list, Start a new session, Forget the paid ones, Start over in the dungeon guide) ask \"Sure?\" first: click again to go ahead, or move the mouse away to call it off.",
        "Escape in a search box empties it first; the next Escape lets go of the box.",
        "A table cell cut short by its column shows in full in a tooltip when you point at the row.",
        "A notice stays while the mouse is on it, so it can be read to the end.",
        "Folding the dungeon guide keeps its title where it was instead of moving the window.",
    } },
    { "0.47.2", {
        "Dungeon guide: folded, it keeps the Back and Next buttons.",
    } },
    { "0.47.1", {
        "Dungeon guide: the - button by the close button folds it to the next step, about where you are and the Back and Next buttons, without the map; + brings the map back. It stays folded until you unfold it.",
    } },
    { "0.47.0", {
        "Dungeon guide: the route now follows the corridors and caves in 27 dungeons instead of running straight from boss to boss, traced from the dungeon maps themselves. Open-air ones (Zul'Farrak, the Ruins, Krol'dok, the Excavation Site, the Drowned City) keep straight lines; so do Scholomance and the Dire Maul gardens for now.",
    } },
    { "0.46.2", {
        "Dungeon guide: the route is a thick line with a dark edge, gold for the way to the next step, so it shows on any map. The Scarlet Monastery Library's route now follows its corridors, traced from the map.",
    } },
    { "0.46.1", {
        "Dungeon guide: the title no longer runs under the wing buttons, and the Scarlet Monastery Library has its door and its corridors drawn.",
    } },
    { "0.46.0", {
        "Dungeon guide: every dungeon now, 35 guides: all the classic ones (Dire Maul's, Stratholme's and Blackrock Spire's wings told apart like Scarlet Monastery's) and Forever's own. Maps the client lacks come from ForeverDungeonJournal when it is on. Opening the guide on one dungeon and walking into another turns it to the one you are in.",
    } },
    { "0.45.0", {
        "Dungeon guide: all four Scarlet Monastery wings (/zod guide gy, lib, arm, cath, or sm). The game does not always say which wing you are in, so the guide goes by the map, then the room, then which boss dies, and a button per wing switches by hand.",
    } },
    { "0.44.1", {
        "Dungeon guide: Razorfen Kraul too (/zod guide rfk). Outside a dungeon /zod guide shows the one for your level.",
    } },
    { "0.44.0", {
        "Dungeon guide: inside a dungeon the game hides where you stand, so ZodUI shows the dungeon's map with the route drawn on instead: entrance, then each boss in turn. It turns to your floor, moves on when a boss dies and marks about where you are from the room and your last kill. Shadowfang Keep first; /zod guide sfk opens it, /zod guide draw lets you fix the line and Share sends it to others.",
    } },
    { "0.43.0", {
        "Faster: chat ads are read once instead of twice and word by word instead of with a search per word, Chat board finds a repeated ad without looking through them all, the timers are looked at only when one is due instead of every frame, and the window lays out its list of pages only when it changes.",
        "/zod perf start measures what ZodUI itself costs while you play, by module and event; /zod perf shows it, /zod perf stop ends it. Also on the Commands page.",
    } },
    { "0.42.0", {
        "Group listings: the Group Finder only shows your own layer. /zod lfg sfk tank heal lists your group (or you, out of a group) on every layer for 15 minutes; other ZodUI players see it on the Chat board and in Group match. /zod lfg shows the listings, /zod lfg stop takes yours down.",
    } },
    { "0.41.0", {
        "Healer mode: joining a group as its healer puts on your healing equipment set, and leaving the group puts back what you wore. /zod healer set <name> names the set, /zod heal swaps by hand when the group sets no roles.",
    } },
    { "0.40.0", {
        "Recap: at the first login of a week, last week in numbers (time, XP, levels, quests, dungeons, gold, deaths, best finds); coming back after an hour, where you stopped and what waits: quests to hand in, the route's next step, the next level, open to-dos. /zod recap, /zod recap guild.",
        "Hand-me-downs: a Bind on Equip item that is no upgrade for you but is one for another of your characters on this realm is said, marked in its tooltip and named again at the mailbox (with Forever Leveling BiS).",
        "Milestones, under This character: small achievements from what ZodUI keeps, from Level 10 to Twenty levels without dying. Each is said once.",
        "Guild leaderboard: /zod top ranks this week's levels, quests, dungeons and purple finds of your guild's ZodUI players.",
        "Dungeon prep: entering a dungeon lists your quests for it, and with others in your group who run ZodUI, who has which and what you lack. /zod prep share offers yours.",
        "Chat board keeps service ads for two weeks: /zod board crusader says who offered it. Travel: /zod travel says your hearthstone, the route's next stop and the portals offered in chat now.",
        "Loot rules: /zod rules says them in your group's chat; a Need on a Bind on Equip item against them is told to you and kept, and grouping with that player again reminds you.",
        "Mail: sending, an empty subject is filled with the name of what you attach.",
    } },
    { "0.39.0", {
        "Chat board, under Planning: what General, Trade and LookingForGroup sell, buy, offer and look for, on one page by kind, with a search (try 'crusader'). The same ad said again moves up with a count. A click on a row whispers its author.",
        "Group match: a notice when a group needs your role for a dungeon at your level, with their name as a link to whisper. Tick the roles you play under Settings; /zod groups test shows a sample.",
        "Neither hides anything in chat. NaowhForever_QoL's Trade Spam Filter does that, and it is off on this setup.",
    } },
    { "0.38.0", {
        "Quest items: Vendor never sells an item a quest in your log still asks for, finished or not, not even from the always-sell list, and says what it kept. The item's tooltip names the quest and how many you have of how many.",
        "With Undead Route 1.8.5, the items its class quests will ask for count too, before you have the quest: 'Needed later for A Moon-Kissed Blade'.",
    } },
    { "0.37.0", {
        "Commands, under ZodUI in the list on the left: every /zod command as buttons, so nothing needs typing in chat. A field takes a name, a number or a shift-clicked item, recipe or quest, and what the command says shows at the foot of the page.",
        "Another addon's /zod command gets a row there too, under Plugins.",
    } },
    { "0.36.0", {
        "Loot shout: your purple and better loot is said in guild chat with its link, and a green or blue item that is an upgrade for you too (with Forever Leveling BiS). At most one line a minute; /zod shout test shows what it would say.",
        "The list on the left: click a group's heading to fold it away or bring it back, and the list scrolls when it is long. Story, Leveling coach, Raid planner and Guild loans are in it again.",
    } },
    { "0.35.0", {
        "Raid planner: your calendar's events for two weeks with your answer and a notice before each, and for every dungeon and raid who of your characters is saved and who is free. Home's card or /zod raids.",
        "/zod raids group lists who to ask along: the people you ran with who are online in your guild or friends list. /zod raids invite 4 asks the first four.",
        "Your raids with who came and the loot won during each; /zod raids attendance counts who came.",
    } },
    { "0.34.1", {
        "Home's Undead Route card says how many quests are ready to hand in (with Undead Route 1.8.3).",
    } },
    { "0.34.0", {
        "Leveling coach: your XP per played hour, and when you reach the next level, the end of Undead Route's stage, your level goal and 60, in played time and in days. Home's card or /zod coach.",
        "It keeps your best zones by XP per hour, and shows when each of your characters is fully rested.",
    } },
    { "0.33.0", {
        "Story: your character's life day by day, from what ZodUI already keeps: levels, first visits, dungeons and who came along, deaths, good finds and new standings. Home's Story card or /zod story opens it.",
        "/zod story export gives the story as plain text to copy and share; /zod story export 7 gives the last 7 days.",
    } },
    { "0.32.1", {
        "A logo: a hammer in a sun, on the minimap button, in the window's title bar and in the game's addon list.",
    } },
    { "0.32.0", {
        "Guild network: ZodUI in your guild talks to each other. A rare or world boss someone sees in your zone is a notice, /zod guild rares lists them and /zod guild way sets a waypoint.",
        "/zod guild quest and a shift-clicked quest asks who else has it and how far they are; taking a group quest asks by itself.",
        "Guild crafters also asks ZodUI in the guild, which answers with their characters who know the recipe, alts too; your own characters are said at once.",
        "/zod guild shows who in your guild runs ZodUI, and a newer version in the guild is mentioned once. Each part can be switched off in Settings.",
    } },
    { "0.31.0", {
        "Guild crafters: /zod crafters and a shift-clicked recipe asks who in your guild knows it, online first. /zod crafters test checks it works on your realm.",
        "Pet coach keeps your stabled pets (seen at a stable master) with level, loyalty and diet; food tooltips say which pets eat it; /zod pet lists them.",
        "Dungeon runs remember who you ran with: player tooltips, invites and whispers say when, and /zod runs note Bob good tank keeps a note.",
        "Deaths: the spirit healer's cost and how far your corpse is, before you take it. On Hardcore, the deaths the game announces are kept (/zod deaths hardcore).",
        "Settings > General can read notices aloud with the game's text to speech (off unless you tick it).",
    } },
    { "0.30.1", {
        "Loot rolls: no more invisible box in the middle of the screen. The game kept an empty roll container there that grew with every roll and caught the mouse; it is now emptied and hidden.",
    } },
    { "0.30.0", {
        "Guild loans: write down who you lent gold to and who you owe, with /zod loans lend Bob 5g or on its page (Home's Loans card).",
        "With guild members who run ZodUI the list is shared: they agree to the loan, and the one who lent says when it is paid back.",
        "Nobody can put a debt on your list: what someone else writes down waits for your ok (/zod loans ok 2).",
        "After a trade where only gold changed hands with a guild member, a line in chat offers to write it down.",
    } },
    { "0.29.1", {
        "Invites and duels: in a battleground you are no longer released while a soulstone or Reincarnation can get you up (it never saw them on WoW Forever).",
    } },
    { "0.29.0", {
        "Pet care is now the Pet coach, and it works on WoW Forever (it read a function Forever does not have, so it said nothing).",
        "Home shows your pet's mood and damage, loyalty, the food you carry that it eats, training points and pet XP.",
        "Notices when it is unhappy (with the food to give it), loses loyalty, has new training points, runs low on food or dies.",
        "A key that feeds it the best food in your bags: Options > Keybindings > ZodUI > Feed your pet.",
    } },
    { "0.28.1", {
        "Alerts: \"Your hearthstone is ready\" is said once after you use it, and no longer while you fight, skin or mine.",
    } },
    { "0.28.0", {
        "Fewer doubles with EllesmereUI and NaowhForever: the Fight timer, Quest automation and Map coordinates modules are gone (/zod way too; EllesmereUI's /way does the same). /zod where stays.",
        "Info bar: only what the other bars leave out (XP per hour, gold this session, quests, to-dos, the next reminder, mail, speed).",
        "Vendor starts switched off next to NaowhForever_QoL or EllesmereUIQoL, which already sell grey items; switch it on and it stays on.",
        "Chat no longer makes web addresses clickable, Tooltips no longer show ids, Alerts no longer warns about worn gear, and Game settings drops four settings EllesmereUI has (each one it changed is put back).",
        "Loot rolls: a card fading out no longer takes clicks.",
    } },
    { "0.27.0", {
        "With Codex Forever installed: Alt-click an item on the Loot and Rolls pages, or on a roll card, to open it in Codex.",
        "With Codex Forever installed: the search ends with a line that looks the same words up in Codex (items, NPCs, quests, recipes).",
    } },
    { "0.26.0", {
        "Smoother: the window, notices and loot roll cards fade in and out, and a fade that turns round midway never jumps.",
        "Loot rolls: the timer bar glides instead of stepping, and the cards are only redrawn when something changes.",
    } },
    { "0.25.0", {
        "Settings: a module's settings scroll with the mouse wheel when they are taller than the window (General and Info bar were cut off), with a thin gold bar showing how far down you are.",
        "Settings: a long description no longer runs into the Module on box.",
    } },
    { "0.24.3", {
        "Loot rolls: in a group, each roll quietly notes which frames are on screen, so an invisible box that blocks the mouse can be tracked down afterwards.",
    } },
    { "0.24.2", {
        "Loot rolls: a result that comes long after everyone picked lands on your own card again, instead of on a second card for the same item.",
    } },
    { "0.24.1", {
        "Loot rolls: a roll card can no longer stay on screen until a /reload. A roll with no timer leaves after the usual minute, and /zod rolls clear removes any card at once.",
    } },
    { "0.24.0", {
        "Loot rolls: one stack of cards in place of the game's Need / Greed boxes: every open roll at once, a timer, clear buttons, and everyone's pick and roll in their class colours.",
        "Loot rolls: the winner stays on the card for a few seconds (you choose how long), with a sound when it is you.",
        "Rolls page: every roll kept, who it went to, what you picked, and everyone's roll on a click. A Loot rolls card on Home.",
        "/zod rolls test shows two sample rolls; /zod unlock moves the stack.",
    } },
    { "0.23.0", {
        "Other addons can plug into ZodUI: their own modules, pages, cards, notices, commands and ZodUI's look. The route will come back this way as ZodRoute.",
        "A page from another addon is listed under Plugins, and the Modules page says which addon a module comes from.",
    } },
    { "0.22.0", {
        "Home: a Next up card that gathers what wants doing now: a reminder that rang, gear to repair, full bags, quests to hand in, a cooldown that is ready, a rested alt.",
        "Gold: where your gold came from and went, per day and session: loot, quests, merchants, mail, trainers, flights, the auction house.",
        "Characters: profession cooldowns (a transmute, Mooncloth) of every character, and a line at login when one is ready.",
        "Characters: click one for its hearthstone spot and the dungeons and raids it is saved to.",
        "Session: when you reach level 60 at this pace.",
        "Session: XP from kills, from quests and from the rest (exploring and such).",
    } },
    { "0.21.0", {
        "/zod report sums up today in chat: play time, XP, quests, gold, kills and deaths.",
        "/zod report party or guild says the short version there.",
        "/zod played adds up the time played on all your characters.",
        "/zod reload reloads the interface.",
        "A Today card on Home: play time, XP, quests and gold so far today.",
        "History: how many days in a row you have played.",
        "Every module's settings have a Defaults button.",
        "/zod safe switches every module off to find a problem; /zod safe off brings them back.",
        "/zod commands lists every command, and the search finds commands too.",
        "Shift-click on the minimap button shows or hides the info bar.",
    } },
    { "0.20.0", {
        "New module Away timer: a box counts how long you are away, and chat says how long it was.",
        "New module Mail: a Take all button on the mailbox; letters that ask for payment are left alone.",
        "New module Kills: the creatures that gave you XP, by name, today and in all.",
        "New module Deaths: when and where you died, and at what level.",
        "New module Zones: time spent in each zone, when you first came, and the levels you gained there.",
        "New module Quests done: every quest you hand in, with its XP and gold.",
        "New module Break reminder: a nudge after an hour of play (off until you switch it on).",
        "New module Skill-ups: today's skill points on Home.",
        "New module Screenshots: purple loot, new zones and new standings (off until you switch it on).",
        "New module Pet care: for hunters, says when the pet is unhappy or has died.",
    } },
    { "0.19.0", {
        "Reputation: the faction you gain with can become the watched one on your bar (off until you tick it).",
        "Reputation: when you reach the next standing at this session's pace.",
        "Reputation: a button that shows only the factions you gained with since login.",
        "Fight timer: a Home card with today's fights, time fighting and the longest.",
        "Fight timer: a line in chat when a fight is your longest yet (off until you tick it).",
        "Invites and duels can decline guild invites.",
        "Invites and duels can close a charter someone asks you to sign.",
        "Invites and duels can release your spirit at once in a battleground.",
        "Game settings: time stamps in chat.",
        "Game settings: numbers on the health and mana bars, and the target of your target.",
    } },
    { "0.18.0", {
        "Chat: words to watch for (/zod chat watch sfk) play a sound and show in gold.",
        "Chat: /zod chat whispers lists the last whispers you got.",
        "Chat: back from being away, a line says how many whispers came meanwhile.",
        "Chat: /zod chat mentions lists who said your name, and where.",
        "/zod way 45 60 Mill: a spot to walk to, with a notice when you get there.",
        "Info bar: how far the spot from /zod way is.",
        "Click the coordinates under the minimap to put them in the chat box.",
        "A notice when a profession reaches the most your trainer level allows.",
        "A notice when your hearthstone is ready again.",
        "A notice at login when you have mail.",
    } },
    { "0.17.0", {
        "Info bar: how many to-dos are open.",
        "Info bar: gold earned or spent this session.",
        "Info bar: when the next reminder rings.",
        "Info bar: the zone or the spot in it.",
        "Info bar: larger text, under Settings > Info bar.",
        "Info bar: right-click opens its settings.",
        "Info bar: its tooltip shows XP per hour, open to-dos and the next reminder.",
        "Tooltips: the item level of gear.",
        "Tooltips: whom a player or creature is targeting, in red when it is you.",
        "Tooltips: your goal for an item, with how many you have.",
    } },
    { "0.16.0", {
        "Goals: a level to reach, typed as level and the number.",
        "Goals: a line in chat each time you get more of a goal's item.",
        "/zod goals 60 linen cloth adds a goal from chat.",
        "Goals: a button that removes the goals you reached.",
        "Goals: how long a goal will take at the pace since you set it.",
        "/zod vendor sell <item>: Vendor sells that item too, whatever its colour.",
        "/zod vendor keep <item>: Vendor never sells that grey item. /zod vendor list shows both.",
        "A notice when every objective of a quest is done.",
        "Quest automation can pick the reward a merchant pays most for (off until you tick it).",
        "Quest automation can pick the only thing an NPC has to say (off until you tick it).",
    } },
    { "0.15.0", {
        "Characters: when each character will be fully rested.",
        "Characters: time played on all characters, from what /played said on each.",
        "Characters: sort by level, gold, name or when you last played them.",
        "Characters: at login, a line for each other character that is now fully rested.",
        "To do: a v button moves a line down.",
        "To do: Edit puts a line back in the box to change it.",
        "To do: Add weekly makes one that is unticked again on a new week.",
        "To do: the tabs show how many are open.",
        "/zod remind list and /zod remind clear.",
        "/zod remind login check the mail: a reminder for the next time you log in.",
    } },
    { "0.14.0", {
        "Loot: a notice when you loot something blue or better (you choose the quality).",
        "Loot: Best finds keeps your green and better items across sessions, with where you found them.",
        "Loot: what your loot is worth an hour.",
        "Dungeons: a warning on the 4th and 5th dungeon within an hour, the game's limit.",
        "Dungeons: the page says how many dungeons you entered this hour.",
        "Dungeons: click a run and remove it.",
        "Dungeons: walking in says your fastest run there.",
        "Dungeons: the fastest run of each dungeon is marked in gold.",
        "Items: show only this character's items.",
        "Items: sort by how many you have.",
    } },
    { "0.13.0", {
        "Session: gold per hour.",
        "Session: your best XP per hour, from sessions of a quarter of an hour or more.",
        "Session: how many kills gave XP.",
        "Session: the rested XP you have left.",
        "Session: how long the last level took, and the average.",
        "History: the last 7 and 30 days added up, above the days.",
        "History: the chart can show play time instead of XP.",
        "Gold: the last 7 days and the average a day.",
        "Gold: a notice when your gold passes a round sum (100g by default).",
        "Gold: your best day in the ledger.",
    } },
    { "0.12.0", {
        "The window opens on the page you had open last time.",
        "Window opacity under Settings > General.",
        "How long a notice stays is up to you, and a notice can play a sound.",
        "/zod notices lists the last notices, for the one that went by too fast.",
        "Right-click a card on Home to hide it; Settings > General brings them back.",
        "/zod version says which version runs and how many modules are on.",
        "The minimap button's tooltip shows XP per hour, open to-dos and the next reminder.",
        "Middle-click on the minimap button opens the to-do list.",
        "A page opens from the first letters of its name: /zod rem opens Reminders.",
        "Settings > General: a button that puts every hidden card back.",
    } },
    { "0.11.0", {
        "Vendor lets the guild bank pay for the repair when your guild allows it.",
        "Invites and duels can take a resurrection when the caster is out of combat.",
        "Invites and duels can take a summons from someone in your group.",
        "A notice when your rested XP runs out.",
        "A warning when your arrows or bullets run low.",
        "Chat shows your name in gold where others write it.",
        "/zod where says where you stand; /zod where party or guild tells them.",
        "Game settings: turn off the chat language filter, and save screenshots at the best quality.",
        "To do: the ^ button moves a line up.",
        "The info bar can show XP per hour.",
    } },
    { "0.10.0", {
        "To do: Add daily makes one that is unticked again the next day.",
        "Reminders can repeat: tick Repeat, or /zod remind every 30 stretch.",
        "/zod remind 21:30 raid sets a reminder for a time of day.",
        "Snooze gives the reminders that rang ten more minutes.",
        "A notice when your standing with a faction changes.",
        "Fight timer: a new module, off until you switch it on, that times your fights.",
        "Dungeons: By dungeon shows one line per dungeon with fastest and average time.",
        "A filter box on the Loot page.",
        "Enter in the search box opens the first result.",
        "The pages of modules that are off are left out of the list on the left.",
    } },
    { "0.9.0", {
        "The list on the left is in groups: this character, all characters, planning, ZodUI.",
        "The search finds factions and dungeon runs too, and says when there are more results than it shows.",
        "The coordinates under the minimap can be dragged in unlock mode.",
    } },
    { "0.8.0", {
        "The search box in the title bar looks through pages, settings, items, to-dos, reminders, goals and characters.",
        "A greeting at login with how long you were away and your rested XP.",
        "Key bindings for the search, the to-do list and unlock mode.",
    } },
    { "0.7.0", {
        "/zod unlock shows a box for the notices and the info bar: drag them where you want them, then /zod lock.",
        "The Modules page has every module's switch in one place.",
        "This page, and a line in chat when ZodUI was updated.",
    } },
    { "0.6.0", {
        "An accent colour and a window size under Settings > General.",
        "Alerts show as ZodUI notices near the top of the screen.",
        "/zod export and /zod import pass your settings on as a line of text.",
        "A search box in Settings.",
        "The window closes and the info bar fades when a fight starts.",
    } },
    { "0.5.0", {
        "Reminders: /zod remind 20 check the auction.",
        "Goals can save up gold.",
    } },
    { "0.4.0", {
        "History: a diary with one line per day played and a chart of the last two weeks.",
        "Goals: how many of an item you want, with progress on Home.",
        "The cards on Home scroll.",
    } },
    { "0.3.0", {
        "Items: what every character carries and has in the bank, searchable.",
        "Dungeon runs: time, XP, gold and deaths of every visit.",
    } },
    { "0.2.0", {
        "Reputation, alerts for gear and bags, map coordinates, chat links, the info bar.",
    } },
    { "0.1.0", {
        "The window, Session & XP, Loot log, Gold, Characters, To do, Vendor, Quest automation, Tooltips.",
    } },
}

-- What a version says to this player: lines about EllesmereUI only when it is installed.
local function Lines(entry)
    if ns.AddOnLoaded("EllesmereUI") or ns.AddOnLoaded("ZodUI_Ellesmere") then return entry[2] end
    local lines = {}
    for _, line in ipairs(entry[2]) do
        if not (line:find("^For EllesmereUI") or line:find("^New, for EllesmereUI") or line:find("^Fixed, for EllesmereUI")) then
            lines[#lines + 1] = line
        end
    end
    return lines
end

-- Whether the versions after `last` have anything to say to this player. A version not in the list counts as yes.
function ns.NewsFor(last)
    if ns.NEWS[1][1] ~= ns.version then return true end
    for _, entry in ipairs(ns.NEWS) do
        if entry[1] == last then return false end
        if #Lines(entry) > 0 then return true end
    end
    return false
end

local NEWS_MOST = 10 -- versions shown before "Show older versions"

ns.AddPage({
    key = "news", title = "What's new", order = 101, hidden = true,
    Build = function(page, f)
        local w = ns.PAGE_W
        local title = T.Text(f, "GameFontNormalLarge", T.GOLD)
        title:SetPoint("TOPLEFT", 0, -2)
        title:SetText("What's new")
        local panel = T.Panel(f, T.PANEL)
        panel:SetPoint("TOPLEFT", 0, -34)
        panel:SetSize(w, ns.PAGE_H - 34)
        local scroll, child = T.Scroll(panel)
        scroll:SetPoint("TOPLEFT", 1, -6)
        scroll:SetSize(w - 2, ns.PAGE_H - 46)
        child:SetWidth(w - 2)
        -- Each line as tall as it wraps to, so a long one does not run into the next; laid out again
        -- when the text size changes. The texts of older versions are made when they are asked for.
        local items, at, shown = {}, 0, 0
        local older
        local function More(most)
            while at < #ns.NEWS and shown < most do
                at = at + 1
                local entry = ns.NEWS[at]
                local lines = Lines(entry)
                if #lines > 0 then
                    shown = shown + 1
                    local head = T.Text(child, "GameFontNormal", T.GOLD)
                    head:SetText(entry[1] .. (entry[1] == ns.version and "  |cff999999this version|r" or ""))
                    items[#items + 1] = { head, 12, 22 }
                    for i, line in ipairs(lines) do
                        local fs = T.Text(child, "GameFontHighlightSmall")
                        fs:SetWidth(w - 50)
                        fs:SetWordWrap(true)
                        fs:SetText(line)
                        items[#items + 1] = { fs, 22, nil, i == #lines and 10 or 0 }
                    end
                end
            end
        end
        local function Layout()
            local y = 4
            for _, it in ipairs(items) do
                it[1]:ClearAllPoints()
                it[1]:SetPoint("TOPLEFT", it[2], -y)
                y = y + (it[3] or (math.max(12, it[1]:GetStringHeight() or 12) + 6)) + (it[4] or 0)
            end
            older:SetShown(at < #ns.NEWS)
            if older:IsShown() then
                older:ClearAllPoints()
                older:SetPoint("TOPLEFT", 12, -y)
                y = y + 30
            end
            child:SetHeight(y)
            if scroll.Sync then scroll:Sync() end
        end
        older = T.Button(child, "Show older versions", 170, function()
            More(math.huge)
            Layout()
        end)
        More(NEWS_MOST)
        Layout()
        ns.fontListeners = ns.fontListeners or {}
        table.insert(ns.fontListeners, Layout)
    end,
})

---------------------------------------------------------------------------
-- Welcome: what ZodUI may do on your behalf, and which parts you want. It opens by itself the first time the window does
-- on a new install; later under Settings > General, or /zod welcome.
---------------------------------------------------------------------------

-- Each line: the module, its setting (none: the module itself) and the values for on and off.
local ACTS = {
    { "vendor", "sellJunk", "Sell your grey items when you open a vendor" },
    { "vendor", "repair", "Repair all your gear when you open a vendor that repairs" },
    { "vendor", "guildRepair", "Let the guild bank pay for that repair when it may" },
    { "shout", "quality", "Say in guild chat when you loot something purple or better", 4, 0 },
    { "groups", "keep", "Set your group role back when another addon changes it", "auto", "off" },
    { "rolls", nil, "Show loot rolls as ZodUI's cards, in place of the game's roll boxes" },
    { "guild", nil, "Tell guild members who run ZodUI which rares you see, and answer them about quests and recipes" },
}

-- The parts of ZodUI, for switching a whole area on or off. Every module by itself is on the Modules page.
local AREAS = {
    { "Quests and leveling", "The nearest hand-ins, dungeon quests, a leveling pace, map search", { "questplan", "dungeons", "coach", "route", "mapsearch", "groupquests" } },
    { "Loot and gold", "What you loot, gather and earn, and what your characters carry", { "loot", "gather", "gold", "items" } },
    { "Your characters", "Rested XP, professions and lockouts across characters, reputation", { "alts", "rep", "turnins", "handouts" } },
    { "Dungeons and groups", "Runs, a guide with the route on the map, group ads that suit you", { "runs", "guide", "prep", "groups", "board", "listings" } },
    { "Planning", "To-dos, reminders, goals, raid times and guild loans", { "notes", "remind", "goals", "raids", "loans" } },
    { "A diary", "Play time, zones, kills, milestones and your story, day by day", { "history", "story", "kills", "zones", "milestones", "deaths", "questlog" } },
}

local function ActOn(act)
    local m = ns.modules[act[1]]
    if not (m and m.enabled) then return false end
    if not act[2] then return true end
    if act[4] == nil then return m.db[act[2]] and true or false end
    return m.db[act[2]] ~= act[5]
end

local function SetAct(act, on)
    local m = ns.modules[act[1]]
    if not m then return end
    if on and not m.enabled then m:Enable() end
    if not act[2] then
        if not on then m:Disable() end
        return
    end
    local value = on
    if act[4] ~= nil then value = on and act[4] or act[5] end
    m.db[act[2]] = value
    if m.OnOption and m.enabled then ns.Guard(m.key .. " option", m.OnOption, m, act[2], value) end
end

local function Known(keys)
    local list = {}
    for _, key in ipairs(keys) do list[#list + 1] = ns.modules[key] end
    return list
end

ns.AddPage({
    key = "welcome", title = "Welcome", order = 102, hidden = true,
    Build = function(page, f)
        local w = ns.PAGE_W
        local title = T.Text(f, "GameFontNormalLarge", T.GOLD)
        title:SetPoint("TOPLEFT", 0, -2)
        title:SetText("What may ZodUI do for you?")
        local intro = T.Text(f, "GameFontHighlightSmall", T.DIM)
        intro:SetPoint("TOPLEFT", 0, -26)
        intro:SetWidth(w)
        intro:SetText("These act for you or tell others something, so they are yours to choose. A ticked line is on.")
        page.acts, page.areas = {}, {}
        local y = 50
        for _, act in ipairs(ACTS) do
            if ns.modules[act[1]] then
                local check = T.Check(f, act[3], w, function(on)
                    SetAct(act, on)
                    ns.Refresh()
                end)
                check:SetPoint("TOPLEFT", 10, -y)
                check.act = act
                page.acts[#page.acts + 1] = check
                y = y + 24
            end
        end
        y = y + 16
        local head = T.Text(f, "GameFontNormal", T.GOLD)
        head:SetPoint("TOPLEFT", 0, -y)
        head:SetText("Which parts do you want?")
        y = y + 24
        for _, area in ipairs(AREAS) do
            local check = T.Check(f, area[1], 190, function(on)
                for _, m in ipairs(Known(area[3])) do
                    if on and not m.enabled and not m.db.conflict then m:Enable() elseif not on and m.enabled then m:Disable() end
                end
                ns.Refresh()
            end)
            check:SetPoint("TOPLEFT", 10, -y)
            check.area = area
            local desc = T.Text(f, "GameFontHighlightSmall", T.MUTED)
            desc:SetPoint("TOPLEFT", 210, -y - 4)
            desc:SetWidth(w - 210)
            desc:SetWordWrap(false)
            desc:SetText(area[2])
            page.areas[#page.areas + 1] = check
            y = y + 24
        end
        local done = T.Button(f, "Done", 120, function()
            ns.db.general.welcomed = true
            ns.Show("home")
        end)
        done:SetPoint("BOTTOMLEFT", 0, 0)
        local modules = T.Button(f, "Every module", 120, function() ns.Show("setup") end)
        modules:SetPoint("LEFT", done, "RIGHT", 6, 0)
        local note = T.Text(f, "GameFontHighlightSmall", T.MUTED)
        note:SetPoint("LEFT", modules, "RIGHT", 10, 0)
        note:SetText("You can change all of it later under Settings.")
    end,
    Refresh = function(page)
        ns.db.general.welcomed = true -- seen: it does not open by itself again
        for _, check in ipairs(page.acts) do
            check:SetChecked(ActOn(check.act))
            local m = ns.modules[check.act[1]]
            check.tip = m.db.conflict and not m.enabled and (m.db.conflict .. " does this already.") or nil
        end
        for _, check in ipairs(page.areas) do
            local on, names = false, {}
            for _, m in ipairs(Known(check.area[3])) do
                on = on or m.enabled
                names[#names + 1] = m.title .. (m.enabled and "" or " (off)")
            end
            check:SetChecked(on)
            check.tip = table.concat(names, ", ") .. "."
        end
    end,
})
