# Changelog

All notable changes to BeamJoy Sandbox. The v1.3.0 entry was originally compiled against a real
file-by-file diff of this working directory against the last GitHub release (v1.2.0), not just
session memory, then kept up to date as work continued. Format loosely follows
[Keep a Changelog](https://keepachangelog.com/). Server-side entries need separate deployment to
the live server per the usual workflow: see each entry.

## [Unreleased]

Server build 2522, client build 2810. Both sides change: deploy the server and `BJ.zip`, then
restart.

### Added

- Config > Plugins, for owners: every plugin on beamjoy.net/plugins with a small picture, its
  description, buttons to install, update or uninstall it, and its GitHub page. The buttons do the
  same as `bj plugin` in the console, and take effect when the server restarts
- Plugin arenas: server plugins can add game modes of their own (`BJ.arena`). They show in
  Activities > Arenas next to derby and hunter, with the same lobby, team picks, ready-up,
  countdown, spawns, team paint, HUD and results. Staff build their arenas per map in Config >
  Arenas > Plugins (the infected arena permission). BeamJoy watches the cars and tells the plugin
  when one reaches a spot, two touch, one stays under a height or resets; the plugin sets teams,
  paint, who is out or done, scores, and the result. A round never hangs on a plugin: BeamJoy ends
  it when nobody is playing or the time is up
- Plugin API: `gps.follow` keeps a player's GPS route on another player's car
- Plugin API: `markers.set` and `markers.clear` put a waypoint ring, a tall GPS-style beam, or
  both at a point, drawn by each player's BeamJoy, so no client mod is needed. Markers set for an
  arena round go when it ends
- Two new example plugins, each with a client mod: BJCaptureTheFlag (red against blue, each
  flag's spot marked with a ring and a tall beam in its team's color while the flag is home, the
  carrier painted gold with a flag over the car and followed by the enemy's GPS) and
  BJFloodEscape (the map's water rises; 5 s under it and you're out, reach an escape point to be
  safe; an option, on by default, marks each escape point with a ring and a tall beam).
  Install with `bj plugin install bj-capture-the-flag` or `bj-flood-escape`
- `bj plugin install` of an example that has a client mod puts the mod in `Resources/Client`
- `bj plugin install bjrme` installs Motorsport Expansion the way its own guide says: the play
  edition's zip for the server's system (Windows or Linux), unpacked into the server folder. Its
  plugin and client mod go in as usual, its donor cars, tools and start script beside them, and
  nothing of the server's own is written over. `bj plugin update` does the same, and
  `bj plugin remove` leaves those server-folder files where they are and names them
- `bj plugin remove <id>` in the server console deletes a plugin that `bj plugin install` put
  there: its folder, and its client mod if it has one. It keeps running until the server restarts.
  A plugin copied in by hand is never touched
- `bj plugin update <id>` puts in the latest release of a plugin `bj plugin install` put there, or
  for an example that ships with BeamJoy, this BeamJoy's copy. Files the plugin made for itself,
  like BJClasses' `classes.json`, are kept. A reinstall keeps them too
- The North Cascades races are bundled: Alpine Hillclimb, Riverbed Sprint and Lumberjack Loop, each
  both ways. A server that already has a race with one of those names keeps its own
- Plugin API: `players.readings` gives a player's own car's height above the ground, speed,
  distance covered, and its current or last jump (time in the air, distance, highest point), as
  their game measures it. A method can now answer later, which this one does
- Plugin API: a config tab button click carries the tab's values as they are on screen, saved or
  not (`values` on `ConfigAction`, the third argument of `BJ.onConfigAction`)
- BJClasses example: classes are added from a name box and removed with a button beside each, in
  its config tab. The list is kept in `classes.json` in the plugin's folder
- Race editor: a grid tool in the start positions. Click the front of the grid on the track, then
  points back along it, and set how many positions, how many side by side, the spacing and the
  stagger. The grid follows the curve and shows before it's placed. It replaces the positions there
  or adds to them, and each one can still be moved by hand
- A new respawn option for races, Rapid: any reset puts the racer back on their start position with
  a 3-2-1, and their laps, checkpoints and clock start over while the others carry on. In
  qualifying and in point-to-point runs, the laps and runs already done are kept. The best lap
  always counts
- Races say whether they're a circuit or point to point: in the race list, the lobby, the open
  games, the race info window and the race editor's list
- Plugin API: `arena.spawnVehicle` gives a player extra vehicles during an arena round, with
  `arena.removeVehicle` and `arena.enterVehicle`
- Plugin API: an arena's spots can measure the cars going through them (`measure`): speed, time,
  distance, height and jumps, sent as `ArenaMeasured`
- Plugin API: always-on arenas (`passive`), with no lobby and no round: anyone driving around takes
  part, unless they're in a race or another activity
- Props can be placed in plugin arenas
- New example plugin BJStuntSpots: speed traps and jumps staff place on the map, always on.
  Install with `bj plugin install bj-stunt-spots`

### Changed

- Holding to forfeit takes half as long
- With more than two plugin pages, the main window's rail shows one Plugins button that opens a
  list of them, instead of a button each
- The T key (transform tool) only works while an editor's transform tool is up, so vehicles that
  use T themselves, like the car crusher and the forklift, work again

### Fixed

- Props drawer: in the controls card, a long translated key wraps in its own column instead of
  running over the text beside it
- Characters typed in the editors could disappear again as they were typed
- The race info window called a one-lap circuit point to point
- The game's own drift spots and drag strips no longer start during a delivery, a bus line, a race
  or any other activity, or while spectating one; one going on ends when you join. Passive races,
  drift spots and drag strips no longer start in the middle of one another either
- The game hitched for about 100 ms every second near a drag strip, and anywhere else one of its
  drag, drift or message panels was showing: BeamJoy looked up the screen layout each time, which
  the game reads from disk. It now looks only when the layout changes
- A plugin's sliders in a start menu could shrink to a bare dot with no track. They keep their
  track now, and their labels look like the rest of the menu
- Switching maps could save the old map's races under the new map's name: anything saved during
  the 10 second countdown (a race time, an edit) went to the new map's file. The map now changes
  when the countdown ends, when the data reloads, and a second switch during the countdown is
  refused
- A player who connected while BeamJoy was starting or reloading was treated as a guest with chat
  off, because the server ignored everything their game sent. The server now registers them on
  their first message
- The game could stop loading BeamJoy's windows after the login prompt if BeamJoy reloaded at that
  moment
- A modded map switch clears whatever is typed in the server console before it sends
  `reloadmods`, so the two no longer run together

## [2.3.0] - 2026-12-15

Server build 2513, client build 2801. Both sides change: deploy the server and `BJ.zip`, then
restart.

### Added

- A Guest nicknames switch in Configuration > General, on by default. When off, guests are
  not asked for a nickname on joining, `/nickname` tells them nicknames are turned off, and
  the Change nickname button is hidden. A nickname already set stays until that guest leaves
- North Cascades, the map BeamNG 0.41 added, is available to switch to. The game's folder for
  it is `snowy_mountain`, so it is listed under the name players see rather than that one
- A console command that installs server plugins: `bj plugin list` shows what can be installed
  and what is installed already, `bj plugin install <id>` installs one. The ids come from
  beamjoy.net/plugins. The seven example plugins that ship inside BeamJoy are copied out of
  `api/example/` with no network at all; anything else is taken from the first zip on its
  repository's latest GitHub release, which may be a whole server distribution with the
  plugin under `Resources/Server/`: everything beside `Resources/` is left alone, and the
  plugin's folder may name its entry point whatever it likes rather than `main.lua`. The copy
  that was there is kept in
  `BeamJoyData/plugins/`, and if any part of the swap fails nothing changes. Console only: a
  server plugin runs with the server's full rights, so it is not something a permission edit
  hands out.

### Changed

- The updater's background job machinery moved into `services/jobs.lua`, shared with the
  plugin installer. One job runs at a time across both, so an update reports busy while a
  plugin install is running and the reverse.

## [2.2.0] - 2026-12-03

Server build 2508, client build 2800. Server-side, needing a deploy and a restart : the startup
entry, the swallowed-crash entry at the bottom, the server half of the stuck-vehicle entry, the
crew-leader entry, the player-distance entry, the offline-group entry, the Update half of the
vehicle preset entry, the
plugin-options entry, and both halves of the four race entries, the jumped-start entry, the recorded-times
entry, the staff-ghost entry and the arenas entry.
Everything else is client-side, so BJ.zip goes out with it.

Eight entries have a server half and a client half, and the two halves have to go out together :
the four race entries, the jumped-start entry, the recorded-times entry, the staff-ghost entry and
the arenas entry. Against the old build on the other side, a game will keep being sent splits the
new server no longer repeats, will go on waiting ten seconds for an answer the new server now
gives it at once, will add up lap times it is no longer sent, a checkpoint crossed before the
green light will be reported by the game and thrown away by the server, the editor's new
"Save, keep times" button will quietly not keep them, ghosting a player's car will do nothing at
all, and Hunter and Infected will look unavailable on every map -- the arenas now arrive as a list
a game on the old build doesn't recognise.

- **Vehicle presets built before a game update work again.** Reported directly : vehicle pools
  made on BeamNG 0.39 "aren't compatible anymore". A preset refused the very car it had just handed
  out -- a player picked the preset's own vehicle, or was given it, and was still told it wasn't
  one of the allowed ones. The game is what changes the car : while loading a configuration it
  quietly replaces any part that no longer fits its slot, drops a slot that no longer exists, and
  fills a slot the saved car never had with that slot's own default. 0.40 did all three to the
  racing seats alone -- one shared grey seat part replaced the old per-side one, its separate seat
  colour slot is gone (the colour is baked into the part now), and the new seat brings a seat
  occupant slot of its own -- and it narrowed the marker-light slots to the 5W bulb. The game says
  so itself, in the log, three lines before the mod refused the car : *"Chosen part has wrong slot
  type ... race_seat_FL ... Resetting to default"*. So a preset's saved car could never match the
  car the game actually built from it.

  A preset entry is now compared against **what this game builds from it**, resolved through the
  game's own loader -- the same code, the same directories, that a real spawn goes through. That
  holds for the next game update too, with no list of renamed parts to keep: whatever the game
  substitutes, both sides see it. Mods are covered the same way, since a model's folder is where a
  packed mod, an unpacked one and this server's own sent mods all live; a mod you don't have
  resolves to the same stand-in on your game as it does in the comparison, so your car still
  counts, and a car whose model you don't have simply never matches, as before. Nothing is resolved
  for a preset captured on the current game -- that still matches outright, at exactly the cost it
  did before -- and a race's own single required vehicle, the derby, hunter and infected pools and
  Infected's forced vehicle all went through the same gate, so all of them are fixed. Freeroam
  races resolve their nearby races a second or two ahead, while you're still driving toward the
  start gate, rather than on the frame that crosses it. **(Client-side.)**

  **Shared builds can now be brought up to date**, which the fix above deliberately doesn't do:
  matching copes with a build that spawns as something slightly different from what it stored, but
  the build itself, the file every player's game writes and the photo on its tile, still describe
  the car it used to be. A build in a vehicle preset has two new buttons beside "Retake photo" :
  **Spawn**, which puts you in that build (replacing the car you're in, so you keep your place), and
  **Update**, which replaces the build's parts, tuning, paint and photo with the car you're in,
  keeping its name, its id and its place in every preset that uses it. Update asks first, since it
  changes what every player's game spawns for that build and the car it used to be isn't kept
  anywhere. Every player's game rewrites the file by itself from there. It goes through the same
  checks a new build does, so a car using parts from a mod this server doesn't send is still
  refused, and so is one that is already another shared build for that vehicle. Spawn goes through
  the mod's own spawn wrapper like every other handout, so the vehicle cap and whatever an activity
  currently allows still have their say. **(Server-side, with a client half.)**

- **A vehicle the mod hands you no longer counts against your vehicle cap twice over.** Reported
  from an Infected round set to draw random vehicles from a preset: one player got their random
  car, correctly coloured, while the player who had started the round was left in free cam with no
  car at all, every single time -- and the same round with everyone's own vehicles was fine. Every
  handout the mod does (a race, derby, hunter or infected vehicle preset, and a delivery job's own
  car) deletes the car you have and spawns its replacement in the same instant, and the cap those
  spawns were checked against was read from the server's copy of your vehicles, which only catches
  up a full round trip later. So the car that had just been deleted was still counted: anyone
  already at their cap had the replacement refused outright and was left with nothing. It hit by
  group, not by role, which is why one player in a round could be fine while another wasn't -- the
  default group's cap is one car, and a staff member with no cap never saw it. The cap now ignores
  a car this game has already destroyed, which is what the server is about to do as well.

  Two toasts were misleading on the way: a refused handout in Hunter and Infected said your side's
  vehicles "aren't installed on your game", which is what sent the one report of this the wrong way
  round. Each now says the car couldn't be spawned. **(Client-side.)**

- **A map can hold several hunter and several infected arenas, as it already could derbies.** Both
  modes were one arena per map, with no name and nothing to choose between : a map had the hunt its
  admin had built, and building a second one meant overwriting the first. Each arena now carries
  its own name and its own saved defaults, and the editor has the same arena bar the derby editor
  has -- a picker, **+** for a new one, and a delete with a confirm. Starting a hunt or a round
  asks which arena when the map has more than one, and that arena's own defaults fill in the start
  form ; a map with a single arena looks and behaves exactly as it did. The open-lobbies list says
  which arena each lobby is on, and a lobby whose arena has since been disabled or deleted is no
  longer offered (the server refuses it either way). A running game is unaffected by any of this :
  it has always worked from its own snapshot of the arena it started on.

  **Nothing has to be migrated by hand.** The single arena a map has saved reads back as that
  map's first arena, named **"Main arena"**, and the file is rewritten as a list the first time
  anything on that map is saved. The mod's own bundled arenas are unchanged, and a map that was
  already seeded from them stays seeded : an arena an admin deleted doesn't reappear. A legacy
  BeamJoy Free import still brings in the one arena BJI has per map, under that same name, so
  re-importing replaces it instead of stacking up copies.

  Deliberately not copied from derby : a hunter or infected arena gets no world marker and no Big
  Map pin. A derby arena is a place you can drive to ; a hunt covers a whole map, so there is no
  one spot to pin it to. Also unchanged : several hunts can still run on one map at once, as they
  always could. **(Server-side and client-side: both halves go out together.)**

- **Saving an edited race no longer always throws its recorded times away.** It always did, on
  both boards, and the only say you had in it was not saving. The reasoning still stands -- gates
  and layout can change under a saved race, and a time set on a course that no longer exists isn't
  comparable with one set on this one -- but it isn't always true, and renaming a race or nudging
  one prop cost it every lap anyone had ever set on it.

  The confirmation now asks, as two answers rather than one : where there is actually something to
  lose it offers **"Save, keep times"** beside **"Save, clear times"**, with Cancel where it
  always was. Both go ahead with the save, so neither belongs behind Cancel ; the clearing
  one is the red one, and is what every save did before this was a choice at all. It also says what
  the choice turns on -- keeping them only means anything if the course itself hasn't moved. The
  times are never sent to a game in the first place, so the server does the keeping, from the copy
  it already holds, and a save arriving with a leaderboard in it is ignored as it always was. A
  race with no times to lose asks nothing new. **(Server-side and client-side: both halves go out
  together.)**

- **The game's own checkpoint and countdown sounds, for anyone who wants them.** Off by default,
  under **Settings > Races**. On, the countdown ticks -- one sound per light of a lights start, or
  per number of a plain one -- the green light gets the game's own "go", and each checkpoint you
  cross yourself gives the ping the game's own time trials use. A passive run's checkpoints sound
  the same way ; it has no countdown of its own to sound, since it starts by being driven through.

  The ping is played where the car went through the gate, not where the server agrees it did a
  round trip later, so it lands with the car rather than a tenth of a second behind it. It is your
  own crossings only : a field of thirty-two would otherwise be a field of thirty-two pings.

- **The config window's background can be made solid, or taken away entirely.** A number in its
  title bar beside minimise and close ; each click takes it up 20 %, from the 60 % a window starts
  at to fully solid, then to nothing at all and round again. Remembered per window, per player,
  the same way each window already remembers where you put it and how big you made it.

- **The race editor's list of races has a search box, a filter and a sort.** It was one flat list
  in whatever order the server held them, which is fine for the eight races a fresh map has and no
  use at all by the fortieth. The search box matches a name or whoever made it ; the filter narrows
  to your own, to grid or passive, to loopable, to the ones that also run from freeroam, to the
  ones with a pit lane, with props, or with times already set on them ; the sort is by name, newest
  or oldest. Searching finds nothing where there is nothing rather than looking like the races
  went missing. The same toolbar the race picker in the main window already has, deliberately : the
  two lists of races a player meets shouldn't behave differently.

- **A binding for the editors' move / turn handles.** **T** by default -- the game leaves plain T
  free, it only ever uses it with a modifier -- beside the Shift+J focus one, and rebindable in the
  game's own controls menu like any other. It switches the handles
  on whatever is selected between moving it and turning it, in every editor at once -- races,
  props, pit boxes, hunter, infected, derby, safe zones, the freeroam editors -- because they all
  already share one notion of which tool is in hand. It does nothing while nothing is selected,
  rather than quietly changing a tool you can't see. Scale stays on its button : only the safe-zone
  editor has one, so a three-way cycle would strand everything else on a tool it doesn't draw.

- **Staff can ghost a player's car, and so can a server plugin.** A **Ghost** button in the player
  list, in the same row as freeze, engine, launch, explode and remove -- and at the top of the
  menu a right-click on the car itself opens, above Spectate, which is the quicker way to reach the
  car you are already looking at : no collisions, see-through for everyone, until it's turned off
  again. For a car wedged where it is ruining someone else's run, or a player who needs to be got
  out of the way without their car being taken off them.

  A ghost belongs to the game that owns the car -- which is exactly why nobody could ghost anyone
  else before now -- so the server records it and the owner's own game applies it, under a reason
  of its own. It therefore adds to whatever else is already ghosting that car (a countdown, a pit
  lane, a safe zone) instead of fighting it, turning it off never un-ghosts a racer who should
  stay ghosted anyway, and it survives a reset, a respawn and a rejoin until someone turns it off.
  Plugins get the same thing as `players.ghost`. **(Server-side and client-side: both halves go out
  together.)**

- **A plugin's option can hide another one.** `showIf` on one of a plugin's race options, config
  tab options or on a whole section of them : the id of another option of its own and what that
  one has to be (`{option = "gate", isNot = 0}`, or `is` with a value or a list of them). The
  start menu can go by an option only the race editor draws, which is the point of it -- a rule
  belonging to something built into a track then shows up only on the races that have it. Only
  the drawing changes : a hidden option keeps its value, the plugin is still given it, and it
  comes back exactly as it was the moment the condition holds again. A section whose every option
  is hidden isn't drawn at all. A condition naming an option that doesn't exist, or naming itself,
  is refused when the plugin registers rather than quietly never showing.

  **The `BJRallycross` example uses it** (reported : it asked about joker laps on races that
  haven't got one). A race whose "Joker gate" is 0 has no joker lane, and its four joker rules --
  how many are required, the penalty for a missing one, which laps it may be taken on, whether
  extras cost the same -- are no longer put in front of anyone for it. In the start menu, where
  the gate itself is never drawn, the whole "Joker lap" section goes with them, so starting an
  ordinary race no longer asks about a joker lap it hasn't got. **(Server-side, with a client
  half. Unlike the entries above, either half works alone : whichever side is old, every option is
  simply drawn as it was before.)**

- **A plugin can ask how far apart players are.** `players.distance`, for two players or for a
  list of them in one call, answering every pair. In metres, from the server's own copy of where
  every car is rather than from anything a game claimed, which is the whole reason to ask the
  server : it's the same measurement every proximity check in BeamJoy already makes. An answer is
  left out rather than guessed when the server genuinely doesn't know yet, so a plugin can tell
  "don't know" from "right on top of each other". **(Server-side.)**

- **A gate crossing gets an answer of its own now, instead of the whole field's standings.** One
  message was doing two unrelated jobs : confirming *your* crossing to you, and telling everyone
  where everyone is. So the small urgent one went out at the large one's size, the large one went
  out at the small one's frequency, and because both grow with the number of cars the cost of the
  pair rose as the product of the two -- thirty-two cars crossing twenty-five gates a lap is about
  fourteen crossings a second, each one a full standings table sent to all thirty-two of them.

  They are two messages now. A crossing is confirmed to the one racer who made it, small and a
  fixed size, carrying only what the crossing changed about their own row -- and that is what the
  game arms your next gate from, so it is the half that has to be prompt. Where the field stands
  goes to everybody on its own timer, a little over three times a second. Anything bigger than
  progress -- a finish, a retirement, a start of your own, a pit pass ending, the session itself
  finishing -- still sends the whole session the instant it happens, so the finishing order is
  never late and a photo finish is called at once. Positions on the HUD can now be up to a third of
  a second behind in the last corner of a very close finish ; the result itself cannot change,
  because it is worked out from the lap times the server recorded, not from the standings anyone
  was shown.

  A crossing the server **refuses** is also said out loud for the first time. Every refusal used to
  return in silence, so "refused", "still on its way" and "lost" were the same thing on the wire,
  and the game's only recourse was to hold the gate it had guessed for a full ten seconds before
  giving way. Told outright it realigns in one round trip -- 115 ms, measured. The silent refusal on
  a **branching** race is written to the server log too : that was the one remaining place a racer's
  crossings could be thrown away for a whole lap with nothing recorded anywhere, the same condition
  that made the gate report below take a log reconstruction to diagnose. Whether an update is a
  crossing's or the whole session's is also a field the server sets now, rather than something the
  game worked out from `settings` happening to be absent. **(Server-side and client-side: both
  halves go out together.)**

- **Lap times and sector bests are no longer resent to every other player on every gate crossing.**
  The entry below cut each racer's per-lap sector breakdown down to the lap that had just closed.
  The two fields beside it -- every lap time, and each racer's own best in every sector -- were
  still going out in full, to everyone, on every crossing, and they grow for as long as the race
  runs in exactly the same way.

  Nothing drawn live ever read them. The standings wanted three numbers out of them (laps done, the
  last lap's time, and the race time) and the fastest-sector "purple" wanted one table for the whole
  race rather than one per racer : all four are worked out on the server now and sent as plain
  numbers. The history itself is what the results panel reads, and that is a thing you open, so it
  is left out of the frequent message and carried by full updates instead -- with a crossing's
  update promoted to a full one whenever the history has gone five seconds unsent. So another
  racer's lap breakdown is never more than five seconds old, your own stays live because your own
  crossing confirmation carries it, and the panel keeps the complete table it has always had rather
  than gaining a loading state and a way to fail.

  Done by *leaving out* three named fields rather than by listing what the HUD draws, deliberately :
  a list of what to keep would also have dropped the labels server plugins put beside every racer's
  name, and would have gone on dropping anything added later, silently, showing a blank label to
  everyone but yourself. **(Server-side and client-side: both halves go out together.)**

- **Your own pit box's outline is out of the way by the time you reach it.** A box is marked out by
  an upright outline, which is what picks yours out of the row as you come down the lane -- but it
  was still standing there as you nosed into it and as you sat in it, straight across the view out
  of the car. Making it lower helped and wasn't enough. It now stands at full height from about 14 m
  out, shrinks into the ground as you come up to it, and is gone from about 5 m in -- roughly where
  your nose reaches the box -- leaving the striped floor, still in your own colour, to show you
  where to stop. The other boxes in the row and the race editor's are unchanged. **(Client-side.)**

- **Required pit stops are a phase's own rule now.** The number of stops was the event's, so an
  event in phases asked for the same stops in practice and qualifying as in the race, which is
  nobody's idea of a practice session. Each phase has always been able to set its own, so the event
  simply stops asking for any of its own : a phase left on "as the event" requires none, and the
  start menu's Required stops only appears for a race run without phases. The penalty per missing
  stop stays the event's, set once for all of it, and shows as soon as any phase asks for a stop.
  **(Client-side : the server already took required stops per phase.)**

- **A checkpoint crossed before the green light of a lights start counted for nothing, and cost the
  jumper the rest of the lap.** A lights start hands your car back as the first light comes on,
  several seconds before the green : that is what makes jumping the start possible at all, and what
  the jump-start penalty is for. Checkpoint detection only began when the race formally started, so
  a jumper's first checkpoint was never reported, the server stayed a gate behind them, and it then
  refused every crossing that followed until they came back round to the one that went missing --
  the same lost-lap cascade as the gate entry below, reached a different way.

  The checkpoints are armed from the first light now. A crossing before the green is credited at
  zero on the clock, so nobody buys time by going early, and that first lap is left out of best lap
  and best sectors the way a lap the pit lane touched already is : part of it was driven before the
  clock started, so its splits would stand as records nobody racing properly can match. The plane
  signs the countdown gathered are also kept across the green, so a car half-way through a
  checkpoint as the lights go out doesn't lose it. **(Server-side half:)** a crossing reported
  before the green is now proof of a jump start in its own right, so the penalty no longer rests
  entirely on the jumper's own game remembering to report it. **(Server-side and client-side: both
  halves go out together.)**

- **Your own trailer could stay see-through and unable to collide with anything for the rest of the
  session, the moment you hitched it up.** Reported as a trailer ghosted after a respawn that never
  came back once it was attached. A car is ghosted for a few seconds after it spawns or resets, and
  only turns solid again once nothing is close enough for that to launch both of them. A vehicle
  with something on the hitch skips that check entirely, because a trailer's own bounding length
  overlaps whatever it is towing or towed by and the check would never pass.

  That exemption asked the game for "the trailers attached to this vehicle", and the game's walk
  only ever descends through the *active* half of a hitch -- the ball or fifth wheel on the towing
  vehicle. Every trailer's tongue is the passive half (`tag`, not `couplerTag` : checked in the
  utility trailer, the caravan, the cargo trailer and the semi trailer), so the walk finds the
  trailer from the truck and finds nothing whatsoever from the trailer. The truck was exempt ; the
  thing it was towing never was, and with the truck sitting right in front of it the clear could
  never succeed -- it retried every 200 ms, forever. It now reads the game's own coupled-vehicle
  adjacency, which is written from both ends of a hitch, so both ends are exempt.

  A second fault in the same place : once the ghost timer's own last-resort clear had given up
  waiting for a gap and forced the matter, the next ordinary tick replaced that forced retry with an
  unforced one, and the car went back to waiting on the full configured clearance for good. The
  forcing sticks to the vehicle now until it really is solid again.

- **A crew leader who dropped out and rejoined came back as an ordinary member of their own crew.**
  While a leader is offline the crew is handed to an online member so that it isn't left without
  one. That hand-over was permanent, so reconnecting left the crew in a stand-in's hands with no way
  back short of being promoted again by them. A crew now remembers whose it is -- whoever made it,
  or the last member a leader deliberately promoted -- and hands it back to them within a second of
  them rejoining, while a stand-in only ever holds it for as long as they are away. Leaving or being
  kicked is still final : the crew changes hands for keeps then, and whoever takes it owns it.
  **(Server-side.)**

- **The delivery HUD's Unstuck and Abandon buttons are reachable without the Focus control, behind
  an Actions button.** They appeared only once the Focus control was pressed, so a player who never
  bound it or never found it had no way to reach either of them during a job. The HUD now carries
  the same always-visible Actions button the race HUD has, with the Focus control's own binding
  shown beside it : a click opens the list without taking the pad, the Focus control still opens it
  and gives it the pad, and the list has a Close of its own so a mouse can get back out again.
  **(Client-side.)**

- **Race updates stopped being sent the instant they were ready, partway through every busy
  race.** Found while working out why the gate replies in the entry below were occasionally
  seconds late instead of milliseconds. The server has a fast path for small messages -- under
  4000 bytes with nothing queued ahead, it goes straight out -- and everything else joins a
  pacing queue that drains on a 100 ms timer behind a send budget and a 64 KB in-flight window
  whose acknowledgement timeout is three seconds.

  Every racer's **per-lap sector splits for every lap so far** were going out in full on every
  single gate crossing. Measured against the real field list, that is about 40% of each racer's
  row, and it pushes a six-car update past the 4000-byte line at around **lap 5** of a 25-lap
  race -- after which every update for the rest of the race takes the slow path. Two cars don't
  cross it until lap 34, which is why small sessions never showed this and the busy ones did.

  A gate crossing's update now carries only the lap it just closed, and the game adds it to the
  splits it already has. Every full update -- joining, starting to spectate, any state or phase
  change -- still carries the complete set and replaces what's held, so a phase reset shortens it
  properly rather than leaving the previous phase's laps behind. A six-car, 25-lap race now stays
  on the fast path from start to finish (the update stops growing past it until lap 28), and a
  four-car one until lap 81. **(Server-side and client-side: both halves go out together.)**

  The other modes were checked for the same thing. Hunter, Derby and Infected track only counters
  (waypoints reached, wrecks, damage, tag count) and Deliveries and Bus build their lists fresh
  per push, so their updates are bounded by how many players are in them and not by how long
  they've been running. Races were the only mode where a payload grew with time.

- **A race gate you drove through could go uncounted, costing you the whole lap, with nothing in
  any log to explain it.** Found from a live report of a 25-lap race : *"a gate would not register
  every 2 laps, and the gate that failed would move back one gate each time so it would slowly
  move around the lap"*, and no error on the server. That player finished 7 laps down.

  On a normal (non-branching) race the game watches exactly one gate at a time, and it used to
  take which one purely from the **server's** echo of your last crossing. Detecting a crossing
  needs the previous frame's distance to the gate's plane, so a gate that only becomes the watched
  one *after* you are already past it can never be detected on that lap. Nothing is sent, the
  server never hears of it, and no error is logged anywhere, because nothing failed -- the
  crossing simply never happened as far as the mod is concerned. The server then refuses every
  later gate until you come back round to the one that went missing, which costs a full lap, and
  the lap counter doesn't move either. From the car it looks like one gate not working, and
  because the next loss lands somewhere else it looks like the broken gate is walking backwards
  around the track.

  Measured in that player's own game log : the echo normally comes back in **115 ms**, and is
  under half a second 98% of the time -- but in 3 reports out of 445 it took between 5 and 13
  seconds, and in every one of those where the car was still moving, the next gate was lost. The
  recovery took *exactly* one clean lap each time, to within 0.2 s, which is how we know the game
  itself never stalled : the car was driving normally the whole way round, just watching the wrong
  gate.

  The game already knows which gate it reported, so it no longer waits to be told. It moves on to
  the next gate the moment it sends one, and the server's reply still has the final word : it
  reconciles as soon as it arrives, and a crossing the server genuinely refuses hands control back
  to the server's own count. Transit time can now be as bad as it likes without costing anyone a
  lap. **(Server-side half:)** the server's refusal of an out-of-order gate was itself completely
  silent, so a racer could spend a whole lap having every gate thrown away with nothing written
  anywhere ; it is logged as a warning now, with who, which gate, which was expected and when.

- **"Always take the driver's seat" is now a setting under Settings > Vehicle, off by default.**
  BeamNG 0.40 lets a player sit in any seat, and walking up to a particular door and pressing enter
  seats them at *that* door deliberately. BeamJoy used to override that every slow update, in the
  player's own car, whether or not they meant it. It is now something you opt into. Saved on this
  PC, and it has never applied to a seat you take in someone else's car.

  Off, a passenger claim in your own car is still awkward inside a game mode : a passenger presence
  takes the driving action maps away, and seat switching is refused for as long as
  `toggleWalkingMode` is blocked in the action filter -- which every mode here does for its whole
  duration, to stop players walking away mid-event. That is a trap of BeamJoy's own making and
  wants fixing on its own terms (let a player change seats inside their car while still being
  unable to leave it) rather than by overriding every claim. This toggle is the stopgap until then.

  The forcing itself was also simply broken, and is fixed for anyone who turns it on. Reported
  from a test session : "right hand drive cars spawn occupant + driver camera in back left seat".
  The seat figure and the first-person camera both follow the seat the game's occupant system has
  claimed for you, and `ensureOwnVehicleDriver` is what puts that claim back on the driver's seat
  when one of 0.40's fallbacks lands it elsewhere. It couldn't :
  - it moved the player with `gameplay_seatOccupants.requestEnterSeat`, which refuses every seat
    *switch* while the player may not leave their seat -- and "may not leave their seat" is
    `gameplay_walk.canSetWalkingMode`, false whenever `toggleWalkingMode` is blocked in the action
    filter, which every game mode here does for its whole duration (races, derby, hunter, infected,
    the bus run, deliveries, pursuits). In a race -- the one place that spawns a car and seats the
    player in the same tick -- the correction could never happen at all. It now uses `setOccupied`,
    the primitive underneath that call : no walking check, and it still clears the player's other
    seats, sets the presence, re-applies the meshes, re-syncs the driving action maps and moves the
    camera.
  - and it then set the permission mode to "unrestricted" whether or not the seat had actually
    moved, while its own next run bailed out on `permissionMode ~= "passenger"`. One failed attempt
    and the wrong seat was permanent. The seat is now checked on its own, whatever the mode says,
    and only a mode that is really wrong gets written.
  - the driver's seat is also read straight from the car's own data now (the slot that declares it,
    else the side its driver camera sits on, which is what makes a right-hand-drive car's "FR" its
    driver's) instead of through `getSeats`, which rebuilds the whole parts tree and copies every
    seat's action maps : this runs once a second, in a car that is almost always fine.
- **Removing another player's car from the vehicle selector asks the server instead of deleting it
  here.** Reported as a car that isn't on one client's screen but is on everyone else's. BeamMP
  only tells the server about a vehicle its client destroys when that vehicle is the local player's
  own (`MPVehicleGE.onVehicleDestroyed` sends its `Od` packet inside `if vehicle.isLocal`) ; for
  anyone else's car it marks its own record deleted and sends nothing. So removing someone else's
  car locally took it off that one screen and nowhere else -- it went on living on the server, in
  its owner's game and on every other client, and nothing ever sent it back. The selector's remove
  now sends the same `deleteVehicle` request the player list's own Delete action sends, so the
  owner's game does the deleting and BeamMP tells everyone ; and, like that action, it is offered
  to staff only.
- **A car that is stuck on everyone else's screen can now actually be deleted (server-side).**
  Follow-up to the same report : "when I used the vehicle selector delete on the duplicate vehicle,
  it left it with a grey sphere as if it were still there on the server. when I tried to use the
  staff options to delete that vehicle, it was not able to delete that vehicle." The grey sphere is
  BeamMP's own `blobColorDeleted` marker -- it draws one for any vehicle it still knows about whose
  local copy is gone -- so the sphere was the game saying, correctly, "still on the server, not
  here". Two separate things then stopped staff removing it :
  - the server's `deleteVehicle` and `deletePlayerVehicles` only *asked the owner's client* to
    delete the car, and that client can only make the deletion stick while it still has the object
    (BeamMP sends its removal packet solely for `isLocal` vehicles). A car no client can see any
    more was therefore unremovable by design. Both now call BeamMP's own
    `MP.RemoveVehicle(playerID, vehicleID)`, which removes it at the server and propagates to
    everyone with no client's cooperation, and drop the server-side record themselves rather than
    waiting for an `onVehicleDeleted` that may never come.
  - and on the client, the player list's vehicle actions indexed `targetVeh.veh` -- this game's
    local copy -- without checking it existed, so `delete` threw on `targetVeh.veh.isLocal` in
    exactly the one case the action exists for. Deleting is a server request and needs no local
    copy at all ; `focus`, which genuinely does need one, now returns quietly instead.

  This is also the likeliest cause of the "teleports still not working sometimes" in the same
  report : teleporting to a player resolves their current car in *this* client's vehicle list, so a
  player whose car this game has dropped was simply not findable, and the button did nothing. That
  path now warns instead of failing silently (see the entry below), and the car should no longer be
  droppable in the first place.
- **Teleporting to a player lands beside them, not on top of whatever is above them.** The teleport
  left `setVehiclePositionRotation`'s `cling` on, which re-snaps the car to whatever a ray from
  10 m up hits first : a player under a bridge, in a tunnel, under a gas station awning or in a
  multi-storey put the arriving car on the roof of it. From the button that looks like the teleport
  did nothing. The destination needs no snapping -- it is another car's position, so the ground
  under it is already right -- and `safeTeleport` still settles the car there. Same fix races and
  hunters already carry for their own placements.
- **A group can be set on a player who isn't connected, from the console or in chat.** Direct
  request : `bj whitelist add` already takes the name of someone who has never been on the server,
  while `bj group` and `/setgroup` answered "player not found" for anyone not connected right then,
  so promoting someone who had just logged off meant waiting for them to come back. Both look the
  connected players up first, exactly as before, and then the player database, read the same way :
  the name exactly, else the one name that is it in another case, else every name holding it, with
  the same ambiguity list when more than one could be meant. Plain text, never a Lua pattern, so a
  name with `-`, `(` or `%` in it is found like any other. Only the folder's file names are read,
  never the records themselves.

  **They must have joined this server at least once**, which is the whole condition : a group is
  stored on the account, so a name nobody has ever played under would be a group given to nobody.
  It is also why the whitelist can take a name BeamJoy has never seen and this can't -- a whitelist
  is a list of names and nothing else. The not-found line says so now instead of only listing the
  connected players.

  Nothing else changes. `setGroup` itself has always read an offline record, which is why the
  Database tab's group dropdown already worked on anyone in it ; the group hierarchy and the
  SetGroup permission are checked exactly as they were ; and every other chat command stays
  connected-only, since kick, freeze and teleport have nothing to do to a player who isn't there.
  **(Server-side.)**

- **A crash while handling a message from a player is no longer swallowed in silence
  (server-side).** Every message a game sends -- a race gate crossing, a pit action, a chat
  command, a settings change -- is dispatched inside a protected call, and the error that call
  caught was assigned to a local variable and then dropped, with nothing logged anywhere. A crash
  in any handler was therefore indistinguishable from the message never having arrived : the
  action simply did not happen, and the server console said nothing about it at all. Found while
  chasing a live report of a race gate that would not register, with no error in the server logs
  to explain it -- which is exactly what this blind spot looks like from the outside, whether or
  not it turns out to be the cause in that case. The event, the player who sent it and the stack
  it was thrown from are now logged as an error, using `xpcall` so the stack is captured while the
  failing call is still live rather than after it has unwound. Passing the error on to that player
  as a toast is still to do, and is still marked as such.
- **Startup : the bundled races are parsed once a boot instead of three times over.** The server
  console logged `'onInit' in 'BeamJoyServer' failed to execute in time and was not waited for`
  right after the server was marked as running, with BeamJoy's own "Loading" and "loaded" lines
  about six seconds apart. BeamMP waits five seconds for a plugin's `onInit`, then logs that and
  carries on without waiting, so the server was reported up while BeamJoy was still starting.
  `dao_bundled.get` reads and parses its file on every single call, in pure Lua (`utils/jsonOld`,
  since BeamMP issue #348 rules out `Util.JsonDecode`), and three passes run over every map on
  every boot - `renameBundledRaces`, `seedBundledRaces` and `mergeBundledProps` - so the same
  ~14 MB of bundled race JSON was parsed three times, `west_coast_usa`'s 3.3 MB among it. Measured
  with the real parser over the 14 maps shipped here, that was 4.4 s of the 6 s. Each map's file is
  now parsed at most once per boot, held only while those passes run and dropped straight after
  (all 14 at once measured 18.7 MB, against 3.9 MB for the largest single map). A bundled course
  update no longer re-parses its map's file either : up to 12 more parses on the first boot after
  an update. Nothing about what gets seeded, renamed, de-duplicated or merged changes - the passes
  run in the same order over the same data, they just stop re-reading it.
  - Not a regression from 2.1.x : the bundled races have been this size since 2.0.0. The per-race
    ledger checks already stopped the *work* from repeating, but they are tested after the file has
    been parsed, so the parse happened regardless.
  - Still open, as a second stage : a file that a boot found nothing to do for doesn't have to be
    parsed at all, since `dao_bundled.sync()` already compares bytes and so knows exactly which
    files changed. That would take a steady-state boot to near zero. See TODO.md.

## [2.1.1] - 2026-11-13 - Pits ready: the pit lane's speed checked by the server

Server build 2497, client build 2785 (unchanged from 2.1.0 : this release's only code change is
server-side).

- **Pits : the pit lane's speed limit is now the server's to check** (from the pit system's security
  review of 2026-10-28, the last thing holding pits back). Both of the existing checks were the
  racer's own game's word : the speed reported at PIT IN, and the game's own limiter that holds the
  limit. The only server-side check was the transit one - through the lane quicker than its straight
  length at the limit - which a curved lane leaves plenty of slack in, since a curved lane is longer
  than the line between its ends. So a modified game could speed through part of the lane and the
  server would never know. `watchPitStops` already reads BeamMP's own positions every 100 ms for
  racers in the lane, for the standing check ; it now reads their velocity too, and a car seen over
  the limit plus the tolerance for more than a second costs the entry speed penalty, once a pass, as
  the transit check does. A second is deliberate : BeamMP's updates lag and jitter, and a car tipped
  off a kerb or shoved can read fast for one sample. Only vehicles near the lane are measured, and
  of those the fastest - a player's name is on everything they own, so a car left at the lobby or a
  trailer parked elsewhere would otherwise have been a candidate. Nothing is measured while the car
  stands in its box or is under tow. *(server only)*
  - **Tried in game and working**, which was the other thing holding pits back : the boxes show only
    once you're through PIT IN and are gone after PIT OUT ; a stop with no refuel and no repair takes
    no time, which is what it's meant to do (the stop still counts and you leave at once) ; a stop
    with fuel and a repair ; and the lane's speed watched by the server. The experimental tyre
    changes keep their own known issue and their own switch, so they stay off by default.

## [2.1.0] - 2026-11-13 - Race phases, new start types, BeamNG 0.40 fixes, every language filled in

Server build 2496, client build 2785 (main got its own 2749, 2751, then 2752 for the 2.0.1 release).

- **Every language is up to date, and the server speaks all thirteen.** The client has shipped 13
  languages and the server only 8, so Japanese, Korean, Russian and both Chinese players read the
  server's own messages - joins, kicks, votes, command replies - in English. They have their files
  now, and every language on both sides is filled in against the current en-US.
  - `Tools/translate.py --add-missing` gives any language in the list a file in a group it's
    missing from, then fills it. The script also re-adds the client's locale files to `BJ.zip`
    at the end (`--no-zip` to skip) : a run used to write into `Client/BJ/beamjoy_locales/` and
    stop there, so the translations never reached the game.
  - **Fix : a literal brace could come back as a placeholder.** "A nickname is {min} to {max}
    characters, without { or }" lost the spaces inside "{ or }" in Simplified Chinese, which turned
    two braces the player is meant to read into a `{or}` the game would try to fill. A brace
    standing on its own is now sent as don't-translate, like `{name}` itself, and the one string
    this had already caught is fixed. `--check` reads every file against en-US and is what found
    it. *(server and client)*

- **A long translation broke the leaderboard's buttons, and cut-off text says what it says now.**
  Reported from Italian, with screenshots. The section picker down the left of the leaderboards
  (Races, Deliveries, Derby, Drift, Drag) is a row of five buttons that could neither shrink nor
  wrap, so a language whose words are longer than English pushed the last of them out of the 20em
  sidebar and across the board beside it. They take a second row now, which only happens when they
  wouldn't have fitted anyway - the same for every other segmented row in the mod. The column heads
  above the lists cut themselves off rather than push "You" off the edge.
  - **Text the layout has to cut off says what it says in full** when you point at it : a race or
    spot's name, a board's line, a player's name, a column head. One listener for the whole of
    BeamJoy's UI, which measures only what's under the pointer and only while you hover, so nothing
    is measured per frame. A tooltip something set deliberately (the settings rows' own) is never
    replaced, and the one it adds goes away again when the text fits - a wider window, a shorter
    language. *(client)*

- **A reset speed limit for races.** Requested: a tickbox and a speed. With it on, resetting or
  recovering is only allowed below that speed, so a reset can't be used as an airbrake - press it
  mid-crash and you keep the crash. It sits with the reset penalty in the start form, the lobby's
  "Change settings", a race's own defaults in the editor and as a per-phase rule, and like the
  penalty it's hidden whenever "No respawn" is the strategy, since every reset type is already
  blocked outright there. Off by default, so nothing changes for an existing race. A refused reset
  says so on screen instead of the key quietly doing nothing, and every way of asking for one is
  covered - the hold-to-rewind recover, the physics resets, recover to last road, drop at camera,
  and the pause menu's own Repair and Flip upright buttons, which reach past the input filter
  entirely. Hunter and Infected have had the same gate for a while at a fixed 7 km/h; a race's is
  the host's own number, since "only when you're stopped" and "anything under 40" are both
  reasonable rules and only the host knows which they want. *(server and client)*

- **A Hunter's parked car could give the fugitive away.** Reported: with the reveal distance set
  to 150 m the fugitive kept getting shown for a few seconds at a time while the nearest hunter was
  200-500 m off, over and over, with no reset or checkpoint involved. The proximity check walked
  every vehicle on the map and took the nearest one belonging to a hunter - and a player's name is
  on everything they own, so the car they arrived in and left at the lobby, a trailer, a walking
  unicycle or any traffic they spawned all counted as "the hunter being right there". Each hunter's
  own driven car is what's measured now. The same stray vehicles could hold the fugitive's reset
  lock shut, and the same loose lookup decided which of the fugitive's vehicles got hidden from the
  minimap and which one a hunter's GPS pointed at - picking a trailer there left the car they were
  actually driving on the minimap. A reveal now also names its trigger and the distance behind it in
  the log, since from outside the fugitive's own client a wrong reveal looks exactly like a right
  one. *(client)*

- **The activity overlays can be moved to any corner.** Requested. Every one of them - the race,
  bus, drag, derby, hunter, infected, delivery and drift zone panels - hardcoded the same top-right
  corner in its own stylesheet, with the pit menu pinned beside the race HUD and a server plugin's
  panels stacked on top. Settings > Menu gains "Activity overlay position": a corner for the whole
  cluster, plus a gap from each edge for clearing whatever else you keep there. They all read the
  corner from one set of CSS variables now, so the choice applies the moment it's made, with no
  activity running and nothing to restart. A plugin's panel keeps whichever corner the plugin put
  it in; one that never asked for a corner follows the player's, so it still sits with the panels
  it stands in for. The pit menu used to be placed flatly "to the race HUD's left, level with its
  top", which from a left-hand corner would have put it off the side of the screen - it measures
  which side has room now, and hangs from the same edge the HUD does. Kept on this PC, like the
  sidebar's position and the race HUD layout. *(client)*

- **Teleporting to a player could quietly teleport you to yourself.** Reported as "admin can't
  teleport to owner", which turned out to have nothing to do with permissions - teleport isn't
  rank-gated at all. A player's current vehicle was looked up by its `remoteVID` alone, and that id
  is the car's number in its *owner's own* game, not an identity: two games loading the same map
  hand out nearly the same ids, so another player's car routinely shares its number with one of
  yours. The lookup took the first numeric match out of the vehicle table, which could be your own
  car - and teleporting you onto your own car is indistinguishable from the button being ignored.
  Every lookup of this shape now matches the owner as well: "Teleport To", the "Teleport From"
  summon and the `/tp` command (one shared path), the player list's spectate/focus action, which
  could focus your own car instead of theirs, and a bus run's mirroring, which could mirror
  somebody's route onto the wrong bus. Teleport also stopped failing in silence: it now says when
  they aren't in a vehicle, when you aren't in one yourself, and when their car has no copy in your
  game - usually a vehicle mod you don't have, which BeamMP never spawns. That last one no longer
  burns a non-staff player's 30 s cooldown on a teleport that couldn't have worked. *(client)*

- **Drift spots run either way now.** Requested, after checking how the game's own freeroam drift
  spots do it: those are authored as two lines, whichever one you cross starting the run and the
  other ending it, with one shared highscore between them. BeamJoy's were one-way - both gates only
  counted a car passing the way the route faces, so running a spot backwards did nothing and needed
  a whole second spot with its own leaderboard. The route's two ends are now exactly those two
  lines: cross either one and the run starts, the gate at the other end ends it, and both
  directions share the one board. Each gate draws an arrow both ways in the editor, and the two end
  rows read "Start / finish" instead of one of each. A spot that only works one way gets its "Both
  directions" toggle turned off; every spot already saved reads as two-way, so they all gained a
  direction. *(server + client)*

- **Pre-assigning an Infected player as infected now actually takes, and says so.** Reported: the
  button did nothing and the round still drew its infected at random. The pre-assignment was stored
  under the playerID exactly as it arrived over the wire, and read back under the roster's own
  integer id - two keys that don't always match, so the lookup found nothing and the random draw
  quietly took the whole decision. The roster now marks a pre-assigned player ("Starts infected"),
  clicking again cancels it, and more pre-assignments than the round's infected count raises that
  count to fit them rather than dropping the extras - up to the arena's infected spawns, and never
  so far that nobody is left to survive. *(server + client)*

- **Hunter can let one side repair at garages, and not the other.** Requested. "Allow fuel stations
  & garages" is now two settings underneath it: who may refuel, and who may repair, each of Both,
  Fugitive only, Hunters only or Nobody. Both default to Both, which is exactly what the toggle did
  on its own, so nothing changes until you narrow one. A side that may repair but not refuel still
  sees the garage on the map. *(server + client)*

- **East Coast USA's races, tidied up, and your times kept.** Eight of them get their props cleaned
  up; "Street Stage" has its grid moved back onto the road, and "Street Course (reverse)" gets a
  stray gate put back where it belongs along with the seven grid slots it was missing. A server that
  already has these races takes the fix on its next start **and keeps its recorded times** - no lap
  on any of them is run differently than before, so throwing a leaderboard away for it would be the
  bigger loss. A race you've edited yourself on your own server is overwritten by this, as a shipped
  course fix always is. *(server, needs a restart)*

- **Saving a race no longer says a race with that name already exists when it's the same race.**
  Reported. The races BeamJoy ships with could be added to a server a second time, under new ids,
  leaving two of each: each one then counted as the other's duplicate name, so neither could be
  saved from the editor. The cause was the check that stops two races sharing a name - it skips the
  race being saved itself, told apart by its id, and a race arriving from the bundled set still
  carried the id it ships under, which on a server set up from scratch is the id its own copy
  already has. So the check skipped the very race it was about to duplicate. Fixed, and every extra
  copy already on a server is removed once, on the next start: only an exact extra copy with no
  recorded times goes, and the original keeps its id, times, settings and props. Two races an admin
  named the same on purpose, and any copy since edited or driven, are left alone. *(server, needs a
  restart)*

- **A rejected race save no longer prints the whole race to the server console.** Reported: "when I
  save a race it floods the server log". A refused save dumped the submitted race in full, which is
  hundreds of lines of gate, grid and prop coordinates, burying the console and the log file. It
  logs the reason and the race's shape - name, mode, and how many gates, start positions and props
  - which is what actually diagnoses it. *(server)*

- **No more repeating freeze in one particular spot.** Reported: "often times in the same spot it
  would freeze briefly and the lua usage would spike, and the camera ring hud would show in the top
  left". Parked cars are kept clear of bus stops two ways - never park one in a stop, and remove
  one already sitting in a stop - and the two disagreed. Choosing a place measured the parking bay
  marker; removing a car measured the car itself, which doesn't sit exactly on its marker. So a bay
  just outside a stop could pass as free and then place a car just inside it, which was promptly
  removed, replaced in the same handful of bays, and removed again - once a second, forever, each
  turn costing a spawn and a camera reset. Removal is now limited to a car genuinely inside the
  stop, leaving the parking buffer as breathing room between the two. *(client)*

- **Opening the vehicle selector no longer hitches.** Found while profiling: this mod checks
  whether you are allowed to spawn each vehicle, and the selector asks that question once for
  every tile in the grid - over fifteen hundred of them on a stock install, every time the grid is
  built or you type in its search box. Each question re-read your rank from scratch, so the same
  answer was worked out thousands of times over in a single frame, which measured as a visible
  stutter. The answer is worked out once now. *(client)*

- **Less work repeated behind the scenes, every second of play.** Found while profiling: reading
  one of this mod's own saved settings searched the whole list of setting names to find out where
  that setting lived, every single read. The nametag colours alone are read six times a second, so
  that search ran constantly and threw away a steady stream of short-lived memory, which is what
  makes the game pause to collect it. The lookup is direct now. *(client)*

- **A small stutter every five seconds is gone.** Spotted in the performance graph as a regular
  spike of Lua time. This game tops its own share of traffic and parked cars back up every five
  seconds, and the first thing that check did was count every node in the map's road network just
  to find out whether the map had roads at all - thousands of them on a big map, every time. It
  asks the question directly now. *(client)*

- **Nothing fills your car with occupants any more, whatever set it off.** Reported twice over -
  "vehicle presets sometimes fill every slot with occupants", and now "when I spawn traffic, my
  vehicle fills with occupants" - and it turned out to be one cause with several triggers. An empty
  seat's occupant figure is hidden by nothing but its transparency, and several parts of the game
  write a blanket transparency across every mesh a car has, which reveals all of them at once (and
  drops a ghosted car back to solid while it's at it). The game never puts them back : its own
  occupant pass only runs on a spawn, a reset, a switch or a seat change, and none of these is any
  of those. The traffic system does it on both sides of its traffic table, to your own car too,
  because it takes the player-driven cars into that table the moment traffic starts and again on
  every switch and reset while it runs. The vehicle editor behind the game's own parts and preset
  UI does it to highlight a part and once more on the way out. So do the parts selector's x-ray
  fade and the police and vehicle-pooling fades. Rather than chase each one - that list isn't ours
  and can grow with any game update - the figures are now checked against what this mod last gave
  them and put back when they don't match, once a second, for the car you're in. The traffic table
  is also caught the instant it happens, since it's the one trigger that announces itself.
  *(client)*

- **Nametags cost a fraction of what they did too.** The same profiler dump had
  `beamjoy_nametags.onUpdate` allocating more per frame than anything else in the mod, the race
  included, and the reason was the same : work repeated per car, per rendered frame, that only ever
  needed doing once. Every tag deep-cloned its two colours out of local storage (a closure built, a
  `pcall` against every stored key to find the one it was handed, then a copy of the value), asked
  the game which camera is active and asked who you are all over again, built its distance text
  from scratch, and - for the spectator names under it - filtered the player list through a
  `pcall`'d closure into a whole new table with a metatable of its own, walked it with a second
  closure, and counted it with a third. Underneath, refreshing a car for drawing rebuilt that same
  spectator list twice over, which is where most of the garbage actually came from. Now : the
  colours are read when they change (and a colour picked in the UI still lands on the next frame),
  the camera and your own player are read once a frame and handed down, " 42m" is built once per
  whole metre, the spectator lines are plain loops, the set is rebuilt inside the table each car
  already carries, the tag's position is one vector reused down the stack of names, and the forced
  colours of a fugitive's tag are constants instead of eleven fresh tables a frame. The drawing
  itself no longer copies a position it was already handed. Nothing about what a tag says, where it
  sits or what colour it is changed. *(client)*

- **The race's own per-frame work costs a fraction of what it did.** Reported from a profiler
  dump : `beamjoy_raceRunner.onUpdate` was the heaviest extension in the frame and one of its
  biggest allocators, and almost all of it was garbage it had no reason to make. Per rendered
  frame of a race it was building roughly sixteen throwaway vectors and tables, asking who you
  are three or four separate times over, and reaching for `table.find`/`table.includes` in the
  crossing test - helpers that wrap their argument in a fresh metatable and `pcall` a freshly
  built closure once per element, which is nothing on an event and real money sixty times a
  second. Now : each gate's plane is worked out once from its authored position and direction
  (and rebuilt by itself if an editor moves it), the car's position is written into one vector
  that lives for the whole race instead of seven new ones a frame, the candidate-gate list is one
  reused buffer, your own participant is looked up once a frame and handed to everything that
  needs it, and the hot lookups are plain loops. Steady state is no allocation at all. Not one
  rule of the crossing test changed : same leniency, same sub-frame crossing time, same branching
  candidates. *(client)*

- **The start lights hang near the top of the screen** (direct request) instead of sitting in the
  middle of it, over the stretch of track you're about to launch down. Only the gantry moved ; the
  counted countdown, the finish and phase popups are where they were. *(client)*

- **Joining a race already under way takes you to its lobby** (direct report : the menu just closed
  instead). A mid-race join sits you out until you ready up, and that "ready up to start" button
  lives in the race lobby, which was easy to never find : the Join button in **Happening now** now
  opens the lobby it just put you in, the same way joining from a notice always did, and the pad's
  Focus control lands there too while you're waiting to ready up. The same goes for a hunt, an
  infected game or a derby joined from that list. *(client + UI)*

- **A late joiner's next gate turns green.** Reported : joining a race under way loaded the gates
  but never lit the one to drive through. The marker layer only redraws when its own signature
  changes, and that signature named neither `sittingOut` nor `lateJoining` - readying up mid-race
  changes nothing else in it (same session, same state, still gate 0), so the route stayed drawn
  exactly as it was while they were still sitting out. Both are part of the signature now, and the
  route also leads the way while a late joiner is still waiting to ready up, rather than leaving
  them a track full of plain gates with nothing green anywhere on it. *(client)*

- **A race with collisions off ghosts everyone else, not you.** Reported again. The look itself
  was already there (your own car solid, every other one see-through, since nothing on track can
  touch you all race), but it was decided at the moment the ghost was applied and then left alone :
  a car swapped or respawned at the grid never carried the reason over, a phase boundary cleared
  it, and a rejoin set it from another path, any of which left the old look in place. It's now
  recomputed from the race itself every second, the whole-race ghost is re-asserted on whatever car
  you're actually in, and another player's car that resets mid-race goes back to see-through
  instead of quietly turning solid. One more hole closed since : the solid car is whichever one
  you're actually driving, read live, but a switch only ever recomputed the car you were leaving.
  Swapping cars at the grid, rejoining in another one or spectating someone mid-race therefore
  left the new car see-through - and so the whole field, yours included, which is exactly the
  "it's still me who looks ghosted" that was reported. Both sides of a switch are recomputed now,
  and the field once more a frame later, since whether the engine has finished the switch by the
  time it tells us isn't ours to assume. *(client)*

- **A garage repair leaves the car facing the way it was.** Reported : repairing at a map garage
  spun the car on the spot. The repair is an in-place reset through the game's own
  `spawn.safeTeleport`, which turns whatever rotation it's handed by a half turn before setting it
  (read its body : `rot = quat(0,0,1,0) * rot`, then `setPosRot`). Every one of the game's own
  in-place calls passes `quatFromDir(veh:getDirectionVector())` for that reason ; this one passed
  the car's raw `getRotation()`, which came back out turned - and on a settled, deformed car not
  even by a clean half turn. It now passes what the game does, which also sets the car upright on
  its wheels as a garage repair should.

- **Qualifying on an empty track** (direct request : "need to be an option to hide other racers
  for some quali sessions"). A new race setting, **Hide other racers** : every other racer's car
  is not drawn at all on your client (not translucent : gone), their nametags with them, and your
  own car is ghosted so you can't hit what you can't see. Cars that aren't in the race are left
  alone - traffic is part of the track. Set it for the whole race in the start menu or the race
  editor's defaults, or, as it's meant to be used, as one **phase's** rule, so qualifying runs on
  an empty track and the race that follows doesn't. A spectator still sees the whole field.
  *(server + client ; checked in the Lua harness at event and phase level)*

- **A lights start, and jumping it costs you** (direct request : "add different style start with
  lights instead of countdown where jumps can happen and be penalized"). **Start sequence:
  Lights** replaces the counted countdown with a five-light gantry : the lights come on one a
  second, hold lit for a moment the server picks fresh for every start (0.2 to 3 s, so it can't be
  learnt or timed), then go out together - that's the green. Your car is released from its freeze
  as the first light comes on, so holding it on the brake is your own job, and moving off your slot
  before the lights go out is a jump start : **Jump start penalty** seconds on your race time
  (0 leaves it unpunished, and it's still shown). The gantry is silent and reuses the drag tree's
  own bulbs. A plugin hears `RacerJumpStart`. *(server + client + UI)*

- **Group starts** (direct request : "add 'groups' starting option where x number of people are
  released at a time"). A new start kind, **Waves** : the grid is released a few cars at a time,
  each wave a set interval after the one before, every car from its own slot and timed from its
  own start. It's a phase's start in the phase editor, and for a plain race the start menu's
  **Release in waves of** does the same thing. A point-to-point track treats waves as a grid start,
  not as solo runs. *(server ; the waves checked on a real six-slot grid in the Lua harness)*

- **A plugin can set the GPS** (direct question : "let api set gps? is that already possible?" -
  it wasn't). New API method **`gps.set`** : `pos {x, y, z}` puts the game's own route on a
  player's screen, `clear: true` takes it away, targeted exactly like `hud.message` (everyone, a
  list, one player, or a race's racers and / or spectators). It's the same native route BeamJoy's
  own deliveries and fuel stations use, so the last one set is the one shown ; a race doesn't use
  it at all, so it's free during one. *(server + client, with the API README)*

- **The race list searches and sorts** (direct request : "add little sort + filter icons for the
  race browser that lets you search by name and also sort by alphabetical or by date created").
  Two small icons on the list's head : one opens a name box that filters as you type, the other
  cycles the order between **A-Z**, **Newest** and **Oldest**. Closing the box clears it, so a
  hidden filter can't make races look missing. There's no authored date on a race, but ids are
  handed out in order, so "newest" is genuinely the order they were created in. *(UI)*

- **Reordering start positions was already there** (direct request) : the race editor's **Starts**
  section has a drag handle on every row, and dragging one changes the grid order (slot 1 is pole).
  In the lobby, the **manual** placement mode lets racers pick their own slot instead.

- **Your own car is yours to drive again** (direct reports : "losing all control of your own
  vehicle", "right now I can't steer or anything using my wheel or keyboard controls. my occupant
  is in the correct seat and the cameras are right", "my occupant was in the passenger seat for
  some reason", "not being able to switch to your own driver cam"). One cause behind all of it.
  Since 0.40 the game decides what a player may do in the car they're in from their **presence**
  (`gameplay/seatOccupants.lua`) : a seat claim plus a permission mode of `driver`, `passenger` or
  `unrestricted`. A passenger's driving inputs are masked out of the game's own action maps,
  their driver camera is hidden, and their figure sits in whichever seat was claimed. Several of
  the game's fallbacks land on `passenger`, and `vehiclePresencePolicy.defaultUnseatedMode` returns
  `unrestricted` **only** in gamestate `freeroam` : BeamMP sets the gamestate to `multiplayer`
  (`MPCoreNetwork`), so in a BeamMP session a presence the game couldn't seat properly is a
  passenger instead. That happens when a car's seat data isn't readable at the moment it's entered
  (every activity here spawns a car and enters it in the same tick), when a seat claim's own slot
  can't be read back (the seat and cameras then look perfectly right and only the controls are
  dead), or when something already holds the driver's seat. None of them had a way back : the game
  only recomputes a presence when it changes, and re-entering the same car is a no-op, so the car
  stayed undrivable. BeamJoy now checks its own player's presence every second and immediately on
  every vehicle switch : a passenger in a car of **their own** goes back to `unrestricted`, and a
  passenger seat with the driver's seat free (or held by a dummy occupant) is swapped for the
  driver's. Another player's car is never touched, so riding along in one still works as it should.
  *(client : 19 checks over the real file in a Lua harness)*

- **BeamJoy speaks the game's language again on BeamNG 0.40** (direct report : "when I set it to
  italian, it doesn't look like it switched", and Spanish no better). Not the languages : the file
  name. BeamJoy drops its own translations into the game's per-language folder, and since 0.40 the
  game reads only the files there named `*.translation.json` or `*.translations.json`
  (`core/locales.lua`, `isTranslationFile`). Ours was `beamjoy.json`, so it was loaded up to 0.39
  and quietly ignored from 0.40 on, leaving every window in English whatever the game was set to.
  Written as `beamjoy.translation.json` now, with any older `beamjoy.json` cleared out on the way
  past, and without the `FS:mount` on a .json that 0.40 logs as an invalid archive.
  *(client : the game must be restarted once, the translations are read at load)*

- **BeamJoy speaks the community translations too** (direct request, after the above : Italian is
  one of them). A language the game has no translation of its own for comes from the Translations
  mod, in a folder of its own (`it`, `eses_com`, `ruru_com`) holding one legacy `<id>.json` that
  the game reads **only** while no `*.translation.json` sits beside it : BeamJoy's file alone would
  have taken the whole language down with it. So the mod's own file is copied beside ours as a
  translation file of its own, and the game loads both. Guarded on every side : only ever the
  language actually in use, the copy made again at each load and each language change straight from
  the mod's file (which is never written to, so an update of theirs is a restart away), our two
  files taken back out of a folder the moment it stops being the language in use, and nothing
  copied at all into a folder that already holds a real translation file, the day the mod ships
  0.40-style files, BeamJoy steps out of the way instead of holding an old copy over them. A
  community language BeamJoy has no strings for is left untouched. *(client)*

- **Rallycross joker laps, in the `BJRallycross` example plugin** (direct question : whether the
  plugin API could enforce one as it stands). It can, and now an example does : a joker lane is a
  branch built in the race editor, and the plugin takes its gate number and its rules (how many per
  phase, the penalty, which laps it may be taken on, whether an extra one costs the same) as race
  options in the editor and the start menu. Each racer's count sits live on the race HUD beside
  their name, the one who hasn't taken it is told as their last lap begins, and a missing or extra
  joker is a time penalty on the phase's result through the `phaseResult` hook, with the reason on
  the result. Counted per phase, so each heat and the final want their own, and kept by racer key
  so a disconnect doesn't lose it. A race with no joker gate set behaves exactly as before. The API
  README gains a note on what a branching race means for a plugin reading `RacerGate`. *(no mod
  change : an example to copy into `Resources/Server`, and documentation)*

- **Pits for circuit races (work in progress, no version bump yet)** (direct request). A race's pit
  lane is drawn in the race editor (PIT IN and PIT OUT lines, where it leaves and rejoins the route,
  a speed limit), with a pit box for every start slot that looks like the game's parking spot. A
  race without a pit lane runs exactly as before. *(server + client : update both)*
  - **On track** : the start/finish line carries on across the lane, so a lap ends there whether in
    the pits or not, and the gates the lane skips are counted. A lap that touched the lane, and the
    next, count for race time but not for best laps or the leaderboard. The game's own speed limiter
    holds the lane's limit ; the car is ghosted in the lane (on by default).
  - **The stop** : stopped in your own box, the car is held on the external camera while the plan's
    work is done : fuel (5 % of the tank a second by default, any car), and a repair timed by the
    car's damage, up to the race's repair time. Resets keep the fuel in a race with pits.
  - **The repair's time, from the crash tests** : half the share of the car's value the game counts
    as damaged, half the share of its beams, square-rooted, times the race's repair time ; at least
    5 s where anything is damaged at all, plus 4 s a flat tyre and 10 s for an engine or powertrain
    fault. The root is what the tests settled : a headlight tap read 0.15 % of the car damaged and a
    front end torn off with the radiator leaking 6.8 %, which the straight share charged 0.1 s and
    4 s of a 60 s repair for. They now cost 5 s and 26 s, with a wrecked semi (37.5 %, cab and
    engine gone) at 47 s. The two shares are averaged because value alone misses bodywork (a bumper
    and a headlight cost little beside an engine and a unibody) while the beams count how much of
    the car is actually bent. Every number scales with the race's repair time, so a server that
    halves it halves every repair. The flat tyre's 4 s is the one figure no reading covered.
  - **The server checks the stop** (from the security review : the racer's game times its own
    stop). Only the racer's game knows the car's damage, so the work's time it reports is taken
    (never under the tyre change's time, never over the race's longest stop), and the server makes
    sure the car stood in its box that long, from BeamMP's positions (nothing more is sent). Lag or
    a game hitch only make the server see the car arrive a little late or stand a little longer, so
    a stop may come up to 3 s short ; beyond that, what's missing is added as a penalty. A stop the
    server never sees the car stand for doesn't count.
  - **Pit boxes are only shown while your car is in the pit lane** (direct request ; each box is a
    marker the game updates every frame).
  - **The pit menu**, from the race HUD : refuel (litres or gallons, as the game's units, kWh for a
    battery ; never more than fits), repair, the stop's time, the parts behind the repair. D-pad only,
    so the face buttons stay the car's : hold right to confirm, left to cancel, half a second each
    (direct request : quicker).
  - **The race HUD's Actions** are always shown (Shift + J by default, or a click) : Race info,
    Pit (first, where the pad starts), Tow to pits, Retire, one under the other ; a pick on the pad is a hold. Pit and Close (or
    left held) are half a second (direct request : as quick as the menu's Confirm), Tow 2 s, Retire
    5 s.
  - **Race settings** (start menu, lobby, race editor and each phase) : start from the pits,
    ghosting in the lane, required stops and the penalty for each missing one, refuelling and its
    rate, repairs and their time, start fuel, tow to pits and its speed, back to the box after a
    phase. **Server config** (Config > General > Pits) : the pit entry speed penalty and its
    tolerance.
  - **Plugin API** : `RacerPitEntry`, `RacerPitStop`, `RacerPitExit`, `RacerPitPenalty`,
    `RacerPitTow`, `RacerPitReturned`. A stop's numbers in `RacerPitStop` are bounded, and say
    refuel or repair only when the race allows them (they come from the racer's game) ;
    `servedMs` is how long the server saw the car stand in its box. `RacerPitPenalty`'s reason
    `stopShort` for a stop short of its work.
  - **Plugin API, more for pits and tyres** (direct request : "do 1-4") :
    - `races.list` races have `pits` (the lane's limit, the boxes) ; `races.sessions` sessions have
      `pits` (open or closed, the phase's pit settings, the experimental tyre changes) and racers
      `pitSlot`, `pitLaps`, `tyreSet` (the tyres last fitted, on which lap) and `tyreSets`.
    - `tyres.setAvailable` : the sets one racer may fit (allocations, a compound used up). Their pit
      menu offers Keep and those only ; the server keeps the tyres on a stop with any other.
    - `pit.setLane` : a plugin closes the pit lane (a first lap, a safety car) ; going in then costs
      its penalty (`RacerPitPenalty` reason `closed`), the racers are told and their HUD shows
      PIT CLOSED.
    - The README now lists the pit settings `race.open` and a phase's `rules` already took, and the
      racers' `inPit` and `pitStops`.
  - The same pit entry reported again no longer sends every racer an update (from the security
    review : a modified game could repeat it).
  - Start fuel at 100 % leaves the tank as the car's tuning set it.
  - `/bjdamage` (hidden) shows the car's damage readings, for the repair-time tests.

- **The whitelist has a file of its own** (direct request : "easier to edit via api") :
  `BeamJoyData/db/whitelist.json` (`{"Enabled": ..., "PlayerNames": [...]}`), no longer inside
  `config.json`. *(server only)*
  - Names found in `config.json` are moved there on every start (on the first, or after a downgrade
    to an older BeamJoy wrote some there) : added to the file's, the whitelist on if either was,
    written to the new file before they leave the old one. While `whitelist.json` doesn't read as
    JSON, `config.json` keeps them, they're the whitelist, and they move in once the file is fixed.
  - Edited by hand while the server runs, it's picked up within 5 s, and again whenever a player
    connects ; staff's whitelist panel follows. A file left broken is logged once and the whitelist
    stays as it was ; a deleted file is written again.
  - Names match in any case (BeamMP names are unique whatever their case).
  - Plugin API : `whitelist.get`, `whitelist.add` / `whitelist.remove` `{names}`,
    `whitelist.setEnabled` `{enabled}`, and a `WhitelistChanged` event (`by` a player, `console`,
    `plugin:<name>` or `file`).
- **Fix : `bj whitelist add` only took connected players** (direct report). It now adds the name as
  typed, connected or not (a connected player's own spelling when it's theirs in another case).
  `bj whitelist remove`'s usage line said `add`.
- **Fix : guests got in with the whitelist on** (found while there) : the refusal was built but never
  returned. *(server only)*

- **Drift spots : the signs at the finish face the way the spot runs** (direct request) :
  the 3rd and 4th signs added by the finish line now show their printed side along the spot, the
  start's still face the cars coming. Signs already placed keep their angle (turn them with the
  gizmo). *(client only)*

- **Fix : the game's own drift spots showed no UI any more** (direct report : "at some point the
  vanilla drift zones UI stopped working"). Since BeamNG 0.40 the game draws drift and drag scores,
  tasks and flash messages inside two container apps of the UI layout ; its freeroam layout has
  them, BeamMP's multiplayer layout doesn't, so a drift spot ran with nowhere to show. When the
  game shows one of these and the layout in use lacks the containers, they're added to it once,
  where the freeroam layout has them (also the game's drag strips and drift cruising). *(client
  only)*

- **Fix : another player's car showed a driver after they got out to walk** (direct report : "on
  other players screen, your unicycle appears but the occupant still remains in the vehicle").
  The game's seat figures are this game's own players only (BeamMP doesn't pass seats on), so the
  figure in another player's car was the viewer's own, seated there by looking at that car
  (spectating, switching to it). Other players' cars show no seat figures now. Also : a car without
  the game's seat data no longer shows a figure in every seat after a ghost change. *(client only)*

- **Experimental tyre changes in the pits (off by default)** (direct request : "add tire changes to
  the pit menu as well", repairs and tyres apart, for tyre mods and plugins with tyre sets). Turned
  on in Config > General > Pits, **Experimental tyre changes** ; off, every pit stop works as
  above. *(server + client : update both)*
  - **The pit menu's Tyres row** : Keep or a new set, its time (Tyre change time, 10 s by default,
    a new race setting with Tyre changes on / off). Flat tyres are the Tyres row's, no longer part
    of the repair's time. A wheel torn off is shown : only a repair puts it back.
  - **New tyres keep the damage, a repair keeps the old tyres.** The game only fits new tyres or
    repairs a car through a reset, which does both. The car's shape is now taken before the reset
    and put back during it, all but the wheels (new tyres), or the wheels alone (a repair). It goes
    back at the very start of the game's reset, before the doors', hood's and trunk's latches are
    set, so they still close (direct report : they opened and never caught again when it went back
    after). Each new wheel is turned to its bent axle's angle (direct report : moved only, its hub
    tore off and the wheel fell off). The game's damage record (dents, breaks, flats) is written
    again after the reset. New tyres and a repair together are a plain reset, as before.
  - **The other players see it** (direct report : "the damage doesnt sync correctly after the
    reset") : BeamMP only tells them the car reset (their copy turns pristine), never its dents.
    The change goes out as a compact plan (about 18 KB for a crashed car) through the BeamJoy
    server, and each copy is reset with it put back, within a few frames of BeamMP's own reset
    (direct report : it lagged ; now 30 ms in tests). Held tight, since every other player gets it
    (from the security review) : the server relays only while the switch is on, from a racer in
    their race's pit lane (or a player who ran the test in the last 30 s), for their own car, up to
    200 KB, once every 5 s. Every copy checks the plan against the car before using it : its own
    nodes and beams, no node moved more than 5 m from where the copy has it, none made more than
    twice as heavy (a modified game could otherwise send its car as a 30 m, 100 t spike into the
    others' physics).
  - **Plugin API** : `BJ.tyreOptions` / `tyres.register` : tyre sets ("Soft", "Hard", their own
    time if they like) the Tyres row offers. BeamJoy never changes the car's parts : it fits fresh
    tyres and passes the choice on, in `RacerPitStop` (`tyres`, `tyreOption`) and in hooks in the
    racer's game (`onBJPitService`) and car (`onBJPitServiceStart` / `onBJPitServiceDone`), for a tyre
    mod to apply its compound, or keep its wear through a repair alone.
  - `/bjtyretest tyres|repair` (hidden, staff only, switch on only) : a tyre change or a repair on its own, your
    car where it stands, with its damage measured before and after.
  - Known : in 1 test run of 3 a tyre change counted about 60 more broken beams than the car had
    (5.4 % damage read as 10.2 %), the others matched. Under watch while it's experimental.

- **Fix : every boot warned about the bundled content files** (direct report : `File
  "Resources/Server/BeamJoyData/db/bundled/utah_races.json" couldn't be accessed, so it was removed
  from plugin hot reload monitor (probably got deleted)`, one line per file). The bundled mirror
  emptied its folder and copied the same files straight back in, and BeamMP's own hot reload
  monitor, which watches everything under `Resources/Server` (BeamJoyData included), caught them
  mid-swap and stopped watching them. Each file is now written in place, and only when its bytes
  differ ; one this version no longer ships is still removed. The folder ends up exactly as it did
  before. *(server only)*

- **A race can force a reset where the car stands** (direct request) : **Reset in place**, a new
  respawn option beside Free respawn, No respawn, Last checkpoint, Flip upright and Last road.
  Whatever a racer presses (a physics reset, a rewind, a reload, either recovery button), the game's
  own reset runs on the spot instead : the car is rebuilt and repaired where it is, upright and
  facing the way it was, so a crash costs its time but never sends anyone back to a checkpoint.
  Flip upright, which only rights the car and keeps its damage, is unchanged. The race's reset
  penalty applies as with the other forced options. Set in the editor's race defaults, the start
  form, a lobby's settings and per phase. *(server + client : update both)*
  - **Fix : a race's own default of Flip upright or Last road was lost in the editor.** It checked
    the saved default against a list of three (never updated when those two were added) and put it
    back to Last checkpoint the moment the race was opened for editing.

- **Italian (2761)** (direct request : "can you make a script so I can add an italian translation too").
  Client and server `it_IT.json`, machine-translated with `Tools/translate.py --add it_IT` (new : starts
  a language's files and translates just it), then the mute wording, ordinals ("{n}°") and console
  command arguments fixed by hand. BeamNG has no Italian of its own : players see it with an Italian
  language pack mod (the game lists a mod's language folder), and a server's console with
  `Console.Lang = "it_IT"`. Default Italian welcome message.
  - `translate.py` keeps the words typed in console command arguments (`set|add|remove`, `true|false`,
    a leading `time`) in English : Azure had translated them, so the hint showed commands that don't
    exist.
  - A BeamJoy language the game doesn't have is a debug line in the log, not a warning.

- **Fix (2488, 2760) : no Join button on a running race open to join mid-race** (direct report).
  The sessions list the games show was last sent at the countdown, when nobody could join yet, and
  not again at the green light ; now it is. *(server)*
- **The start form's Phases button sits right under the format list** (direct request), not after
  the length settings. *(client)*

- **Plugin API : running races and stewarding them (2487, 2759)** (direct request : "do everything
  but 5 and 6", from the suggestions after race phases). See `BeamJoyServer/api/README.md`.
  - **Racer keys** : every racer and result has a `racerKey`, theirs for the whole event (away,
    back under a new player ID, every phase). Every method taking a racer's `playerId` takes a
    `racerKey` instead ; grid orders, scores, field maps and hook answers take them with `by =
    "racerKey"`. Points, resets and penalties a plugin keeps survive a disconnect.
  - **Race control** : `race.penalize` (ms, taken off with a negative), `race.clearPenalties`,
    `race.disqualify`, `race.reinstate`, while a phase runs, as staff watching can. On the HUD at
    once, in the standings ; the racer told by "Race control" with the plugin's reason. Staff's
    and plugins' actions both send the new `RaceControl` event.
  - **A plugin's own lobbies** : `race.open` (a race of the current map, the start menu's options,
    a name for the lists, `holdStart` : only when its time's up or the plugin says, `entrants` : an
    entry list, invited, not listed), `race.startNow`, `race.close` (any session, with a reason).
    No leader ; open while empty until its time runs out.
  - **Finer events** : `RacerGate` (every gate : lap time so far, delta to their best, sectors
    completed, place), `RacerReset` (every reset during a phase, with the race's own reset penalty),
    `RacePositionsChanged` (the places that changed since the last update).
  - **`raceJoin` hook** : a plugin may refuse a player joining a lobby or an event under way, with
    a reason they see (entry lists, licences).
  - **`hud.message`** to one player (`playerId`), or to a race's racers and / or spectators
    (`sessionId`, `audience`), or one racer of it (`racerKey`).
  - Example plugin `BJRaceDirector` : a lobby every half hour, penalties for resets past the free
    ones, the new leader told on their HUD.
  - The client reports every reset during a race (`raceReset`, was `raceResetPenalty` for the time
    penalty only : still taken from older clients). *(server and client)*

- **Fix (2755) : every seat showed an occupant** (reported : "vehicle presets sometimes fill every
  slot with occupants"). The game hides an empty seat's occupant figure by making it fully
  transparent, and BeamJoy's ghost look set the transparency of the whole car : every ghost
  change (respawn protection, a race's countdown, a safe zone) and every switch between cars
  showed a figure in every seat. The car's transparency now leaves the figures as the game has
  them, an occupied seat's following the car's ghost look. *(client only)*

- **Races with collisions off : the others look ghosted, not you (2755)** (direct request).
  Nothing on track can touch you for the whole race, so your own car stays solid on your screen
  and every other car is see-through, the way a solo race already looked. Only the look changes :
  everyone else still sees your car see-through. *(client only)*

- **Fix (2483, 2754) : Derby, Hunter and Infected didn't start on "GO" like races** (reported).
  Their start was a server timer counting whole seconds (utils_async.delayTask), fired up to ~2 s
  after the countdown the players saw, and each game's countdown began whenever the server's
  message reached it. They now start the way races do : the server sets the start on the shared
  clock (`goAtMs`, services_clockSync), every game counts down to it and lets go of its own car
  the moment "GO" shows, and the server's tick follows. "GO" stays on screen for a second as the
  car is let go, also at the end of a role's start delay (Hunter's hunters, Infected's
  infected). A countdown message arriving after a game started on its own no longer re-runs the
  countdown. Also fixed : Hunter's start-delay countdown (hunters held back while the fugitive
  gets away) stood still instead of counting down. *(server + client : update both)*

- **Race editor : drag start positions into order (2754)** (direct request). The Start positions
  list has the same drag handles as the gates : the first is pole, so this is the grid's order.
  A start position can be dropped first or last too. *(client only)*

- **Fix (2754) : a number typed past a slider's maximum was lost** (reported : a race time of
  86400 "broke the slider and defaulted to three laps"). The game's number box empties its value
  past its own maximum, so the slider was left with none and the start menu sent no time at all
  (the server then fell back to the race's laps). A typed value past the maximum is now brought
  down to it (1440 minutes for a time limit) when you leave the box, and an empty box goes back
  to the value it had. Every slider with a typed value. *(client only)*


- **Fix (2752) : an error message stayed on screen until the game was restarted** (reported :
  enabling an arena without 2 start positions). Error toasts were sent with no timeout, and the
  game's toasts can't be clicked away. They now fade after 10 seconds (other toasts after 5 as
  before), and a toast asked for with no time at all gets 5. This was every editor's "couldn't
  save" message (arenas, safe zones, stations, bus lines, deliveries, dragstrips, drift
  spots). *(client only)*

- **Fix (2752) : the delivery HUD's buttons were squashed** (reported). With the HUD focused,
  the "B to go back to driving" hint shared the buttons' row instead of taking its own line, and
  crushed Hold to abandon into a sliver. *(client only)*

- **Turn a whole Derby arena with the Rotate tool (2747, 2752)** (direct request). In the Derby
  arena editor, pick the Rotate tool with nothing selected : the gizmo sits on the arena's middle
  (its zone's centre, otherwise the middle of its start positions), and turning it round the
  vertical turns the whole arena : every start position with its facing, the zone's facing, and
  every prop, lines, curbs and painted lines included. The game's gizmo reads a turn when it's let
  go, so the arena follows then. With snapping on, each point and prop keeps its height above the
  ground under it, and lines and props that follow the ground are laid on it again. It's an
  ordinary unsaved edit until you save. A start position, the zone or a prop selected still turns
  on its own. 2747's turn buttons (in the Hunter and Infected editors too) were taken out
  (direct request). *(client only)*

- **Deliveries can have no time limit (2482, 2747)** (direct request). Config > General >
  Deliveries has a new "Jobs can run out of time" switch (`Deliveries.Timeouts`, on by default).
  Off, a job no longer fails at twice its target time ; a slow delivery still scores less (the
  time factor still bottoms out at half). Turning it off also spares jobs already running ; jobs
  started while it was off keep no deadline if it's turned back on. *(server + client)*

- **Fix (2747) : older vehicle presets refused the right car in races** (reported : "This race
  requires <preset>"). A pool entry was matched only against the parts it captured when it was
  added. Entries saved before that capture existed have none, and a game update that renames a
  vehicle's parts makes the capture stale, so the right car never matched. When the capture
  doesn't match, the entry's configuration is now checked as the game has it today : its `.pc`
  file (or a shared build's own parts). Every slot the file sets that the car has must hold the
  same part, plus the same tuning when the race doesn't allow tuning. Applies to lobbies and
  freeroam runs alike. 2752 : the stock configurations still never matched (reported again : a
  2.0.1 ETK I-Series preset). Their files write an empty slot "none" where the car has it "" ;
  both now count as empty. The log now also says why a configuration file didn't match.
  *(client only)*

- **Race phases : events of practice, qualifying, races, heats, runs... (2481, 2746)** (direct
  request). A race session is now an event of one or more phases, as many as the starter likes
  (20 at most), each with its own start (together from the grid, one at a time, or open runs),
  length (laps, a time limit, or both), ranking (race order, best lap, total time), grid (the
  lobby's, an earlier phase's result or the event's standings, reversed or not), who races it (the
  top n of an earlier result : knockouts, finals), rules (respawns, collisions, stall DNF, reset
  penalty), break, and leaderboard toggle. The event's result is its last counted phase, or every
  counted phase's time added up. A race started as before is one phase and behaves as it always
  did.
  - **Timed races** : the start menu's Length is laps, time, or both (whichever comes first), with
    what happens when the time's up (the leader's lap, everyone's own lap, or stop at once). The
    HUD counts the time down.
  - **Formats** in the start menu : race, qualifying + race, practice + qualifying + race, sprint +
    feature (reversed grid), time attack, knockout qualifying + race, two runs added up ; edited
    freely in a phase editor (cmps/racePhases). A race can have its own length and phases (race
    editor > Phases), the start menu's starting point.
  - **Between phases** : a break with the phase's results (results window : a tab per phase and the
    event), the next phase's countdown, the leader's "Next phase now". Cars taken away (out,
    finished and watching) come back. Racers left out of a phase watch it.
  - **Point-to-point tracks** : practice and qualifying are repeat runs, each from the first slot
    on its own clock, until the time or the runs are up. "Time offset" starts every racer from the
    first slot, a set interval apart, several on track at once (time trials, hill climbs).
  - **One at a time (2483, 2754)** (direct request, the start that used to be called "One at a
    time" is now "Time offset") : each racer does their whole phase alone, all their laps or runs
    or their time limit, before the next is released from the first slot, in grid order. The
    others wait frozen on their slot, the HUD saying how many are ahead. A time limit is each
    one's own, counted from their start, and the HUD counts the one on track down ; "Leader's
    lap" means nothing alone and becomes "Finish the lap". A late joiner queues at the back. The
    one on track leaving ends their turn (their laps kept) instead of making everyone wait out
    their reconnect time. API : start `"sequential"`.
  - Fixes (2754) : the phase rules' dropdowns (respawn, collisions, stall DNF, reset penalty)
    showed empty instead of "As the event" (reported). 2755 : the lobby's countdown to the next
    phase stood still during a break (reported) ; it ticks every second like the lobby's own.
  - **Flying starts (2484, 2756)** (direct request) : on a point-to-point track (a sprint), the
    start menu and the race editor's defaults choose when each racer's time starts : as they're
    released ("Standing start", as before) or as they cross the first checkpoint ("Flying start" :
    up to speed by then). Every run is timed so in open runs, one at a time and time offsets too.
    The HUD's lap clock waits at 0 for the line, and no sector ends on it. Circuits don't show
    it : their laps already run line to line. Race default `flyingStart`.
  - **Race control : +1 lap (2484, 2756)** (direct request) : a phase on laps gets "+1 lap" ("+1
    run" on a point-to-point track) beside "+5 min" for a timed one, both when it has both. Not
    once someone has finished the phase : the others would race more than they did. API :
    `race.extendPhase {sessionId, laps}` (fewer with a negative, never under what anyone's done).
  - **Saved formats (2756)** (direct request) : the start menu's Format list has Save (asks a name ;
    the same name replaces, asked first) and Delete (asked first) for a format of your own. They
    are yours, kept in your game's settings folder (`settings/beamjoy_raceFormats.json`), 50 at most.
  - **Knockouts (2756)** (direct request) : the finish popup says the place you finished in (racing
    others ; "so far" while others are still out there) and, when a later phase takes only the top
    n of this one, whether that puts you through. When the phase ends, a popup gives the final
    word : your place, through to the next phase or eliminated. The results tab draws a line under
    the ones going through ("Top 10 through to Q2"), their places outlined green, the ones out red.
  - A point-to-point track's phases (a sprint) start on one run, unless the format says otherwise
    (direct request).
  - **One at a time : the others watch (2485, 2757)** (direct request) : a new "Waiting their turn"
    choice. "Watching" (the default) : one car on track, the others' cars put away while they watch
    the one racing, and every racer starts from the first slot, the first one too, to be fair. Their
    car comes back on that slot when their turn comes. "On their slots" : as before, everyone waits in
    their car on their grid slot. Watchers follow whoever's on track.
  - **Out lap (2485, 2757)** (direct request) : a circuit's start menu and the race editor's defaults
    have an "Out lap" switch : an untimed lap from the grid first, each racer's time starting as they
    cross the start/finish line at its end. Its laps and sectors count for nothing ; the HUD says
    "Out lap" with its clock at 0. Every start of one's own (one at a time, a time offset, a mid-race
    join) has one too. Race default `outLap`. A flying start's single run and an out lap's single lap
    now show the time from the line on the HUD, not from the release.
  - **Joining mid-race, findable (2485, 2757)** (reported : no way to join a race under way, the Now
    tab only offered Spectate) : the start menu has "Players can join mid-race", the race's own (with
    phases, it sets every phase's ; each still has its own in the phase editor). Off by default, as
    before. Start option `lateJoin`.
  - **Fix (2486) : a plugin's points stopped when a racer left** (found looking into points per
    phase) : `phase.setScores` refused the whole call when one player ID in it wasn't in the race
    any more, so after a racer left between heats (the BJRallycross example's case) nobody's points
    updated, and the one who left could never be scored. Event scores now reach a racer who left
    (or came back under a new ID) by the ID an earlier phase's result had them under, and an ID
    that's no racer is left out (returned as `skipped`) instead of failing everyone's.
    *(server only)*
  - **Fix (2485) : collisions off in time offset starts** (reported : with the option unticked) : any
    phase where racers start on their own (time offset, one at a time, open runs) had collisions
    switched off whatever the start menu said. They follow the option (or the phase's own rule) now.
  - **The results close when the break's over (2757)** (direct request) : the results opened for a
    break between phases close as the next phase's countdown starts (not at all when the leader
    starts it within their 3 s delay).
  - **One at a time : "You're up next" (2758)** (direct request) : the racer whose turn comes next
    gets a toast while the one before them is on track, once a phase. They're picked as the server
    picks the next turn : the first in grid order of those still waiting, one away passed over.
  - **Knockouts' wording (2757)** (direct request) : "Through to Q2" gave way to "In the top 10 so far"
    while others race, and "Advancing : you made the top 10" at the phase's end, like "Eliminated : the
    top 10 go through".
  - **Joining mid-event** (per phase) : a player joining while a phase runs readies up and starts on
    their own after a short countdown ; in a race their time counts from its green light.
  - HUD : the phase's name, a timed phase's time left, standings by its ranking. Staff race control
    : End phase (a red flag), +5 min.
  - **Plugin API** : formats of a plugin's own (formats.register, BJ.formats, with locked settings
    kept server-side), race.setPhases, race.endPhase / extendPhase / nextPhase, phases a plugin
    starts itself (start = "plugin", race.startRacer / stopRacer), rankings and event results by a
    plugin's scores (phase.setScores), the phaseResult hook (time penalties, racers out, an order of
    its own), the gridOrder hook asked before every phase (with the earlier results, and `take` :
    who races it), race options with a value per phase (where = "phase"), and the events
    RacePhaseFinished, RacerStarted, RacerJoinedPhase. Race events carry the phase ; an event of
    several phases has several green lights. New examples api/example/BJRallycross (heats for
    points, a final) and api/example/BJShootout (a plugin-run, plugin-scored phase, the 107% rule).
    README : a Phases section. *(server + client : update both)*

- **Plugin API : labels on the race HUD (2480, 2745)** (direct request). A plugin's field marked
  `hud` (results.setFields) shows beside the racer's name on BeamJoy's race HUD : every standings
  row, your own, and the first one beside the cars either side. `hud = true` keeps it on the
  result and leaderboard entry too ; `hud = "only"` is live information (a tyre, places gained)
  never kept. Two per racer, each cut past ~6 characters' width, the name giving way first.
  results.setFields takes several racers at once (`racers`), and label changes made within 100 ms
  go out as one race update (each used to send the race's standings to everyone straight away).
  Default-layout overlays' rows take the same labels (`fields`), so a plugin's own HUD standing in
  for BeamJoy's can show them too. Players can turn them off (Settings > Menu). New example plugin
  `api/example/BJHudLabels` : class and places gained, on BeamJoy's HUD or an extended one of its
  own, picked in its config tab. *(server + client : update both)*
- **Plugin API : the chequered flag and penalty tags in custom overlays (2479, 2744)** (direct
  request). A cell of a custom overlay's `table` or `row` takes `flag = true` (the chequered flag
  after its text) and `pen = "+5s"` (the red penalty tag), as the default layout's standings rows
  have them, so a plugin's own standings table (class and tyre columns, say) can look like the race
  HUD's. Plugin pages' tables and rows too. *(server + client : update both)*
- **Fix : one player saving a vehicle preset crashed another player's BeamMP launcher (2478,
  2743)** (direct report). Every game then downloads the new shared builds' photos (up to 200 KB
  each), and the server sent them at a fixed ~400 KB/s whatever the player's connection could take.
  BeamMP's server writes to a player's connection from more than one thread with no lock between
  them : once that connection is full, one write goes out in pieces, another slips in between, and
  the launcher reads a broken packet and quits (the same "Decompression failed" crash as the old
  join bursts). The server now
  sends at each player's own pace : their game acknowledges what it got, and no more than 64 KB is
  ever on its way to one player. Big messages to everyone go through the same per-player pacing
  (small ones still go at once), order is kept, and a game that stops acknowledging slows down
  rather than stalls. *(server + client : update both)*

- **A game's own big messages are paced too (2742).** A message from a game to the server went out
  in all its parts at once, and a preset carrying its shared builds' photos can be a megabyte or
  more. A game's messages now queue and leave at about 400 KB/s, as the server's do ; small ones
  still go at once when nothing is waiting, and order is kept. *(client)*

- **Fix : no traffic while alone on the server, and traffic stuck off until a restart (2741)**
  (direct report : none spawned alone, changing the settings or turning traffic off and on did
  nothing, and it only came once a second player joined). A game spawned its share only when the
  server's traffic settings for it changed, and on joining that lands during the loading screen,
  with no road or car to place one by. The search for a spot then never ended and held the traffic
  lock, so every later change waited behind it. A car's search now gives up after 3 s, and every
  5 s each game tops its own share back up : traffic and parked cars it should have and doesn't,
  including ones deleted since. The "waiting for traffic" message shows only once a car has
  somewhere to go. *(client)*

- **Fix : console and chat commands couldn't find some players (2476)** (direct report : `bj group
  <name>` said the player wasn't connected, listing them as connected). A name holding "-", "(",
  "[", "%", "+", "*" or "?" was only found typed in its exact case, since the typed part was read
  as a pattern. Names now match as plain text, in any case, and also by a guest's nickname; "bob"
  picks Bob over Bobby when only one is called that, and `<name>` typed with the usage line's
  brackets works. Every command taking a player name uses this (`bj group`/`setgroup`, kick, ban,
  mute, `/pm`, `/setgroup`, ...). `/votemap` had the same fault with map names. And a
  player keeps the exact name they connected under : on Windows, saved data written under another
  capitalisation of it renamed them, and commands then found them but couldn't act on them. *(server)*

- **Bundled race authors** (direct request) : the 95 bundled races credited to a guest account
  (`guest1728877`, ...) are now credited to BeamNG, and four Utah races to yep : Canyon Loop,
  Canyon Loop (reverse), Overlook to Information Center and Information Center to Overlook. No
  race was renamed. Servers seeding these races from now on, and servers updating from before
  2.0 (see the sync below), get the new authors. A server that ran 2.0.0 keeps the authors it
  has. *(server)*

- **One-time bundled race sync, now only for servers updating from before 2.0 (2475, 2477)**
  (direct request) : 2475 removed the sync 2.0.0 ran ; 2477 brings it back for a server whose last
  version was older than 2.0, so one updating straight from 1.10.x to a later build gets every
  bundled race as BeamJoy ships it now, as it would have with 2.0.0. A server that ran 2.0.0 already
  had its sync and a new server seeds the races as they ship, so neither is touched. It's decided
  once, the first boot on 2477 or later : a server whose saved data has bundled races but none
  synced is updating from before 2.0. Renamed bundled races still follow their `formerNames`, and
  new ones are still seeded once. *(server)*

## [2.0.1] - 2026-10-23 - Derby arena turning, fixes

Server build 2478, client build 2752.

- **Fix (2751) : the delivery HUD's buttons were squashed** (reported). With the HUD focused,
  the "B to go back to driving" hint shared the buttons' row instead of taking its own line, and
  crushed Hold to abandon into a sliver. *(client only)*

- **Turn a whole Derby arena with the Rotate tool (2749, 2752)** (direct request). In the Derby
  arena editor, pick the Rotate tool with nothing selected : the gizmo sits on the arena's middle
  (its zone's centre, otherwise the middle of its start positions), and turning it round the
  vertical turns the whole arena : every start position with its facing, the zone's facing, and
  every prop, lines, curbs and painted lines included. The game's gizmo reads a turn when it's let
  go, so the arena follows then. With snapping on, each keeps its height above the ground under
  it, and props that follow the ground are laid on it again. An ordinary unsaved edit until you
  save. A start position, the zone or a prop selected still turns on its own. 2749's turn buttons
  were taken out (direct request). *(client only)*

- **Fix (2749) : older vehicle presets refused the right car in races** (reported : "This race
  requires <preset>"). A pool entry was matched only against the parts it captured when it was
  added. Entries saved before that capture existed have none, and a game update that renames a
  vehicle's parts makes the capture stale. When the capture doesn't match, the entry's
  configuration is now checked as the game has it today : its `.pc` file (or a shared build's own
  parts). Every slot the file sets that the car has must hold the same part, plus the same tuning
  when the race doesn't allow tuning. Lobbies and freeroam runs alike. 2752 : the stock
  configurations still never matched (reported again : an ETK I-Series preset). Their files write
  an empty slot "none" where the car has it "" ; both now count as empty. The log now also says
  why a configuration file didn't match. *(client only)*

- **Fix (2749) : an error message stayed on screen until the game was restarted** (reported :
  enabling an arena without 2 start positions). Error toasts were sent with no timeout, and the
  game's toasts can't be clicked away. They now fade after 10 seconds (other toasts after 5 as
  before). This was every editor's "couldn't save" message. *(client only)*

- **Fix : one player saving a vehicle preset crashed another player's BeamMP launcher (2478,
  2743)** (direct report). Every game then downloads the new shared builds' photos (up to 200 KB
  each), and the server sent them at a fixed ~400 KB/s whatever the player's connection could take.
  BeamMP's server writes to a player's connection from more than one thread with no lock between
  them : once that connection is full, one write goes out in pieces, another slips in between, and
  the launcher reads a broken packet and quits (the same "Decompression failed" crash as the old
  join bursts). The server now
  sends at each player's own pace : their game acknowledges what it got, and no more than 64 KB is
  ever on its way to one player. Big messages to everyone go through the same per-player pacing
  (small ones still go at once), order is kept, and a game that stops acknowledging slows down
  rather than stalls. *(server + client : update both)*

- **A game's own big messages are paced too (2742).** A message from a game to the server went out
  in all its parts at once, and a preset carrying its shared builds' photos can be a megabyte or
  more. A game's messages now queue and leave at about 400 KB/s, as the server's do ; small ones
  still go at once when nothing is waiting, and order is kept. *(client)*

- **Fix : no traffic while alone on the server, and traffic stuck off until a restart (2741)**
  (direct report : none spawned alone, changing the settings or turning traffic off and on did
  nothing, and it only came once a second player joined). A game spawned its share only when the
  server's traffic settings for it changed, and on joining that lands during the loading screen,
  with no road or car to place one by. The search for a spot then never ended and held the traffic
  lock, so every later change waited behind it. A car's search now gives up after 3 s, and every
  5 s each game tops its own share back up : traffic and parked cars it should have and doesn't,
  including ones deleted since. The "waiting for traffic" message shows only once a car has
  somewhere to go. *(client)*

- **Fix : console and chat commands couldn't find some players (2476)** (direct report : `bj group
  <name>` said the player wasn't connected, listing them as connected). A name holding "-", "(",
  "[", "%", "+", "*" or "?" was only found typed in its exact case, since the typed part was read
  as a pattern. Names now match as plain text, in any case, and also by a guest's nickname; "bob"
  picks Bob over Bobby when only one is called that, and `<name>` typed with the usage line's
  brackets works. Every command taking a player name uses this (`bj group`/`setgroup`, kick, ban,
  mute, `/pm`, `/setgroup`, ...). `/votemap` had the same fault with map names. And a
  player keeps the exact name they connected under : on Windows, saved data written under another
  capitalisation of it renamed them, and commands then found them but couldn't act on them. *(server)*

- **Bundled race authors** (direct request) : the 95 bundled races credited to a guest account
  (`guest1728877`, ...) are now credited to BeamNG, and four Utah races to yep : Canyon Loop,
  Canyon Loop (reverse), Overlook to Information Center and Information Center to Overlook. No
  race was renamed. Servers seeding these races from now on, and servers updating from before
  2.0 (see the sync below), get the new authors. A server that ran 2.0.0 keeps the authors it
  has. *(server)*

- **One-time bundled race sync, now only for servers updating from before 2.0 (2475, 2477)**
  (direct request) : 2475 removed the sync 2.0.0 ran ; 2477 brings it back for a server whose last
  version was older than 2.0, so one updating straight from 1.10.x to a later build gets every
  bundled race as BeamJoy ships it now, as it would have with 2.0.0. A server that ran 2.0.0 already
  had its sync and a new server seeds the races as they ship, so neither is touched. It's decided
  once, the first boot on 2477 or later : a server whose saved data has bundled races but none
  synced is updating from before 2.0. Renamed bundled races still follow their `formerNames`, and
  new ones are still seeded once. *(server)*

## [2.0.0] - 2026-10-20 - Deliveries and convoys, Derby, crews, main window redesign, props editor

Version 2.0.0 : client build 2740, server build 2474.

- **New bundled races, and a one-time sync of every bundled race (2474)** (direct request) :
  the bundled races are the 2.0 set : 316 races on 14 maps (88 more, Driver Training and
  Nordschleife among them), with props. Reverse directions are named "X (reverse)", and a few
  races were renamed (Alternate -> Alternative Race Circuit, Containerland -> Container Land,
  Industrial Rally Stage -> Industrial Stage, River Rally -> River Route, ...) : each lists the
  names it shipped under in `formerNames` (105 in all, matched by name and by course), so a
  server renames its copy instead of getting a second one. Then, on its first boot, a server
  overwrites each bundled race it has with the race as 2.0.0 ships it (course, props, default
  settings, vehicle rule, author), keeping its id and name. Times stay when the course is the
  same and are cleared when it changed (6 races from 1.10.7). A race deleted on a server stays
  deleted; one no longer shipped (Raceway Experience #1) stays as the server's own. Once per
  race per server (the bundled ledger, `<name>#sync@1`); bumping `BUNDLED_SYNC_REVISION` in
  services/races.lua runs it again. Tested against every map, upgrading from 1.10.7's races :
  no duplicates, no errors, nothing on the next boot. Industrial also ships 17 bundled delivery
  points (`industrial_deliverypoints.json`), seeded like every other map's. *(server)*

- **Version 2.0.0, and every language filled in (2740 / 2473)** (direct request) : the release is
  numbered 2.0.0 (three parts : the updater compares versions number by number). Every client
  language file (12) and server language file (7) is complete, machine translated with
  `Tools/translate.py` (Azure Translator) : about 1,750 client and 177 server strings each,
  the shortened tooltips included. Hand translations already there were kept. The script now
  also closes the space Azure leaves between a protected name and a German compound's hyphen.
  *(client + server : the server's locales folder changed)*

- **Shorter tooltips, and a translation script (2739)** (direct request) : the 32 longest tooltips
  (over about 160 characters) are cut down to the essentials. `Tools/translate.py` fills every
  language file from en-US with Azure Translator's free tier : only keys a file is missing or
  whose English changed since (tracked in `Tools/translate_state.json`), placeholders, commands,
  paths and names kept as they are, hand fixes never overwritten. Latin American Spanish uses
  Mexican Spanish. *(client; the server's locale files are filled by the same script)*

- **Drift spots in white spray paint (2738)** (direct request) : the start and finish lines,
  and the edges of any spot without its own edge paint picked, are white spray paint instead
  of chalk. A spot saved with chalk picked keeps it (Edge lines, in the editor). *(client
  only)*

- **A drift spot's 3rd and 4th signs go by the finish (2737)** (direct request) : they stood
  right on the 1st and 2nd, beside the start. Now the right then the left of the finish line,
  3 m before it, facing the cars coming to it. *(client only)*

- **Drift spots : the gate posts gone, a lighter sign marker (2736)** (direct request) : the
  green and white posts at the ends of the start and finish lines are taken out, the paint
  and signs show where a spot is. In the editor a sign shows its label only, the big ball and
  arrow over it gone (the gizmo shows the picked one). *(client only)*

- **Drift spots painted, with signs (2735)** (direct request) : the start and finish lines are
  chalk painted across the road, and the edges painted along the curve in the spot's own
  "Edge lines" paint (any of the prop picker's paints, or none ; chalk by default). Every spot
  needs at least one drift sign : added beside the start in Config > Freeroam > Drift spots,
  moved and turned with the gizmo, up to 4. A spot without one can't be saved (the editor says
  which), but spots saved before signs still load and run until they're next edited. The paint
  and signs are the same for every player, solid signs included ; while editing they follow
  the changes and aren't solid. The coloured debug lines across the gates and along the edges
  are gone. *(client and server : the server keeps the new
  fields and refuses a save without a sign)*

- **Drift spots curve smoothly between their points (2734)** (direct request) : the route and
  its edges are a smooth curve through the points instead of straight lines from one to the
  next, in the editor and when driven, and the corridor a run has to stay in follows the same
  curve. The width eases from one point's to the next's. Nothing to change in saved spots.
  *(client only)*
- **Less in the game's log (2734)** (direct request) : the clock's sync result and the police
  arrest check's distance and speed readings no longer print. *(client only)*

- **The GitHub page opens from the F4 menu again (2733)** (direct request) : About > "Open
  GitHub page" opens it in the player's own browser, through beamng.com's link proxy since the
  game only lets its own site through. "Copy GitHub link" taken out (direct request) : the link
  is still copied if the game can't open a browser. *(client only)*

- **The new props sorted out (2732)** (direct request) : the spectator grid's and big tape's
  centre pieces taken out again, the tarp's corner beside the tarp, the old drums beside the
  barrels. Pictured from their other side : the basic and highway guardrails and the highway
  end, both guardrail rails, the painted concrete fence barrier, both barrier fences, the
  chain-link fence, the timing board ; the barrier segments too, and placed the other way round.
  The screen fences stood on their posts' feet (direct report : sunk 1.52 m), the speed bump's
  ends turned to line up with its middle (direct report). Previews made again (v8). *(client
  only)*

- **No map names in the new props' names (2731)** (direct request) : East Coast's guardrail
  pieces and chain-link fence, West Coast's curb, Italy's mesh fences and bump (now "Road
  bump"), Driver Training's speed bump pieces. Italy's copies of the highway guardrail and its
  end left out again : the same mesh as the shared ones but for a level-of-detail distance, so
  without the map name they'd be two identical entries. *(client only)*

- **93 more curated props (2730)** (direct request), a new **Rocks** category among them : the
  game's old metal drums, debris pile, flag and string tinsel, basic and highway guardrails, old chain-link fence, curb module, another spectator grid and tape, a
  corner tarp, brick walls with railings and a brick column, and every desert rock but their
  low-detail copies ; and the maps' own : East Coast's guardrail pieces and chain-link fence, West
  Coast's curb, curb ramp, barrier fences, screen fences and centre divider, the shared speed bump
  and Driver Training's three-piece one, Italy's bump, airport wall and mesh fences, Automation's
  skidpad target and concrete fence barriers, Driver Training's barrier segments, Industrial's mesh
  fences, gate and metal barrier, Jungle Rock's heavy duty fence. Stood on their origin where the
  maps sink them into the ground or their collision reaches below them (West Coast's curb floated,
  direct report), centred where they're placed when their origin is at one end (a new `yOffset`
  beside `xOffset`). *(client only)*

- **Props placed and pictured the right way round, and a Lights category (2729)** (direct
  request). Placed a quarter turn counterclockwise from before : both arrow signs, both arrow
  boards, the construction sign, the checkpoint and finish signs, the feather and teardrop flags,
  both rally gates and every ramp ; the pacenote boards a half turn. Props already placed keep
  how they stand. Pictured from their other side : the teardrop flag, the start lights, the drift
  sign, the straight pacenote board, the signboards, construction signs B and C, the arrow signs
  and the Italian guardrail ; the fold chair as it was before 2727, the 2x2 flip ramp like the
  other ramps again. The spotlight stands lower (0.12 m up, not 0.2). The lamps, street lights
  and floodlights have a Lights category of their own, in the curated props and the prefabs (the
  floodlights on their mounts, the ceiling lights). *(client only)*

- **The editors' snap to ground switches the selected props' "Follow the ground" with it (2728)**
  (direct request). Snapping turned off turns it off for what's selected (a prop, a prefab, a line,
  a curb, a painted line, several at once), turned on again turns it back on : the prop back on
  the ground, laid on its tilt. *(client only)*

- **Fix (2727) : prop pictures turned round since 0.40** (direct report : the arrow boards shown
  from the back). 0.40's preview puts its camera on the other side of a mesh for the same turn :
  the curated meshes with a view of their own (the construction signs, the rally corner markers,
  the fold chair) showed their backs, the lying ones (the flag markers, the metal fence) came out
  upside down, and a mesh about as good from both sides (the arrow boards) got its other side.
  Every turn now makes up for it, the arrow boards always get their face, and the pictures are
  all made again once. The 2x2 flip ramp's was right as 0.40 drew it (direct report, 2728) : kept
  so. *(client only)*

- **Security review of the plugin API (2726 / 2471)** (direct request). Players can't reach it :
  their games can't send it requests or fake its events, and everything plugins show is drawn as
  plain text. Five weak spots fixed :
  - **`{{` in plugin text** : the game's translate filter (a plugin's select choices, its config
    tab's title) and its toasts run what's in `{{ }}` as code. Harmless while a plugin writes its
    own text, not once it passes on what players typed. Every text a plugin sends (ready-block
    reasons too) now gets an invisible space between the braces. The toasts' own guard missed
    `{{{` : fixed too.
  - **A guest's nickname can't be an account's name** any more (a connected player's, or any
    account that ever joined, in any case) : leaderboards are kept by name, so a guest called
    "Bob" put times on the account Bob's entries, and a website sync couldn't tell.
  - **An empty `players` list is nobody** for overlays and HUD messages (it was everyone) : a
    plugin filtering its list down to no one broadcast what was meant for a few.
  - **`ConfigChanged` leaves secrets out** (`secretsSet` says which are set) : every plugin gets
    it, so a plugin passing events on to Discord passed API keys on. The helper reads them with
    `config.get` for its own plugin, so `BJ.configTab`'s callback still gets them all.
  - **Only connected player IDs count** in `players` (overlays, messages, pages) : BeamMP gives a
    player's ID to the next one who connects after they leave, who got what was meant for them.
  *(server and client ; plugins pick the new helper up on their next start)*

- **Fix (2725) : the sidebar only showed once you spawned a car** (direct report). Since the join's
  caches got faster (2713), they land about half a second after the UI reload, before BeamJoy's
  windows have mounted : the one push saying "show the sidebar" (and the windows' sizes) went to
  no one, and only the next update of your own player (a spawn) sent it again. The sidebar, the
  config window and the HUD now ask for their state when they mount. *(client only)*

- **Skid marks in the Paint tab (2724)** (direct request), under Tyre marks : "Skid marks" and
  "Skid marks, light" (Italy's two, streaks of several tyres, 4 m wide by default and kept in
  their proportions at any width), "Tyre line, one tyre" (0.25 m) and "Tyre lines, one car" (a
  pair 1.8 m apart), the Automation Test Track's. The game defines each in that one map only, so
  they're the mod's own materials (art/beamjoy/paints) on the game's shared textures : nothing
  copied, on every map. Fade in and out at their ends like the other tyre marks.
- **The props drawer opens at the screen's left edge (2723)** (direct request), level with the
  config window, its preview between the two when there's room. Beside the window as before only
  when the window is too far left for that ; one moved by its header stays where it was left, and
  its "put it back" button (and double-click) now brings it back to the left edge.
- **The controls bar stays when no prop is armed (2723)** (direct request : the bar at the bottom
  of the screen while placing, kept to show the other actions when they're there). In the props
  section, with props placed and none armed, it shows what can be done with what's selected :
  nothing (select one, Ctrl + click several, Shift + click one of a group alone) ; props (the
  gizmo moves, turns or resizes them by its tool, Delete, Ctrl + click, another click) ; a line,
  curb, wall or painted line alone (drag a handle, Ctrl + drag the whole line, click the line to add
  a point, Alt + click to extend it, Delete it or the point held).
- **Fix (2721) : a paint's lines never showed** (direct reports on 2718 to 2720 : the paints that
  didn't follow the mouse smoothly before showed neither while being placed nor once placed, a
  frame's flash then nothing, until the paint was picked again after placing one, then fine,
  dragged too ; the zebra, the yellow line and the short dashes always fine). Those three are
  paints West Coast's own decal roads use all over. On 0.40 the game batches decal roads by place
  and material : a decal that starts its material's batch somewhere shows until the batch takes
  over, then never ; one added to a batch already there shows (the placed line there when the paint
  was picked again, the map's own roads for the zebra). Not the shaders : 2719 and 2720 compiled
  them on the spot (made in 0 to 6 ms) and changed nothing, 2720's throwaway first decal being
  deleted before the real line came. Now a paint's lines never start a batch : in every 25 m square
  a line goes through (and those around it, where a drag goes on), an anchor of its paint, a decal
  tiny and faded out, is laid first and kept until the map is left, and the line is made once the
  anchors under it have stood 300 ms. A new line comes that late the first time a paint is used
  somewhere on a map ; nothing shown ever blanks (one dragged into a new area, or changed to a
  paint not anchored there yet, keeps what it showed until then, direct request : no blank). The
  log has "paint <id> : its first anchors stand" once per paint. Maps without a terrain (flat
  meshes, no batches) as before.
  - **anchors laid as the paint is armed (2722)** (direct report : it works, a third of a second
    late) : picking a paint in the editor lays its anchors at once over 125 m around where you
    look, under you and where the mouse last was, so they mostly stand by the time the mouse is
    back over the world and the ghost shows at once there.
- **Passive races in the player settings (2718)** (direct request). Settings has a new Passive
  races section, saved on this PC for every server : "Take part in passive races" (on by
  default ; off, their start gates aren't shown or timed for you, and a run you're on ends). Only
  your own game : others still run them.
  - **no waypoint beam on a passive run (2719)** (direct request : beams off for passive races
    altogether, no toggle). The next gate is shown on the minimap only, whatever the race sets
    for its grid races (they keep their beams). 2718's "Waypoint beams" toggle is gone.
- **The prop picker no longer freezes while making its previews (2718)** (direct report, with the
  log : scrolling the picker froze the game up to a second at a time). Each new mesh's preview had
  its shaders compiled on the spot (so its first picture wasn't empty), holding the
  game until they were done ; harmless while the game's shader cache knew them, but 0.40 starts
  that cache over, and every material it hadn't seen yet cost up to a second. Now the mesh is first
  shown to the preview as the game shows anything, its shaders compiled in the background while
  the game runs on, until the preview shows the whole mesh (a material still compiling isn't drawn
  at all), unchanged for 8 frames, and the game has made no new shader meanwhile ; only then is it
  made again compiled on the spot, as before, with next to nothing left to compile. And the next
  two meshes waiting are started compiling meanwhile (direct request), each shown to a preview of
  its own, so they're mostly ready by their turn : the previews come about twice as fast on a cold
  cache. The pictures are made the same way as before ; a mesh whose shaders were known takes
  about a tenth of a second more, one still compiling waits for it (at most about 2.5 s). A
  preview step still taking long is now logged, with what it was doing.
- **0.40's lamps light up from the prop picker (2717)** (direct request : check every new light on
  Italy). 0.40 rebuilt Italy's lighting on a new set of lamps (the game's
  /assets/meshes/props/urban/lighting/) and placed some 8,600 lights on them ; none of those lamps
  was in the mod's list, so placed from the prop picker they stayed dark. Added, each lit where and
  as Italy lights it (its position, aim, cone, reach, colour and brightness, its bulb glowing at
  night in Italy's colour) : the highway and street lamp posts, the sidewalk and hanging street
  lamps, the town wall lantern (dim, as there), the 100 W / 500 W / 1000 W floodlights (facing out
  of their glass ; their mounts and poles are only the bracket), the airport's new light mast and
  the port's floodlight mast (an older Italy lamp that was missing too). Checked against the map
  itself : on every one of Italy's own copies, its lights sit on the mod's lamp heads and shine the
  same way (Italy's hand-aimed floodlights within 40 degrees). 0.40's new light units ("intensity",
  in lumens or candelas) don't change the mod's lights : the game keeps the brightness it sets in
  step with them.
  - **in the prop picker's lists** (direct request) : the game's own lamps (every map's, not only
    Italy's) are in Curated > Scenery : the highway and street lamp posts, the sidewalk and hanging
    street lamps, the wall lantern and the three floodlights. And in Prefabs > Scenery, each
    floodlight in its bracket as the game sets them (the lamp at the bracket's pivot) : the 100 W,
    500 W and 1000 W on their ground bracket, looking up 30 degrees (as the game's own 100 W ones),
    and the 500 W and 1000 W on their pole, the pole stood on the ground, looking down 35 degrees
    (as Italy's upright ones). The brackets alone stay in the full mesh list.
- **The temperature syncs with the weather (2717 / 2470)** (direct request). 0.40's environment
  panel has a temperature (its average, daily low and daily high : a curve over the day the game
  follows with the clock). With weather sync on, an admin's change in it now reaches everyone, as
  clouds, fog and wind do ; anyone else's is dropped, their panel back on the synced one ; the
  panel's reset puts everyone back on the map's own temperature ; a player whose map reloads gets
  it back. The server keeps it (a sane curve only : at least 2 points, times in order, -50 to 60
  degrees C), and a new map starts on its own temperature, as for the rest of the weather. Plugins
  read and set it with the rest of the weather (`temperatureCurveOverrideC`, see the API's
  README). Needs server 2470 (an older server drops it).
- **BeamNG 0.40 and BeamMP 4.23.1 (2716)** (direct request : check nothing broke). Every game
  function and extension the mod calls or replaces was compared between 0.39.4 and 0.40 ; none was
  removed. What did change, fixed (for 0.40 only : players are expected to update, direct request) :
  - **the welcome panel never showed** : 0.40 removed the game's old intro popup the mod used (its
    "introPopupTutorial" event had no listener left). It now opens in the game's new tutorial popup
    (the title as its heading, the image, the panel's HTML over it, unchanged : checked through the
    game's own text formatter), and the game's own close report hands the controller back ;
  - **clicking another player's car** (its doors, its horn) : the game keeps the held trigger per
    player since 0.40, so the mod's stand-in no longer lit the trigger up while it was held, and it
    dropped the new player argument when handing other clicks to the game ;
  - **0.40's seats** : every seat now has its own "get in here" box, which seats whoever runs it. The
    mod sends a click on another player's car to its owner to run, so clicking someone's back seat
    would have moved them into their own back seat, where a passenger can't drive. A seat box is no
    longer sent (the game handles it as on any car : it only moves the clicker's own view), and an
    owner never runs one sent to them ;
  - **picking a car while walking** : the game renamed what the mod read to know the unicycle it
    tracks, so the mod would have deleted a unicycle BeamMP was about to delete itself ;
  - **disconnecting** : BeamMP reloads Lua after a Disconnect, and one of the mod's extensions (its
    UI messenger) could outlive the mod's unload, so the reload logged "could not reload extension
    after Lua reload: beamjoy_communications_ui". Everything of the mod's left is unloaded on leave ;
  - the frame-rate check on joining no longer uses getConsoleVariable (obsolete in 0.40, a warning
    in the console) ;
  - **the bus's stop display font** : 0.40 moved the game's fonts into folders, so the display the
    mod replaces pointed to a font that no longer exists ;
  - checked and unchanged for the mod : BeamMP 4.22.6 -> 4.23.1 (every function, hook and vehicle
    module the mod uses is the same) ; the game's police chases (moved into its traffic code, same
    fields and rules) ; its drift spots ; its dragstrips (same data, phases and end-line hook). One
    difference on the game's own dragstrips : 0.40 stamps each mark one physics frame earlier (when
    it was really crossed), so a run there times slightly quicker than the same run on 0.39, and
    leaderboard records set before the update are a hair slower. BeamJoy's own dragstrips time
    themselves and are unaffected.
  - a replay the mod blocks is now reported to the game's replay browser as not loaded.
- **Drift spots and dragstrips (2715 / 2469)** (direct requests) :
  - drift zones are now called **drift spots** and drag strips **dragstrips**, everywhere a player
    reads them (the Freeroam config sections, the Big Map, the leaderboards, the drift panel, the
    server's messages). A spot or a strip still on its old default name ("Drift zone 3", "Drag strip
    1") takes the new one when it's next loaded or saved ;
  - no more name floating over a drift spot's start in the world ;
  - **a width per point** : in Config > Freeroam > Drift spots, the selected spot shows a handle at
    each end of every point's line across the route. Drag one, as a race gate's edge : the other end
    stays put and the point moves to the middle (with Ctrl held, both sides move and the point
    stays). The corridor narrows and widens from point to point, and the start and finish gates are
    their points' width. The width slider sets every point at once, each point's row shows its own,
    and a new point takes its neighbours' width halfway. Spots from before keep their one width at
    every point. Needs server 2469 to keep the widths (an older server drops them on save).
- **Fix (2714) : every paint's ghost keeps up with the mouse** (direct report on 2712 : only the
  zebra, the yellow line and the short dashes did, every other paint flashed in and out). Those
  three are the line paints West Coast's own decal roads use most, the white line only 3 times and
  the mod's own materials never : the game draws decal roads grouped by material, and the line's
  old decal was deleted before its new one was made, leaving a rarely used material's group empty
  and the new line blank a moment. The new decal is now made first, then the old one deleted. A
  line leaving a set (the ghost when the line is placed, a line removed) keeps its decal two more
  updates, so the placed line is already there when the ghost goes.
- **Faster join (2713 / 2468) : the sidebar and the weather no longer wait 7-10 s after the UI
  reload** (direct report : "it seems slower than it was about a month ago"). Everything the server
  sends at a join went in one message, paced at one 20 KB part per 100 ms, and race props had made
  it big (West Coast : 1.16 MB of races, 80% of it props). Now :
  - a race's props aren't in the races cache any more (West Coast's races : 59 parts to 13). The
    cache carries their count and a revision ; a client asks for one race's props (`raceProps`)
    when it joins or watches that race, or opens it in the editor. The race editor can't save a
    race while its props are still on their way (a toast says so), so a save never drops them ;
  - the join's caches go in two messages : the small ones first (settings, players, environment...
    the sidebar and the weather wait on that one), then races, vehicle presets and shared builds.
  The pacing itself is unchanged (two parts per tick is still in TODO.md, it loosens the guard
  against the launcher's zlib crash).
- **Fix (2713 / 2468) : the date moves on at midnight** (direct report : "the date doesn't seem to
  move forwards in multiplayer or singleplayer", the moon jumping back a day at midnight). The sky
  is drawn from the time and the date, and nothing ever moved the date on. With time sync on, the
  shared clock (envClock.advance) now counts the midnights it goes past : every client moves the
  engine's date on the frame it passes midnight, and the server moves the synced date (the plugin
  API's date too). With time sync off, the engine's own clock playing past midnight moves its date
  on as well (a time picked in the panel doesn't).

- **Fix (2712) : painted lines follow the mouse again** (direct report, 2710 : "none of the lines
  are updating their position when you are about to place unless you stop moving the mouse"). A
  decal reshaped in place only shows its new shape once the changes stop, so 2710's reshaping is
  undone : a line being placed or dragged is made anew every frame, as before 2708. The two rubbers
  (the rubbered-in racing line, Track rubber) are now the mod's own copies of the game's materials,
  the same textures without the dynamic reflections that made a new one slow to show and costly.

- **New paint (2711) : Track rubber** (marks), the race tracks' own heavy rubber : one wide dark
  band, 4 m wide by default, fading in and out over 8 m at its ends.

- **Fix (2710, undone by 2712) : dragging a painted line** (direct report : the rubbered-in racing line still only
  showed once the mouse stopped, and the zebra crossing, smooth before, became jumpy). A dragged or
  placed line is now reshaped on its decal (its nodes replaced, as the game's Road Architect does)
  instead of a new decal made each time : the rubber's material, unlike the others, was costly to
  set up anew. Back to every frame, as before 2708 ; only a line that still takes 12 ms or more to
  make waits between drag steps (8 a second).

- **Fix (2709) : the Focus control couldn't reach the drag strip's Open timeslip** (direct report).
  Once a run is over, the Focus control gives the drag overlay the pad, its Open timeslip button
  under the cursor : A opens the timeslip, B lets go. The timeslip now takes the pad itself while
  it's open (B only closed it when something else happened to hold the menu inputs) : left / right
  between Open leaderboard and Close, A presses, B closes.

- **Fix (2708) : painted lines** (direct report : "the chevrons and yellow and black stripes paint
  look very different from their previews", the tyre marks "stop abruptly with no clean end", the
  rubbered-in racing line "takes 100% cpu usage when placing/moving it").
  - Yellow and black stripes : the game's `line_yellowblack` is really a double yellow line with
    reflectors, and the game has no yellow and black stripes. They're now the mod's own paint
    (`art/beamjoy/paints`, made from the game's slanted stripes, so worn as they are), its material
    loaded the first time it's used.
  - Chevrons : the game's texture is one V a square, stretched 7 m long before ; now a V every
    width. Their drawer picture shows V's.
  - New **Slanted stripes** paint (the game's own, the white 45-degree hatching of a track edge).
  - Rubbered-in racing line and dirt tyre tracks fade in and out over 4 m at their ends (a quarter
    of the line when it's shorter).
  - A painted line being dragged or placed is made again at most 8 times a second instead of every
    frame (a wide decal over objects costs a lot to make), its last position made as soon as the
    drag stops.

- **Fix (2707) : a ghosted car's build photo came out see-through** (direct request : "the
  ghosting visual should also be disabled for the photo"). While the photo is taken, the car shows
  solid (`beamjoy_vehicles.setPhotoSubject`, checked first in `computeDisplayAlpha`, so anything
  that reapplies the transparency meanwhile keeps it solid too), and its real look comes back as
  soon as the shot is done or times out. Only the look : its ghost state (collisions) isn't touched.

- **Fix (2706) : a new build photo didn't show in the preset editor** (reported with the CEF log
  line "Resource cancel URL=unsafe:data:image/jpeg;base64,..."). The game's UI only lets an `<img>`
  load http/ftp/file/local addresses (its `imgSrcSanitizationWhitelist`), so Angular turned the
  photo's `data:` address into `unsafe:` and CEF cancelled it. The photo is now drawn as the box's
  background, which that filter doesn't touch. A saved build's photo file is asked for with its hash
  (`bjs_<id>.jpg?v=<hash>`), so a retaken photo isn't the old one from CEF's cache.

- **New : shared builds get a real photo in the vehicle selector** (direct request : "wasn't there
  supposed to be photos with the configs? it just shows the default vehicle"). Adding a custom car
  in Config > Vehicle Presets now takes a photo of it where it stands, with the game's own
  thumbnail framing and camera (the same steps its "Save configuration" preview uses : a separate
  camera view, so the player's own camera, the car and the physics aren't touched ; the game's UI
  hides for a moment while it's taken). Each build row in the editor shows its photo, with "Retake
  photo" (when you're in that build : park it somewhere nicer and take it again), saved with the
  preset. The server keeps the photos apart from the builds (`vehicleBuildPhotos.json`) and each
  player's game asks for a photo it doesn't have yet, once, writing it as the build's tile picture
  (the model's own picture stands in until it arrives, and for builds made before this). Photos are
  checked on the server (a JPEG, at most 200,000 characters of base64) and dropped with their build.
  Real bug caught while testing it : the server's JSON writer turns a table keyed "5", "7" into a
  list of nulls, which would have lost every photo on save ; they're stored as a list of
  {id, data}.

- **Fix : a personal saved configuration added to a vehicle preset as a plain entry, not a shared
  build** (seen live : an FCV saved in the game showed as "Cherrier FCV (2020) - ?", with no
  "Shared build" tag or name box, and never reached the vehicle selector). The game's own Save now
  writes an info file next to a personal .pc, and BeamJoy took "has an info file" to mean "a
  factory or mod configuration". It now goes by where the .pc really is : the game's own folder or
  a mod this server sends is a normal entry, anything else (a personal save, a mod only you have)
  is captured as a shared build. A personal save's name box starts with the name it was saved
  under. A preset that already got such an entry : remove it and add the car again.

- **New : custom vehicles in vehicle presets, in everyone's vehicle selector** (direct request :
  players' custom vehicles in vehicle presets, available to all players in the vehicle selector).
  In Config > Vehicle Presets, "Add current vehicle" now also takes a custom setup or a personal
  saved configuration, which used to be refused because other players don't have its file. It
  becomes a **shared build** : you name it, the server keeps its parts, tuning and paint, and every
  player's game writes it as a real configuration file (`vehicles/<model>/bjs_<id>.pc` with its
  info file and the model's picture), so it's a normal tile in the vehicle selector, named
  "<name> (<who added it>)", and races, derby and hunter can use it in their vehicle pools like
  any factory config. The files belong to the server : removed when leaving it, and leftovers from
  a crash are cleared on the next join. A preset can keep its builds out of the selector ("Show its
  shared builds in everyone's vehicle selector", on by default) : they then only show while an
  activity uses the preset as its pool. Build names are unique per vehicle (case and spaces
  ignored), checked as you type and by the server ; the same build added again (or to another
  preset) is one build, and renaming it renames it everywhere. A build using parts from a mod the
  server doesn't send is refused, naming the mod. Builds no preset uses any more are deleted.
  Staff only, through the existing EditVehiclePresets permission. The picture is the model's own :
  the game's thumbnail tool takes over the camera and physics, not safe in multiplayer.

- **New : plugins can add pages to the main window** (direct request : plugins adding "their own
  tabs to the main hud and sidebar hud"). A page is a button on the side rail opening its own
  panel, a tab in the full window, or both, with the plugin's title and one of BeamJoy's icons.
  Plugins describe it in blocks and BeamJoy draws it in its own look, as plain text : headings,
  text, tables (your row highlighted), plates, timers, bars, and input fields and buttons players
  use. A click goes back to the plugin with the fields' values (checked), and opening a page tells
  it too, so it can show each player their own version (their place in a league). Pages can be
  for staff only, or for some players. A few at most (4 on the rail, 6 tabs), and each page says
  which plugin it comes from. Works with the controller like BeamJoy's own panels. Through the
  plugin API (`pages.register`, `pages.update`, `pages.unregister`, events `PageOpened` and
  `PageAction` ; the helper's `BJ.page`, `BJ.updatePage`, `BJ.onPageOpened`, `BJ.onPageAction`) ;
  the BJClasses example gets a League page.

- **Security : the plugin API only answers server plugins.** A player's game can fire any server
  event, the API's included. Such requests already came to nothing (BeamMP puts the player's ID
  where the JSON goes), but only by luck : BeamJoy now refuses them on purpose and logs the player
  who tried, and the helper ignores them on BeamJoy's events too. The API's README has a new
  Security section : what plugins can and can't do, what reaches players' games (plain text only,
  never HTML or scripts), secrets, players' data.

- **New : plugins can add options to races, labels to results and leaderboards, and tabs to the
  config window** (direct request : "a way for plugins to add categories and options", in the race
  editor too). Through the plugin API (`BeamJoyServer/api/README.md`) :
  - **Race options** : a plugin adds sections of settings (toggles, choices, sliders, text) to the
    race start menu and the race editor, drawn like BeamJoy's own. The editor sets a race's values,
    the start menu can change them for one race (or not, per option). The values chosen come with
    the race to every plugin (race events, hooks, `races.sessions`), and show in the lobby's race
    details.
  - **Fields** : a plugin puts labels on a racer's result and their leaderboard entry ("GT",
    "25 pts", "Team Red"), shown as small tags beside the name in the results and leaderboards. A
    leaderboard still keeps one entry per player : the labels describe the run that set the time.
    A race option can be shown as a label by itself (a race's class).
  - **Config tabs** : a plugin gets a tab of its own settings in the config window (new
    permission `EditPluginConfig`, admins by default). BeamJoy stores the values ; secret ones (an
    API key) never reach a player's game ; buttons send the plugin a click.
  - The helper gets `BJ.raceOptions`, `BJ.configTab` and `BJ.onConfigAction`, and a third example
    plugin, `api/example/BJClasses`, uses all of it : race classes, the cars of each class set in
    its config tab, other cars refused at ready-up, the class and league points on results and
    leaderboard entries.

- **New : plugins can take part in races, show overlays and set the time and weather** (direct
  request : modular plugins on top of BeamJoy). The plugin API (`BeamJoyServer/api/README.md`)
  grows past reading :
  - **Hooks**, questions BeamJoy asks plugins before it goes on : `raceReady` (a plugin can
    refuse a racer's ready-up ; the racer sees "Checking…", then the reason, in the lobby and as a
    message) and `gridOrder` (a plugin decides the order cars start in). A plugin that doesn't
    answer in time is left out ; one that misses 3 times in a row is dropped, so a removed plugin
    can't hold races up.
  - **Race events with server times** : a lobby opening, the countdown (with the grid and when the
    light goes green), the green light, every lap (with its sectors), a racer finishing, a racer
    out (retired, disconnected or disqualified), a race closed without a result. A finished
    race's results now carry every racer's laps and sector times.
  - **Calls** : `race.setGridOrder`, `race.unready` (with a reason the racer sees),
    `races.sessions` (the races being run), `environment.set` (time, day/night cycle, date,
    weather), `hud.message` (a line across BeamJoy's HUD), and `EnvironmentChanged` when time or
    weather changes.
  - **Activity overlays** : a plugin shows players an overlay where the race HUD goes, either in
    the race HUD's own look (it sends the values : title, position, gaps, lap, a running timer,
    sectors, standings with your own row highlighted...) or laid out its own way (blocks of text,
    rows, timers, bars, tables). It can hide BeamJoy's race HUD while it's up. Plain text only,
    checked on the server ; players who join later get them too.
  - The helper gets `BJ.hook`, and a second example plugin, `api/example/BJRaceControl`, uses all
    of it : no ready-up for guests without a nickname, fastest leaderboard time at the front of
    the grid, and a live timing overlay that turns into the results.

- **Changed : nicknames are for guests only** (direct request : BeamMP accounts are back). A player
  logged in to a BeamMP account keeps their account name everywhere (nametag, player list,
  leaderboards) and no longer gets the nickname prompt on joining ; the **Change nickname** button
  only shows for guests, and `/nickname` tells an account player why it doesn't apply. Guests still
  get the prompt, since their BeamMP name changes every time their launcher restarts. The prompt's
  text now says so, in every language. The client asks the server whether it's a guest before
  showing the prompt ; a server that doesn't answer within 5 s (an older one) gets the prompt
  shown as before. Times an account player set under a nickname stay under that nickname.

- **New : a plugin API** (direct request : your own server plugins reading BeamJoy's data, e.g. a
  website kept in sync with the race leaderboards, or a Discord bot). A plugin in its own folder in
  `Resources/Server` can ask BeamJoy for its races, leaderboards (any map, grid and freeroam
  boards), maps, online players and time/weather, and hear about new times, races changed, races
  finished, map changes and players joining/leaving. Read-only. Everything is documented in
  `BeamJoyServer/api/README.md`, with a helper library plugins load straight from BeamJoy's folder
  (`BeamJoyServer/api/BeamJoyAPI.lua`, so it always matches the BeamJoy installed) and an example
  plugin that exports every map's leaderboards to JSON files
  (`BeamJoyServer/api/example/BJLeaderboardExport`, to copy into `Resources/Server`).
  Leaderboard times now also record whether they were set under a BeamMP account name, a guest's
  BeamJoy nickname or a plain guest name, so a website can leave out guests without a nickname (the
  example plugin does) ; times saved before this are "unknown". *(server only)*

- **Fixed : a racer who left mid-race was missing from the race's Discord results** once retired
  : they were taken for the debug ghost (any negative player id), and they're now listed as not
  finished. *(server only)*

- **Fixed : a race never ended after a racer left mid-race** (direct report). A racer who
  disconnects keeps their place for the rejoin grace period, and the race waited for them to the
  end of it even once everyone still there had finished. Now, when the last racer still on the
  server finishes or retires, anyone still away is retired and the race ends. The last racer still
  going dropping out themselves is still waited for, as before. *(server only)*

- **New : a curb or a wall can be made wider or narrower at any end or node** (direct request) :
  select one (its button in the props list, or click it in the world) and set **Width here** under
  the profile, in metres, from a quarter of the profile's own width to four times it ; **Reset**
  puts it back. Between two ends or nodes the width eases from one to the other. A node added on
  the path takes the width the curb already had there, and a line made longer keeps its end's
  width. The ground under it is measured as wide as it is. *(client and server : the server keeps
  each point's width, so it needs this server build too, or saved widths are lost)*

- **Fixed : a curb's edge sank into ground that isn't level** (direct report) : a curb or a wall
  was stood at the ground's height under the middle of its line only, so on a cambered road its
  low edge went under. The editor now measures the ground across its whole width and stands each
  point on the highest found (no more than 30 cm above its middle). Curbs already placed are
  measured again once moved or reshaped. *(client)*

- **New : a raised sawtooth curb** (direct request, from screenshots) : the Curbs & walls tab has a
  red and white sawtooth curb. It's a row of raised blocks a metre long, each
  ramping up from almost the ground to 7 cm along the line (from its first point to its last), then
  dropping steeply to the next block's foot. Its top slopes across its whole width, from the
  ground at the road's edge up to its outer edge, which is bevelled, so each comes in two : left
  and right, for the side of the road it goes on (draw the line the way cars go). A curb's shape
  can now change
  along its length, not only across it. The grooved curb blocks of build 2689 were the wrong shape
  and are gone ; any already placed no longer show. *(client)*

- **New : a line's ends and nodes can be clicked and dragged** (direct request) : keep the mouse
  button down on an end or a node, or right after clicking the path to add a node or Alt+clicking to
  add an end, and it follows the mouse until it's let go, on lines of props, curbs, walls and
  painted lines alike. Over the ground with snapping on, level at its own height otherwise ; a plain
  click still only selects it (or leaves the new one where it was added). *(client)*

- **Fixed : the promote/demote buttons' tooltip kept the rank it showed first** (direct report).
  Every title in the UI is turned into BeamJoy's own tooltip once ; a title that changed afterwards
  was never read again. Changed titles are now taken again, for every tooltip of the kind. *(client)*

- **Fixed : nametags didn't show a nickname** (direct report). A player's tag text was built once
  and kept ; it's now built again whenever that player's data comes from the server. *(client)*

- **Fix : painted lines now show on maps without a terrain** (direct report : nothing at all on
  Mondello Park, a map that's one big mesh). There, the game builds a decal road all right but never
  draws it, whatever its settings (tested in game). On such a map a painted line is now a thin flat
  mesh in the same paint, 2 cm over the ground, never solid : cars don't feel it. Maps with a terrain
  keep their decals, whose points now also start 2 m over the ground for the ray the game casts down
  to lay them over a mesh road (as its own Road Architect does). *(client)*

- **New : lines bend through as many nodes as you like** (direct request : like the game's own spline
  editor), for lines of props, curbs, walls and painted lines alike. The line runs as a smooth curve
  through every node, its props spread evenly along it. With a line selected, click its path to add a
  node there, Alt+click the ground to make it longer from its nearer end (that end becoming a node),
  and Delete takes the selected node out instead of the whole line. In the props list, the line's
  nodes are numbered between its two ends to select them, with "+ Node" (halfway to the next point),
  "Remove node" and "Straighten" (every node out). Ctrl+drag on a node moves the whole line. A line
  bent before keeps its exact curve ; its bend becomes its first node once it's edited. *(client +
  server : the server keeps the nodes when a race or an arena is saved)*

- **Fixed : a race's gates and start positions didn't show when it was opened** (direct report :
  they only appeared once one was selected). Opening a race, saving it as a new one or importing a
  code now draws them at once. *(client only)*

- **Fixed : "Follow the ground" came back on when a line was moved** (direct report). A line moved
  or reshaped with snapping on keeps its own setting ; with snapping off it still stops following
  the ground. A line copied with the eyedropper keeps its setting too. *(client only)*

- **Fixed : turning an eyedropped line with the wheel turned its props twice** (direct report : the
  props spun on their own while the line turned). They keep their turn along the line. *(client
  only)*

- **Fixed : Ctrl+click on the selected row of the props list cleared the whole selection** (direct
  report) instead of taking that prop out. *(client only)*

- **Fixed : the end cap's turn button seemed to do nothing** (direct report). It turned the cap half
  round, which looks the same on a cap that's alike front and back ; it now turns it a quarter
  turn each press. *(client only)*

- **Fixed : clicking props close together picked the wrong one** (direct report : the mouse raycast
  was inaccurate). A click now goes to the mesh under the mouse (the nearest one the ray meets, a
  line's props and end caps included), or to a curb, wall or painted line passed over ; a line's end
  or bend handle wins only when the mouse is on the drawn handle. *(client only)*

- **Changed : "Fixed gap" starts with the props end to end** (direct request). Turned on, a line's
  gap is its mesh's own length along the line (no gap between props) instead of its spacing at the
  time. *(client only)*

- **Changed : the collision button on a selection of several props** (direct request) sets them all,
  to the opposite of the button pressed. *(client only)*

- **Changed : the Copy button's tooltip** is now always "Copy all/selected props" (direct request).
  *(client only)*

- **New : Ctrl+Shift+click adds or removes one prop of a group** (direct request), in the world and
  in the props list, without the rest of its group. Such props can be ungrouped on their own : the
  selection's Ungroup takes out only the props selected, and a single prop of a group selected
  (Shift+click) has its own Ungroup button. A group left with one prop stops being a group.
  *(client only)*

- **New : the eyedropper on a group** (direct request). On a prop of a group, or of a selection of
  several, it arms copies of them all, placed together round their middle at the mouse, turned by
  the wheel, stacked props staying stacked ; Shift+click on the eyedropper takes that prop alone.
  The copies are a group of their own. *(client only)*

- **New : "Follow the ground" for single props** (direct request). On, the prop stands on the
  ground, laid on its slope, wherever it's moved or turned ; off, it stands straight up. A prop
  placed with snapping on starts with it on, as do the props of a line split while it followed the
  ground. *(client + server : the server keeps the setting when a race or an arena is saved)*

- **Changed : typed values to two decimals** (direct request) for a prop's gap, size, turn and a
  painted line's width : the slider still moves in its own steps. *(client only)*

- **Fixed : the props selection bar scrolled out of sight** (direct report : "where did the option
  to make a group go?"). Group, Ungroup, Delete and Clear for several props selected sat at the top
  of the props list, and selecting a prop far down scrolled the list away from it. The bar now
  stays pinned to the top of the props panel. *(client only)*

- **Fixed : pasting props doubled them** (direct report : 357 props copied, 714 pasted into a race
  that had none). A Paste arriving again within 0.4 s of the last is dropped and logged
  (`beamjoy_propEditor` in beamng.log), and pasted props no longer share their positions with the
  originals or the clipboard. *(client only)*

- **Fixed : the props drawer's tabs wrapped** ("Curbs & walls", "All game meshes" on two lines,
  spilling out of their buttons). Each tab is now as wide as its label, on one line ; a drawer too
  narrow for them all scrolls them sideways. *(client only)*

- **New : painted lines in the props editor** (direct request, from the TODO). The props drawer has
  a new "Paint" tab with the game's own road paint : white and yellow lines, white dashed (long or
  short dashes), double yellow, yellow and black stripes, chevrons, zebra stripes ; for races a
  checkered line, a chalk line and spray paint (white, orange, green) ; and tyre marks (a
  rubbered-in racing line, dirt tyre tracks). Laid and edited like the curbs : drag along the
  ground (a click lays a 10 m one), its two ends and its middle handle, following the ground. Its
  paint and its width can be changed from the props list. Painted on the ground and on the map's
  own roads and bridges, over the map's paint ; never solid, left out of the AI's roads. Up to
  400 m each ; one counts as one prop every 40 m toward the 1000. *(client + server : the server
  keeps them when a race or an arena is saved)*

- **New : curbs and walls in the props editor** (direct request, from the TODO). The props drawer
  has a new "Curbs & walls" tab : red and white or blue and white raised curbs, a painted flat
  curb, a yellow sausage curb, a concrete jersey barrier (plain or painted red and white) and a
  1.5 m concrete wall. Drag along the ground to lay one (a click lays a 10 m one across your view)
  ; it's edited like a line of props : its two ends and its middle handle (bending it), Ctrl to
  move it whole, the gizmo for a selection, copy and paste, groups. Each is one piece swept along
  its path, following the ground (measured about every metre), painted ones striped about every
  metre (2 m on the barrier), so a bend has no joints and a whole run of kerb is one object. Its
  profile can be changed from the props list. Always solid once played (curbs rumble) ; never in
  the editor's preview unless the collision switch is on. Up to 400 m each ; one counts as one
  prop every 20 m toward the 1000. *(client + server : the server keeps them when a race or an
  arena is saved)*

- **New : Config > General > Freeroam > "Ghost players outside games"** (direct request : players
  in freeroam kept getting in racers' way). On, every player not in a race, Hunter, Infected or
  Derby (from its lobby to its end) drives as a ghost : they hit no car, so they can't hit the
  players in a game, nor each other. Spectators are ghosted too. Players in a game see the ghosts
  see-through ; outside games every car looks solid (as with collisions disabled). Off by default.
  Traffic isn't ghosted. *(client + server)*

- **Props list reworked** (direct request) :
  - out of the curated list : the guardrail post, the four sponsor fences, the drag time stand, the
    tire rack and the tarp ; out of the prefabs : the wood fence ;
  - new prefabs : the sponsor fence with the APM banner (the other three were already there), the
    drag strip's time board on its stand, and the garage's ceiling light, off and on, the lit one
    casting light day and night ;
  - the guardrail prefab stands 0.5 m higher (its rail was half in the ground), the spotlight 0.12 m
    higher, the timing board on the ground (its tower stood 6.86 m up in the air) ;
  - the flip ramps are centred where they're placed, as the other ramps are (their origin is a
    corner) ;
  - previews : the construction sign, the left pacenote board and the folding chair from their
    front, the 2 x 2 flip ramp from the side as the other ramps, and the flag markers and the metal
    fence standing (the preview drew them lying on their back : their files stand them up with a
    rotation the preview doesn't apply). Every preview is made again once (new cache folder).
  *(client)*
- **Fix : props from other maps without some of their materials** (direct report : the barrels
  under a tarp had no "tarpaulin" on East Coast). A material left behind by a map, mapping nothing
  any more, counted as the material being there, and blocked a copy of the same name ; and a
  material file's class spelt "material" (Automation Test Track's plasterboard, some of Utah's
  buildings') wasn't read as a material. *(client)*

- **Props in Hunter, Infected and Derby arenas** (direct request) : each arena editor has a Props
  tab with everything the race editor's has (the props drawer, lines, prefabs, groups, copy and
  paste between races and arenas, the collision switch...), saved with the arena and spawned for
  the players in its games and those watching, from the lobby until the game ends. The race
  editor's props became one shared editor (`ui/propEditor.lua`, `cmps/propEditor`, the drawer moved
  to `cmps/propDrawer`) that the race and arena editors host ; a world click picks the nearest of
  the editor's own markers and the props. The server's prop checks moved to `services/props.lua`,
  shared by races and the three arenas' saves ; a game's own copy of its arena leaves the props
  out (a derby game's goes to every client with each update). *(client + server)*
- **A new gate takes the selected gate's size** (direct request) : its width and height, or the
  last selected one's when none is, else the last gate's. *(client)*
- **Fix : props said solid whose mesh has no collision** (direct report : the showroom's backdrops,
  a ground plane). A mesh only has collision when it carries a collision mesh, and many don't (the
  maps make those solid by their visible mesh instead). Each mesh's own is now read from its file,
  once : the editor's list and the drawer say drive-through for those, and the prop's switch makes
  them solid by their visible mesh, as the maps do. Map races imported keep a prop the map made
  solid that way. The guardrail post had none either. *(client + server : the server keeps the
  switch both ways)*
- **Fix : selecting a prop turned the editor's collision switch off** ; only an edit does now (a
  gate's too). The copy button's tooltip no longer counts the props (direct request). *(client)*

- **Collision switch in the race editor** (direct request). The editor's props have no collision,
  so ones deleted or moved can't leave an invisible copy behind. A new button beside Fixed rotation
  makes them solid as in the race, to drive into them. Any edit to the props turns it back off, and
  their collision is rebuilt right then. *(client)*
- **Fix : the collision button didn't respond** (direct report). Lua's `x == false and false or
  nil` is always nil, so a prop could never be made drive-through, and the server dropped the
  setting the same way when saving. *(client + server)*
- **Fix : Ctrl+click didn't select several props** (direct report). Left Ctrl is the game's node
  grabber : held, it took every click in the world. The node grabber is off while the race editor
  is open (back on when it closes), and a list click also reads Ctrl and Shift from the game itself
  should the UI's click not carry them. *(client)*
- **End caps on lines** (direct request) : a mesh at either end of a line (a barrier's end piece),
  against its end prop and facing out, with a button to turn it round. *(client + server)*
- **Props follow the ground's tilt** (direct request), lines especially : each prop of a line is
  tilted as the ground under its whole length (from the ground at its two ends and two sides), and
  a single prop placed or moved with snapping on lies on the slope too, facing as it did.
  *(client + server)*
- **The eyedropper copies lines** (direct request) : on a line, a click lays a copy of the whole
  line at the mouse (the wheel turns it), a drag lays a new line like it, end caps included.
  *(client)*
- **Ctrl + wheel turns a prop being placed a degree at a time** (direct request). *(client)*
- **Keep placing and Fixed rotation moved beside the snapping button** (direct request). *(client)*
- The Move buttons read First end, Middle, Last end ; picking the alternate mesh no longer lights
  up Swap mesh ; Copy and Paste say how many props they take and that Copy takes the selection or
  everything (direct requests). *(client)*

- **Fix : fences and tarps on a bent line didn't join** (direct report). Each prop stood at its
  point on the curve facing the curve's way there, so a mesh whose origin is at one end (the
  spectator fences and tarps) swung its far end off the curve, leaving gaps and kinks of up to
  ~75 cm on a tight bend. Line props are now laid as the game's own spline tools lay rigid fence
  panels : the back end on the curve, the front end where the curve is exactly the mesh's length
  further across the ground, facing from one to the other, so neighbours meet end to end. A
  straight line is unchanged. *(client)*
- **Lamps cast light** (direct request) : the lamps from every map's meshes now light up at night,
  not only the catalog's five : lamp1, Driver Training's light pole and high mast, the showroom's
  light panel and neon tubes, East Coast's lamppost, Small Island's wind vane beacon, Utah's string
  lights and camp lamppost, Industrial's big light pole, and West Coast's tunnel ceiling light,
  airport mast, city light, marker lights (every colour), street, bridge and floodlight poles,
  hanging and roof strip lights, substation floodlights and warehouse lamp. Each light is where,
  how bright and what colour the maps put theirs on that mesh (the same on every map's copy of it),
  or where its bulb glows for the few no map lights ; their bulbs glow at night and go dark by
  day, as the maps' do. The 40 lights allowed at once now go to the lamps nearest the camera
  instead of the first placed, so a long row of masts stays lit around you. They never cast
  shadows (the shadow maps are left to the map's own lamps) and stay apart from the map's lamps :
  the game's night lights manager neither sees nor switches them, and nothing of the map's is
  changed. *(client)*
- **Fix : props from other maps with no material** (direct report : a race saved on Italy, the
  game's cache cleared, its props came back with "no material"). Only the prop's own folder's
  materials were loaded, but many are defined elsewhere : Hirochi's objects take a material from its
  buildings folder, Industrial's buildings ask for a concrete only Utah, Derby and Small Island
  define, Jungle Rock Island's for one of East Coast's. They'd shown fine before only because the
  drawer had loaded the right folders by chance. What a mesh asks for is now looked up wherever
  it's defined : its own map first, then the others, each map's material files read once a session
  and only when needed. A texture named by its file alone keeps working from the copy. *(client)*
- **Fix : deleted props' collision stayed in the editor** (direct report : the mouse's placing went
  "funky" and the car hit props already removed, until the race was saved and started). Opening the
  editor right after a race rebuilt the game's collision with the editor's own props in it, so
  props deleted afterwards stayed solid, invisible. The editor's props are now never solid ; they
  are in the race. *(client)*
- **Fix : a line edited with snapping off still followed the ground** (direct report). A line
  edited by its handles now follows the ground as the editor's snapping says. *(client)*
- **Multiple selection and groups** (direct request). Ctrl+click (in the list or the world) adds a
  prop to the selection or takes it out ; the gizmo moves and turns the selection as one, round its
  middle, and snapping keeps it standing together (lifted with the ground under its middle). Group
  makes the selection a group : clicking one selects them all ; Shift+click picks one alone ;
  Ungroup undoes it. The Delete key deletes the whole selection. *(client + server)*
- **Copy and paste props between races** (direct request). Copy takes the selection, or every prop
  of the race ; Paste adds them to the race being edited where they were copied (same map only),
  selected, their groups kept apart. Kept in a file, so it outlives the session. *(client)*
- **Prefabs in a line, and lines with a fixed gap** (direct request). A prefab dragged lays a line
  of them, one every its own length (a guardrail section : 2 m), so a longer line takes more instead
  of stretching them apart. Any line can switch between Count (spread from end to end) and Fixed
  gap (one every so many metres from its first end). Split prefab turns a prefab into its meshes, as
  a group ; splitting a line of prefabs keeps them whole. *(client + server)*
- **Fixed rotation, eyedropper, collision switch** (direct request). The drawer's compass button
  keeps a placed prop's turn whichever way the camera looks (trusses line up). Each prop's
  eyedropper (in place of Duplicate) arms that prop again with its scale, collision and line
  settings, and its heading while Fixed rotation is on. A switch beside Teleport makes a prop solid
  or drive-through. *(client)*

- **Fix : video memory only ever went up while browsing props** (direct report : the game's
  tools:Texture at 1.7 GB). Each prop preview was rendered by a renderer of its own, whose render
  targets were only freed whenever Lua's garbage collector got round to it, so they piled up. One
  renderer now makes every preview, and lets go of each prop's mesh once its preview is made.
  *(client)*

- **Fix : props placed alone came a quarter turn off** (direct report : right in a line, sideways
  alone). A prop's turn lays its long side along a direction : a line's own, but for one placed alone
  the way you look, so a long prop stood end on. One placed alone (or moved to your car) now stands
  as one of a line drawn left to right across your view. Duplicating a prop puts the copy on along
  its long side, and teleporting to one faces it as it was placed. Props already placed don't
  move. *(client)*

- **Fix : some prop previews empty, the same ones every session** (direct report). The first prop
  shown with a material new to the session came out blank (the jersey barrier, the 6 m tape but not
  the 8 m, the Hirochi tire stack but not its green and white ones) : the game compiles a shader it
  hasn't got yet in the background and draws nothing with it meanwhile. Previews now load and render
  their meshes with shaders compiled on the spot, as the game's own captures do. A preview that
  still shows nothing is probed and logged. The invisible wall is no longer reported. *(client)*
- **Fix : dark props' previews missing, seemingly at random** (direct report : tire stacks, tarp,
  city bin). A preview was judged "made at night" by how dark the prop looked, so a black or dark
  prop failed whenever the map's sun was low, waiting for a daylight it already had ; and one saved
  earlier was measured again, thrown away and made again each time the drawer looked at it. Night is
  now the game's own light state, when the preview starts and when it's captured ; a saved preview
  is kept. *(client)*
- **Props list cleanup** (direct request). New prefabs : West Coast's three-bay scaffolding, a
  guardrail section with a post at each end (as West Coast lays them), and a wood fence section
  (two poles, three boards) ; the single scaffold side, guardrail rail and fence board left the
  curated list, as did both chevrons. The arrow boards face the right way (their square box hid
  their face from the size-based guess), the giant tire is Scenery, and "Ramps and obstacles" is
  "Ramps". The road barriers look right on East Coast : its own material of that name, made for
  its older copy of the mesh, no longer takes over theirs. *(client)*
- **"Other maps" in the props drawer's All game meshes** (direct request), off by default : a switch
  at the foot of the list that also lists the meshes of the game's other maps (Hirochi's and
  Automation Test Track's tire stacks were only found on their own map), in a group of their own.
  Stock maps only, since a modded map's meshes are missing for players without that mod. The
  mesh lists are walked a few milliseconds a frame instead of one folder a frame. *(client)*
- **Fix : "no material" on the tree, bush and brick wall props** (direct report). The game's shared
  meshes take their materials from the map : the beech leaves are only defined by East Coast,
  Derby, Hirochi and Driver Training, the wall's bricks by West Coast. What such a mesh needs and
  the current map hasn't got is now borrowed from a map that has it, those materials only, so
  nothing of the map itself changes. The shared beech meshes ask for names no map maps (their own
  trees are renamed copies) : those get a copy of the beech material of their own. Previews made
  before are made again. Previews are rendered at the mesh's largest drawn detail level ; one that
  still shows nothing keeps its renders and what the renderer said of it, to find out why. *(client)*
- **East Coast's rally gates in the props list** (direct request) : "Rally gate" and "Rally gate,
  finish", under Start and finish. They stand on their origin, their concrete feet sunk into the
  ground as on East Coast (lifted by their measured size, they floated over 3 m up). Gates placed
  before keep the height they were placed at. *(client)*
- **Fix : prop previews shown end-on, off to one side, or empty** (direct report). Every preview
  was taken with the same camera, so a barricade long one way showed as a thin post, a curved one
  was cut off by the tile's edge, and a guardrail or safety cushion didn't show at all. Each
  preview is now framed for its prop : turned to its long side, at its full detail, and taken from
  both sides, the one showing more kept ; then the square around what was drawn is cut out and
  scaled to the tile, so every prop is centred and fills it. A prop that still shows nothing keeps
  the placeholder tile. Previews made before are made again. *(client)*
- **Fix : prop previews black at night** (direct report). The previews are lit by the map's own sun,
  and the game's preview renderer has no light of its own to set. At night a missing preview now
  waits (its tile says why) and is made once it's day ; a render that still comes out black isn't
  kept, and black previews already saved from before are thrown away and made again. *(client)*
- **Fix : the editor's prop counter counted a prefab as one prop** (direct report). The "used / 1000"
  counter and the drawer's budget bar count every mesh of a prefab now, as the limit itself does ;
  a line's length is capped the same way. *(client)*

- **Fix : a fresh install's first boot coming up without its bundled races** (direct report, also
  shipped as the 1.10.7 hotfix). The server starts its modules in an order that changes every boot ;
  a service seeding before the bundled files were copied into BeamJoyData found nothing, and saves
  into a data folder not created yet failed silently while the seed ledger recorded them as done.
  The copy is now made by whichever comes first, and a missing data folder is created on save.
  *(server)*

- **17 more prefabs** (direct request), in three new Prefabs categories. Fences and walls : the
  rally fence with a Blastr, NGRC or Rotopad banner, Industrial's concrete wall topped with mesh
  fence (2 m and 4 m). Pits and paddock : fuel pumps (Nodeoline, Tyranos, Apex, Trilobite), a
  trailer with its tent, barrels under a tarp, cafe tables with stools. Scenery : bricks on a
  pallet, three container stacks. Laid out as the game's own prefab files have them (the
  containers with its own spacing). *(client)*

- **Fix : branching lap races counting a lap from anywhere** (direct report, Italy's Heads-Up
  Quarry Slam : through the first two checkpoints, back over the start/finish line, and a new lap
  began). The line closed a lap from any point of it ; it only does from the end of a branch now
  (the last checkpoint before the line, on whichever branch, short or long), or from one its author
  linked to it. The gates shown ahead follow the same rule.
  *(client + server ; the server's check is the one that counts)*

- **A race holds up to 1000 props** (was 500, direct request). The biggest stock races ship more
  than 500 (driver_training's ArdenteExperience 712, industrial's Track rally 531) and now import
  whole ; a race imported cut down gets the rest with Import map races, "Props only". *(client +
  server, deploy together : an older server still refuses a race over 500)*

- **Bundled races : renames and new props reach servers that already have them** (direct request).
  A bundled race can list the names it shipped under before (`formerNames`) : a server with the
  old name gets it renamed in place, times and settings kept, instead of a duplicate ; one that
  deleted it keeps it deleted. And whenever a bundled race's props change, each server adds the
  ones its copy is missing, once, on the same track only. See bundledContent/activities/README.md.
  *(server)*

- **The race editor's list shows each race's prop count** (direct request), next to its gates and
  length, counted as the prop limit counts them (every prop of a line, every mesh of a prefab).
  Races with no props leave it out. *(client)*

- **Fix : the map race importer's tabs squeezed to a sliver on a long list** (direct report). Only
  the list shrinks and scrolls now ; the tabs, their hint, the count bar and the buttons keep
  their height. *(client)*

- **Fix : the BeamMP launcher closing on a race save** (direct report). The launcher aborts on any
  packet over 500 bytes that holds the letters "Zp" (BeamMP-Launcher ServerSend), and the packed
  text of big messages (build 2650) held them nearly every time. Packed text now never has a
  capital Z, and any message holding "Zp" (a race named "Zpeed ...") goes packed whatever its size.
  *(client + server, deploy together)*

- **Props drawer : a Prefabs tab** (direct request). Props made of several meshes, placed, moved,
  turned, scaled, duplicated and deleted as one : the game's rally gazebos (3 x 3 and 3 x 6, in
  dark blue, NGRC, Rotopad and Blastr) and its 18 billboards on stands (metal and wood), laid out
  as the game's own prefab files have them. Each mesh counts toward the race's prop limit.
  Multi-select and saving your own prefabs are planned (TODO.md). *(client + server)*

- **Light pole (bridge) and Light pole (double) props, lit** (direct request) : added to the props
  drawer's scenery, and cast light at night like the other lamps (the double from both its heads).
  *(client)*

- **Fixed: "zlib uncompress() failed, trying with a larger buffer size" flooding the server log**
  (direct report, on map race imports). BeamMP's server unpacks a packet into a buffer 5 times its
  compressed size and retries with 30 MB when that's short ; race data (the same mesh paths and
  fields hundreds of times) packs 6 to 8 times, so every piece of a big message tripped it. Messages
  over 4 KB are now packed by BeamJoy itself (LZW) before sending : about 4 times smaller (a Hirochi
  import : 598 KB in 30 packets down to 152 KB in 8), and what's left only packs about 1.5 times.
  *(client + server : deploy both together, an older server can't read the packed messages)*

- **Prop lines : alternate with another mesh** (direct request : red and white plastic barriers in
  turn). A line's "Alternate with" picks a second mesh in the props drawer ; every other prop of
  the line uses it, turned and lifted as that mesh is laid down. Kept when the line is split into
  props, and when the line's own mesh is swapped. *(client + server)*

- **Light props cast light** (direct request). The light pole, standing light and spotlight props
  shine from their lamp heads at night, switching on and off with the map's own street lights.
  No shadows, and at most 40 lit at once to keep the frame rate. A map's own props on those
  meshes (imported races) light up too. *(client)*

- **Big Map pins for drag strips and drift zones** (direct request). Each gets a pin in the Big Map's
  BeamJoy section, in its own "Drag strips" / "Drift zones" group, with the game's own drag and drift
  icons. Hovered, a strip shows its length and a zone its route ; quick travel puts you just short
  of lane 1 or the start gate, facing the right way. *(client)*

- **Drag strips : staged on the front tyres, as on the game's own strips** (direct report : the
  overlay vanished on the way to the line, so the car could never stage). The beams now read the
  middle of the front wheels, not an estimate of the front bumper : pre-stage lights 7 inches
  short of the line, stage with the tyres on it, and the clock starts as they leave the beam.
  Rolling a little too deep keeps you in the lane (back up to stage again). *(client)*

- **Drag strips : a big tree** (direct request), top middle of the screen like the game's own : the
  staging bulb, three ambers and the green, all red on a red light, with how far your front tyres
  are from the line while you stage. Replaces the small row of lights in the drag overlay. *(client)*

- **Drag strip editor : two handles, like a prop line** (direct request). A strip is now its start
  and its finish, each moved with the gizmo ; it runs straight between them with its lanes side by
  side and parallel (lane count, lane width and a new gap between lanes). Ctrl while dragging moves
  the whole strip, the rotate tool on the start swings it round. The finish handle settles back on
  the strip's distance, and both sit on the road, so a strip on a slope or a cambered road works.
  Existing strips open with their lanes as they were. *(client)*

- **Drag strips : lines on the road, no floating names** (direct request). The start, finish, mark
  and edge lines follow the road's slope and camber, and the strip's name and lane labels no longer
  hover over the lanes. *(client)*

- **Fixed: drift zone lines not following the road's camber** (direct report). The gates and the
  corridor edges are drawn on the road's surface, in the world and in the editor. *(client)*

- **Import map races : choose what to import** (direct request). Buttons over the list pick
  Everything (new races with their props), Gates and grid only (new races, no props) or Props only :
  the map's barriers and cones added to the races you already have with the same name (e.g. ones
  imported before props came along). Their gates, grid, options and times stay as they are, a prop
  the race already has isn't added twice, and the race's prop limit still applies ; the race
  authorship restriction applies as it does to saving. *(client + server)*

- **Fixed: some map races imported without their props** (direct report : Hirochi Raceway's
  Forgotten raceway). Their track prefab only points at other prefabs holding the barriers
  (`new Prefab() { FileName = ... }`, or a "Prefab" line in a .prefab.json) ; those are now read too,
  placed by the pointing prefab's position, turn and scale. Hirochi's Forgotten raceway now brings
  315 props, Fullcircuit1 265, Shortcircuit1 197. *(client only)*

- **While dragging a prop line, wheel up adds props** (direct request) and wheel down takes some
  away (it was the other way round). *(client only)*

- **Fixed: prop lines followed the ground with snap to ground off** (direct report). A line laid
  with the mouse always had "Follow the ground" on ; it now takes the editor's snap to ground
  setting, so with it off the line runs straight between the two points clicked (its own Follow
  the ground switch still turns that on or off afterwards). *(client only)*

- **The props drawer's controls card is shorter** (direct request) : the "click a prop" and "gizmo"
  rows are gone, and Delete is listed with placing. *(client only)*

- **Ctrl + drag moves a whole prop line** (direct request) : with Ctrl held, dragging either end
  or the middle handle with the gizmo moves the entire line, its bend kept, instead of just that
  handle. *(client only)*

- **A race can hold 500 props** (direct request), up from 200 (a line counting each of its props ;
  "Import map races" keeps up to 500 per race too). The collision rebuild props cost when a race
  starts is the map's own collision far more than theirs, so it barely changes. *(client + server :
  both need updating, an older client shows only a race's first 200)*

- **A controls card in the props drawer** (direct request) : its "?" button (in the header, and on
  the strip while placing) lists every key and click for placing props, editing placed ones, and
  the drawer itself. *(client only)*
- **Shift + wheel turns the props while dragging a line** (direct request), the wheel alone still
  setting its spacing. *(client only)*
- **Ctrl, not Shift, keeps a prop armed** for the next one when held on release (direct request :
  Shift now turns the props). *(client only)*

- **"Import map races" brings the map's props along** (direct request) : the barriers, tire walls,
  signs and cones each race places (its prefabs : the shared ones plus the forward ones, or the
  reverse ones for a reversed race), where the map puts them, turned and stretched the same,
  drive-through where the map has it so. Cones the map places as vehicles become race cones.
  Within a race's 200 props, the ones nearest the route are kept ; the list says how many come
  along. *(client + server)*
- **Props can be stretched unevenly and set drive-through** per prop (what the import needs) ; the
  editor's Size still scales them as a whole. *(client + server)*

- **Fixed: importing a map's races failed every race** with "failed sanitation: Invalid race data"
  (direct report, on a modded map). A logic slip in the server's import turned a race that passed
  its checks into that error, so nothing could ever be imported. *(server only)*

- **Prop lines can curve** (direct request) : a line's new "Middle (bend)" handle (beside First end
  and Last end, or clicked in the world) bends it, the line running as a smooth curve through it
  from end to end, its props spread evenly along the curve and each facing along it. "Straighten"
  takes the bend out. Duplicating and splitting a bent line keep its curve. *(client + server : the
  server keeps the bend)*

- **Fixed: the invisible wall was invisible while placing it** (direct report). Its ghost now shows
  the same blue panel a placed one does. *(client only)*
- **Clock sync no longer fills the log** (direct request) : its pings (8 every 5 minutes, 3 lines
  each) are left out of the per-event debug lines, and each sync logs its result once instead.
  *(client only)*

- **Fixed: some props showed the game's "no material" texture** (direct report : Automation Test
  Track's tire wall and tire stacks). A map's own meshes take their materials from that map's
  material files, loaded with the map only, and those props were offered on every map. Their
  materials are now brought along before such a prop is shown, the way the game loads a car's own
  materials (only the ones the current map doesn't have, so the map itself is left as it is). Every
  player does the same, so a race's props look right on any map. *(client only)*
- **The props drawer's counts follow the search** (direct request) : its categories, Favourites,
  Recent, and the Curated / All game meshes tabs count what matches. A category the search empties
  leaves the list unless it's the one open. *(client only)*

- **"Keep placing"** (direct request) : a button in the props drawer's header (and its strip while
  placing) keeps the picked prop armed after each one placed, as Shift does, so several go down
  without picking it again. It stays on (on this PC) until turned off. *(client only)*
- **The Delete key deletes the selected prop** in the race editor (direct request). It's a game key
  binding ("Editor : delete selected", in the controls' BeamJoy section, so it can be rebound),
  which like every other binding doesn't fire while a text box has the keyboard. *(client only)*

- **The props drawer can be moved** (direct request) : drag it by its header anywhere on screen. It
  stays where it's left (on this PC), kept whole on the screen ; its header's dock button, or a
  double-click on the header, puts it back beside the config window. Its lists also scroll at the
  same speed as BeamJoy's windows now. *(client only)*

- **A prop budget bar in the props drawer** (direct request) : the race's props out of the 200 it
  can hold, as a slim bar in the drawer's header (and its strip while placing). What's under the
  mouse shows as a striped part of it ; the bar turns amber from 90 % and red once full, and a line
  cut short because the race is nearly full says so while it's being dragged. *(client only)*

- **The race editor's props drawer** (direct request) replaces the props dropdown. "Add props" opens
  it beside the config window, over the game view, or over the window itself when there's no room
  beside it. It has a search (synonyms too : tyre, pylon, arch...), categories, Favourites and
  Recent, a thumbnail on every prop rendered on demand by the game (the World Editor's own ones
  reused), and a preview with the prop's real size and whether cars hit it or drive through it.
  The arrow keys, Enter, Esc and "/" work in it.
- **Props are placed with the mouse** (direct request) : pick one and a ghost of it follows the
  mouse over the world. A click places one there, a click-and-drag lays a line. The wheel turns it
  (or spaces the line while dragging), Shift keeps it armed for the next one, and a right-click or
  Esc stops. The drawer folds to a strip while placing.
- **About 100 curated props** (direct request), up from 22, in eight categories : race barricades,
  safety cushions, guardrails, tapes, spectator fences, sponsor fences, rally signboards and
  pacenote boards, truss pieces, timing boards, ramps, scenery and trees. Tire stacks and flip ramps
  that ship with one map are offered on that map only.
- **"All game meshes"** (direct request) : a second tab lists every mesh the game has. BeamJoy
  measures each one and stands it up from its size (which way it faces, its spacing on a line,
  how far it's lifted off the ground). The race keeps that lift, so every player sees it the same.
  *(client + server : the server keeps the lift)*
- **"Swap mesh"** (direct request) gives a placed prop or line another mesh from the drawer,
  keeping it where it is.

- **"Run from freeroam" is now "Passive"** (direct request), in the race editor, the Freeroam
  config ("Passive races"), the race leaderboard's switch and the run's messages.
- **Passive runs are quieter** (direct request) : no gates drawn while running one (the waypoint
  beam and the minimap lead the way), the world's activity markers (race starts, derby, bus lines,
  deliveries, drag strips, drift zones) hidden until it ends, the race HUD in its compact layout
  (unless it's off), and no name over a passive race's start gate. *(client only)*
- **Fixed: ghosted at the start of a race with "Ghost on countdown" off** (direct report). The grid
  teleport counts as a reset, and freeroam's respawn protection ghosted the car through the
  countdown. It stands down for the whole race now ; only the race's own ghost options decide.
  *(client only)*
- **Fixed: a click on a menu or a gizmo also clicked the world** (direct report : the config menu
  selected the prop behind it, and a gizmo over a prop couldn't be grabbed). A click on BeamJoy's
  UI, an ImGui window or the gizmo's handles is theirs only now. *(client only)*
- **Fixed: the drag leaderboard's headers out of line with their columns** (direct report). The
  header's smaller text made every column narrower than the ones under it, and a scrollbar
  narrowed the rows alone. All the leaderboards had it. *(client only)*
- **The waypoint beam disappears 100 m from the gate** (direct request), not 50. *(client only)*

- **The electrics resync for late joiners only reaches the player who asked** (direct request). It
  used to have BeamMP send the car's whole set again, and BeamMP sends to everyone : a player joining
  a busy server made every car resend to every player, restarting blinkers along the way. The
  owner's game now reads what BeamMP last sent for that car (never changing it) and BeamJoy hands it
  to that one player, whose game applies it with BeamMP's own functions. Nothing else changes for
  anyone, and the owner's own sync is left alone. *(client + server)*

- **Lights and other electrics show right for players who join later** (direct request). BeamMP
  only sends a car's electrics (headlights, signals, hazards, a police lightbar, a mod's own
  features) and its drivetrain modes (diff locks, 4WD) when they change, so a player who joined
  afterwards saw them at their defaults : a police car dark mid-chase, a derby wreck without its
  hazards, every car's headlights off at night. When another player's car appears on your screen,
  your game now asks its owner for them (through the server), and the owner's game has BeamMP send
  that car's whole set again, once ; requests from several players for one car make one send.
  Engine and ignition were already fine (BeamMP resends those every 10 s). *(client + server)*

- **Fixed: sliders showing the wrong position** (direct report, many menus : a prop's Size of 1
  sat well past its orange fill). The slider's range and value were applied in no set order when
  it appeared, so the browser placed the handle against its own 0-100 range or a missing minimum.
  The range is set first, then the value, every time either changes. The orange fill now also ends
  at the handle's middle instead of drifting off it towards either end. *(client only)*
- **Smaller hitches from race props** (direct report, measured in the log with the spike profiler) :
  a race's props were all created in one frame (110 ms on West Coast) ; they now come in a few per
  frame, then the game's collision catches up once. That collision rebuild is the game's own and
  covers the whole map (about 135 ms on West Coast), once when a race's props appear and once when
  they go. *(client only)*
- **Fewer hitches from map markers.** Every cache update or race state change made the game rebuild
  every marker on the map (13-16 ms each, 65 times in a 40 minute session) even when none of
  BeamJoy's markers had changed. It now only rebuilds when they have. *(client only)*

- **Per-race option to hide the gates** (direct request). Races have a "Gate markers" option next
  to "Waypoint beams" (the race editor's Display options, and the start options) : off, the gates
  themselves (frame, arrow, label) aren't drawn once the countdown starts, so the race is driven
  from the waypoint beams and the minimap. The lobby still shows every gate so everyone can see the
  layout, and the editor always does. A freeroam run of that race hides them too (the start gates
  you drive through to begin one still show). *(client + server)*

- **Import the races a map comes with** (direct request). Config > Races has an "Import map races"
  button : it finds the current map's time trials and quick races (the game's own files, so a
  modded map's races too) and lists them to pick from, each with its gates, grid slots, circuit or
  point to point, and length. The ticked ones are added as new races, ready to adjust in the editor :
  each checkpoint becomes a gate (sized from the checkpoint, facing along the route), a circuit
  keeps the map's lap count, a branching route keeps its branches, and the map's start becomes grid
  slot 1 with up to seven more behind it, two by two (left out where the ground isn't level with
  the start). A track the map lets you drive backwards is listed reversed too, not ticked. Nothing
  is overwritten : a race whose name is already used is skipped. The map's barriers and cones aren't
  imported. *(client + server)*

- **The server's own drift zones** (passive zones, step 3, direct request). Config > Freeroam has a
  Drift zones section : a zone is a start gate, a route of points and a finish gate, with a
  corridor of a set width along it (a new zone starts at your car with its finish 60 m ahead ;
  points go in at your car and move with the gizmo). In freeroam, driving through a zone's start
  gate the way the route goes starts it : your drifting is scored by the game's own drift scorer
  (its points, combos and tiers) until the finish gate, shown in a small panel top right, and the
  score goes on the zone's Drift board beside the game's drift spots. Out of the corridor for two
  seconds, a reset, a change of car, slowing time, changing gravity or ten minutes without
  finishing ends a run with no score. The gates and corridor are painted in the world near you.
  *(client + server)*

- **The server's own drag strips** (passive zones, step 2, direct request). Config > Freeroam has a
  Drag strips section : a strip's name, its distance (1/4 mile, 1/8 mile or 1000 ft), its tree
  (sportsman or pro), its lane width and up to four lanes, each placed on its start line at your
  car (a new one beside the last) and moved with the gizmo. In freeroam each lane runs like the
  game's own : roll up to the line for the pre-stage and stage lights, hold still a second and the
  tree comes down, on screen in the drag overlay (there's no tree in the world). Going before the
  green is a red light ; after it, your reaction time, then every mark (60 ft, 330 ft, 1/8 mile,
  1000 ft, 1/4 mile) and the speed traps timed from the line. Leaving the lane, stopping, a reset,
  slowing time or changing gravity is out. The overlay, the pairing with whoever is in the other
  lane, the timeslip and the Drag leaderboards are the same as on the game's strips ; the server's
  strips are listed with them. Their lines (start, marks, finish, lane edges) are painted in the
  world near you. They don't need the game's "Drag racing in freeroam" setting. *(client + server)*

- **Props for races** (direct request : "a framework for placing props and saving them with
  races"). The race editor has a Props tab : pick one of the game's own barriers, cones, signs,
  flags, start lights or an invisible wall, then add it a few metres ahead of you, or add a line
  of them. A single prop moves and turns with the gizmo, a line by either of its two ends, with
  how many props it holds, one turn for all of them (for a model that doesn't sit along the line)
  and whether they follow the ground. Duplicate, delete, "Split into props" for a line, click a
  prop in the world to pick it. They're saved with the race (up to 200, a line counting each of
  its props) and each player's game spawns them for the race's racers and spectators from the grid
  until it ends, solid to cars ; nothing goes through BeamMP. The editor's preview isn't solid, so
  ground snapping never lands on a prop. *(client + server)*
- **Races can run from freeroam** (the first of the passive zones, direct request). A race set to
  "Run from freeroam" (the editor's Info tab) starts when you drive through its start gate the way
  it faces : no lobby, one lap against the clock, the race HUD showing your gate, time and the gap
  to your best this session, the next gate with its beam and on the minimap. A lap race starts your
  next run as you cross the line. A reset, a change of car, being moved, joining an activity, two
  minutes without a gate, slowing time or pausing, changing gravity, the node grabber or the HUD's
  Retire end a run without a time. Nearby start gates show in the world with the race's name.
  Times go on the race's own Freeroam board (a rolling start, so not with its race times) : the
  leaderboards have a Races / Freeroam runs switch for those races. The server follows each run
  (start gate, every gate in order, the car near each one, the time against its own clock and the
  race's length) before a time counts. Config > General > Freeroam > "Freeroam race runs" turns
  them off. *(client + server)*

- **Waypoint circles look like the derby sumo zone** (direct request) : bus stops, delivery
  drop-offs and the fugitive's Hunter waypoint now get a see-through wall round the circle with two
  solid rails along its edge, instead of a flat disc on the ground. *(client only)*
- **Race gates and the fugitive's waypoints show on the minimap** (direct request). The gates you
  can see in the world are drawn as short lines across the road (green for the next one, blue for
  the start / finish, yellow for the rest), and the next gate or waypoint gets a pointer on the
  map's edge while it's off the map. *(client only)*
- **A GPS-style beam over the next race gate and the fugitive's next waypoint** (direct request) :
  the same tall white column the game puts on a GPS destination, gone once you're within 50 m,
  where the gate or the waypoint's ring is in plain view. The Hunter waypoint lost its
  "Waypoint N/M" label and yellow column for it. *(client only)*
- **New per-race option : Waypoint beams** (direct request), in the race editor's Display section
  and the race's start options ; on by default. *(client + server)*

- **The Drag board's car column sits right after the driver** (direct report : the columns still
  looked odd). The driver and car shared the spare width, so on a wide window the car floated in
  the middle ; the driver column is now capped and the car takes the rest. *(client only)*

- **Fixed : the whole UI stopped updating highlights while the drag overlay was on screen**
  (direct report : the Leaderboards' Drag tab didn't highlight when pressed). The game's log had
  the UI's "10 $digest() iterations reached" error over 40,000 times : the drag overlay's
  side value, the leaderboards' leader / your-place cards and the timeslip's cards were shown or
  hidden by a check that hands back a new object every time, which the UI reads as a change every
  time, so it never finished an update, and every highlight (tabs, colours) depends on finishing.
  Every show / hide check in the drag overlay, the timeslip and the Leaderboards now comes out as
  plain true / false.
- **Fixed : the Leaderboards tab didn't fit in the full window and had a scrollbar** (direct
  report). It guessed its height from the screen's ; it now fills exactly the window's body, its
  lists scrolling inside. *(client only)*

- **The leaderboards' Top / Around you switch only shows when the two differ** (direct report :
  with one entry, clicking them did nothing). While a board holds no more drivers than the few
  shown around you, both views are the same rows ; the switch appears once there are more. Drift
  and drag boards, the derby board and the delivery boards. *(client only)*

- **The Leaderboards' Drag board is laid out properly** (direct report : its columns were spaced
  oddly). The driver and car took all the room, squeezing the times between them with the car
  right against the trap speed and the run count far off at the edge. Now : position, driver and
  car on the left, the four times together on the right in even columns, runs last.
  *(client only)*

- **Fixed : the timeslip's "Against your old best" bars never drew** (direct report), and its
  gained / lost times and best card stayed uncoloured. The lists it shows were built anew every
  time the window looked at them, which the UI reads as a change every time : it gave up updating
  after 10 rounds, before applying any of the colours. They're now built once per timeslip. The
  Leaderboards' Drift medal ticks had the same problem and get the same fix.
- The timeslip's best card shows its whole line ("This run was 0.135 slower") instead of cutting
  it short. *(client only)*

- **Fixed : the updater said "installed, restart the server" before the install was done.** It
  waited a fixed 8 seconds for BeamMP's plugin hot reload to work through the changed files,
  which takes longer. It now watches the server log and says it once the hot reload's lines have
  stopped for 6 seconds (3 minutes at most ; 45 seconds when the log can't be read).
- The "installed" message now says players should clear their cache before rejoining, instead of
  that they get the new version when they join. *(server only)*

- **Readying up with a controller is two presses** (direct request : it took scrolling down to the
  button). While you're waiting in a race, hunter, infected or derby lobby, the Focus control
  (RB + X by default) opens that lobby with the cursor on "I'm ready" : press A. It goes to the
  lobby before any notification ; pressing it again moves on to the notification.
- **The cursor goes to "I'm ready" whenever a lobby opens under the pad** : joining one, its
  details arriving after the panel opened, coming back from the invite list. *(client only)*

- **Fixed : the fugitive's nametag and minimap icon showed during Hunter's countdown**, giving
  away where they start. They're now hidden from the countdown on, until a reveal.
- **Fixed : holding Alt over a car showed its nametag even when a mode hides it** : the hidden
  fugitive in Hunter, and infected players from survivors in Infected (when the host hides them).
- **Fixed : a fugitive who was never revealed stayed off everyone's minimap after the hunt.**
  *(client only)*

- **The spawn queue is only forced during the countdown** (direct request) of a race, hunt,
  infected or derby round, when every grid car is (re)spawned at once. It used to stay forced for
  the whole round. Once the countdown is over, anything still queued is applied and the player's
  own spawn-queue setting is put back.
- **Fixed : leaving the server or quitting the game during a round left the spawn queue turned on**
  in the player's game settings. It's now put back then too. *(client only)*

- **BeamJoy's own drag strip display** (direct request). The game's drag apps (tree, live times,
  timeslip) live in screen-layout slots BeamMP's layout doesn't have, so none of them ever showed
  on a server. Two new panels instead :
  - **Drag overlay**, top right, while you're in a lane : the strip, your lane and tree, your best
    (or the clock and your speed once you launch), every mark of the strip filling in as you pass
    it with your gap to your own best there, the next mark lit, and the strip's record and your
    place. At the end : who won, your new best or place, and "Open timeslip".
  - **Timeslip**, printed like the tower's : both lanes, every mark, dial-in and its difference,
    who won and by how much, the tree, temperature and gravity. Beside it : your best before and
    after, the strip's record, where you gained or lost against your old best at each mark, and
    the top of the strip's leaderboard. "Open leaderboard" goes to that strip's board.
  - **Racing someone** : the game runs each car's drag on its own, with its own tree. Two players
    lined up in opposite lanes of the same strip are now paired by the server, which passes each
    the other's run as it happens : the overlay shows who's ahead, the timeslip both lanes. The
    winner is the lower reaction + time (who would have crossed first had both trees dropped
    together).
  - A strip's best run now keeps every mark (for the mark-by-mark gaps) ; strips are read with
    whatever marks they time, not only the 1/4 mile set. *(server and client)*
- **Fixed : a drag strip's name showed as its file id** in the Leaderboards' Drag section (e.g.
  "alderStrip" for "Alder Main Strip") : plain names went through the game's translations and fell
  back to the id. *(client only)*

- **Drift and drag leaderboards** (direct request). The game's own drift spots and drag strips now
  count on the server : every finished drift spot (its score) and drag run (its time) is sent to
  the server, which keeps each player's best per spot / strip, per map. The Leaderboards window
  has two new sections. Drift lists the map's drift spots with their record and your place, and
  a spot's board opens on the spot's own photo, with each score's bar marked at the spot's
  bronze, silver and gold targets. Drag lists the map's strips, ranked by the strip's own timer
  (the 1/4 mile unless it times something else), with reaction time (red for a red-light start),
  60 ft and trap speed (in the game's units). A new best or a server record gets a toast. Both
  only run in the game while its "drift in freeroam" / "drag racing in freeroam" settings are on :
  each section says so and turns it on in one click. Guests need a nickname to be on the boards,
  like the derby board. Scores come from each player's own game ; the server only checks they're
  possible numbers. *(server and client)*

- **Fixed: quick travel to a garage, bus line, gas station or delivery depot crashed the game's
  Lua** (direct report : FATAL "attempt to index field 'bigmapMarker'"). Those activities' in-world
  markers sit in the game's POI list under the same ids as their Big Map pins, but with no map
  part ; the game's quick travel goes through every entry with the pin's id and read the marker's
  missing map part. The pins now have ids of their own. Races and derby arenas never shared theirs.
  *(client only)*

- **/nickname (or /nick) changes your nickname from chat** (direct request). Same change as the
  window's "Change nickname" : nametag, player list and race leaderboards, the same 2 to 24
  characters, and not one someone on the server already uses. The login prompt remembers the new
  one for next time. /nick works but isn't listed twice in /help (chat commands can now be
  hidden aliases). *(server and client)*
- **Fixed: some text sent to the server could freeze it or be cut short.** The server's
  trimming of player text (nicknames among others) looked each character up as a search pattern :
  text made only of spaces looped forever and hung the whole server, text ending in "%" or
  holding "(" or "[" threw an error (the login prompt then never answered), and dots at either end
  were cut off as if they were spaces. Found while testing /nickname. *(server, and the same
  pattern fixed in the client's copy)*

- **Race and bus line routes on the map** (direct request, as BeamJoy 2.0.9 had). Hovering or
  selecting a race's pin on the Big Map draws its route : from the start through every checkpoint
  in order (a branching race's main line), back to the first one for a lap race. A bus line's
  goes through its stops, back to the first for a loop. The line follows the roads like the
  game's own mission previews, and goes straight wherever the road would be a big detour
  (off-road checkpoints, rally stages, tracks off the road network) or the points are under 50 m
  apart. Worked out the first time a pin is looked at. *(client only)*
- **Quick travel to garages and gas stations** (direct request) : every BeamJoy garage and gas
  station, and the map's own gas stations (the game only gives its garages one). It lands on the
  station's middle ; the game moves the car off anything in the way. *(client only)*

- **Fixed: rejoining a race often did nothing** (direct report : no message, nothing happened,
  same guest name). BeamMP reuses a freed player ID, so a racer coming back usually gets the one
  they left with, and the server took their own waiting race entry, still filed under that ID, for
  "already in this race". A racer who disconnects now waits under a placeholder no player can
  have, which also stops anyone else who joins meanwhile with that ID from being taken for them.
  *(server only)*
- **Guests can rejoin a race after restarting the launcher** (direct request). BeamMP hands a
  guest a new random name whenever the launcher starts, so they weren't recognised. A returning
  guest now also matches a waiting guest racer with the same BeamJoy nickname, as soon as they
  enter it. Nicknames aren't password-protected : typing a waiting guest's nickname takes their
  place, the same trust the race leaderboard already gives nicknames. A waiting racer's row
  shows their nickname too. *(server only)*
- **Quick travel to every BeamJoy activity on the map** (direct request). Races and derby arenas
  had it already ; bus lines now have it too (to the line's first stop, facing the way it was
  placed), and so do delivery depots (into the depot's zone, where the job board opens). Same
  button as the game's own, in each pin's card. *(client only)*
- **Fixed: rejoining a race left you in your car but not at your checkpoint, with no checkpoints**
  (direct report). The server puts a returning racer back in as soon as BeamJoy loads, but the
  races themselves only arrive with the rest of the server's data, after the nickname prompt. The
  car was set up with no race to read : no checkpoint to put it at, no gates to draw, no vehicle
  restriction to check, and nothing tried again once the races came. Rejoining now waits for the
  race (however long the prompt stays up), then puts you at your last checkpoint. *(client only)*
- **Fixed: the last update of a race where someone didn't finish never reached anyone.** Building
  the Discord results wrote an "infinite" sort key into each non-finisher's own result, which went
  out with the race's final update as "inf" : not valid JSON, so no game could read that update
  ("unable to decode JSON" in the log). The results are now built on a copy, and the server's
  JSON writer turns any infinite or NaN number into null instead of breaking the message.
  *(server only)*
- **Fixed: open doors only reached late joiners now and then** (direct report: worked once, then
  never). An open car door is "unlatched" for a moment only : once it swings away from the frame
  the game arms its latch again, and it stays "latching" for as long as it's open. Each owner's
  game skipped its report while any door was in that state, so an open door was only reported
  when its 2 s check happened to land in that first moment. Anything not latched now counts as
  open, and a state is only reported once two checks in a row agree (a door swinging shut, or a
  car latching its doors as it spawns, is open for a moment in between). *(client only, every
  player)*
- **The updater stays in BeamJoyData/update after all** (direct request : some hosts may not
  allow files outside Resources ; build 2419 had moved it next to the server's executable). The
  log flood is handled instead : the "installed" message now waits until the download is cleared
  and BeamMP's hot reload (which looks every 3 s) has logged its warnings about it, so it comes
  last. A check no longer deletes its job.done file (one warning each time) but empties it.
  *(server only)*
- **Fixed: an update could start BeamJoy a second time inside the running server.** BeamMP's hot
  reload runs BeamJoyServer.lua again, then its onInit, when that file changes on disk, which an
  update does : every module's start-up ran again over the running ones. The running server now
  ignores it ("BeamJoyServer files changed on disk : restart the server to run them") ; the new
  version runs after the restart as before. Only protects from the next update on. *(server only)*
- **Fixed: the server log filled with hundreds of "removed from plugin hot reload monitor"
  warnings after an update** (direct request). BeamMP watches every file under Resources/Server
  and warns about each one deleted, and the updater downloaded and unpacked there (then cleared
  the previous download). Its downloads, unpacking and backups now live in a BeamJoyUpdate folder
  next to the server's executable instead ; only state.json stays in BeamJoyData/update. A
  leftover BeamJoyData/update/extract folder (and pkg.zip, BJ.zip, job.*) from older updates can
  be deleted by hand while the server is stopped. *(server only)*
- **Development builds are named by both build numbers** (direct request) : "BeamJoy 1.11.0 build
  2418/2597 (development)" (server/client), so a client-only change no longer looks like the same
  build. "This server runs" shows both too once the updater has installed a development build
  (just the server's after a deployment by hand, when BJ.zip may be another one). *(server only)*
- **Fixed: rejoining an open-choice race didn't give you your car back.** The car was re-spawned
  from the name the race keeps for its leaderboard ("Cherrier FCV (2020) - Ardente - ..."), which
  no installed model is called, so nothing came ; and a bare model would have had default parts.
  Your exact car (model, parts, tuning, paint) is now saved on your PC at the green light, and
  rejoining that race puts you back in it, in place of whatever car you're in. Restricted races
  are unchanged (their required car). *(client only)*
- **Fixed: installing a development build on Windows broke BeamJoy for every player** (no BeamJoy
  window, no chat). The updater builds BJ.zip from the branch's BeamJoyClient folder, and Windows
  PowerShell's zip call stored every file with "\" in its path, so the game found no mod script
  in it. Files are now added one by one with "/" paths. Releases weren't affected (their BJ.zip
  comes ready-made). *(server only)*
- **Updater messages name versions with their build number** (direct request) : a development
  build reads "BeamJoy 1.11.0 build 2416 (development)" instead of its commit (read from that
  commit's own version files ; the commit is still used if they can't be read), and "this server
  runs 1.11.0 build 2415". *(server only)*
- **Updater channel messages name the console command first** ("Type bj update check (/bjupdate
  check in chat) to look for one"). *(server only)*
- **Owners get an on-screen notification about BeamJoy updates each time they join** (direct
  request) : a notification and a chat line when a newer version is out, or when one was installed
  and the server still needs a restart. Also when a player becomes owner (/login). It used to be a
  chat line only, once per server start. *(server only)*
- **Fixed: "Tried to parse empty or not string value" in the server log a minute after start.** The
  updater's first automatic check read its saved settings (BeamJoyData/update/state.json) before
  that file existed. A missing file now just means the defaults. *(server only)*
- **Fixed: open doors (hood, trunk...) not showing for players who join later.** The stored state
  arrives once the joining player's BeamJoy is ready, but the cars already on the map appear well
  before that, and each one only waited 10 s for it, so on a normal join none got it. When the
  state arrives, every other player's car that hasn't had it yet gets it now. *(client only)*
- **Fixed: race gates never counting, and other checks that use car positions (since server build
  2404).** The server-side checks added then (the racer's car near the gate, the hunted car near the
  checkpoint, an infected player near who they tag, a vehicle interaction within range, a police
  car near the fugitive) read BeamMP's "no error" answer (an empty text) as an error, so the
  server never knew where any car was. Gates, hunter checkpoints and infected tags were all
  refused, vehicle interactions on other players' cars were blocked, and the chase and delivery
  distance checks never ran. Positions are read properly now, and a car whose position isn't known
  yet is let through rather than refused. Convoy cohesion (deliveries) is measured for the first
  time. *(server only)*
- **Vehicle interactions back to how they were before server build 2404** (direct request) : the
  added "must name your own car, within range" check is removed. *(server only)*
- **Fixed: a player whose name contains ".." (e.g. "John..Doe") never had their data saved** (since
  server build 2404). Only a name that is "." or ".." itself is refused now. *(server only)*
- **Updates can come from the development branch, for testing.** "/bjupdate channel development"
  (console : "bj update channel development") switches a server to it, "channel release" switches
  back, and "channel" alone shows which is in use (saved in BeamJoyData/update/state.json). On the
  development channel, a new commit on the branch is a new build : the server downloads that
  exact commit and builds BJ.zip from its BeamJoyClient folder (on Linux this also needs zip).
  *(server only)*
- **BeamJoy can update itself from GitHub.** The server looks for a new release a minute after it
  starts and every 6 hours ; when there is one, the console says so and each owner online (or
  joining) is told once. An owner types /bjupdate in chat, or anyone at the server console types
  "bj update", to install it ("check" after either only looks). The server downloads the
  release's BeamJoy-Revived-<version>.zip in the background, unpacks it the way the mod analyzer
  does (PowerShell on Windows, unzip on Linux), and replaces BeamJoyServer, BeamJoyServerHooks and
  Client/BJ.zip, keeping the previous ones in BeamJoyData/update/backup-<version>-<time> ; if any
  file can't be moved, everything goes back as it was. BeamJoyData is never touched. Restart the
  server afterwards ; players get the new version when they join. The chat command is for the
  owner group only, whatever the permission settings. If curl (or PowerShell / unzip) isn't
  found, whoever asked is told which, and how to get it. *(server only)*
- **Street Course 2 and Street Course 2 Reverse (West Coast USA) replaced on every server,
  once.** On its next start, each server replaces both races with the versions BeamJoy ships now
  (course, start positions, default settings, vehicle rule), even if they were edited there ;
  their leaderboards are cleared, since times set on the old course don't compare. A server that
  deleted either race doesn't get it back. *(server only)*
- **Player chases : a player speeding past the police is noticed, hiding close by is no escape,
  and both sides see the escape coming.** *(client + server)*
  - The game's police only noticed a car after it stayed close for a while (half a second at 15 m,
    10 seconds at 50 m), so a car flying past never started a chase. A player car in plain view of
    the police car (within about 100 m, nothing in between) is now noticed within a second.
  - The game counted a car it couldn't see as infinitely far, so a fugitive hiding behind a fence
    15 m from the police escaped after 45 s. The escape timer now starts over while the police car
    is within 40 m, and doesn't run within 80 m, seen or not.
  - While a fugitive is getting away, the police player sees "<player> gets away in N", and the
    fugitive sees "You get away from the police in N" (once every police car in the chase is losing
    them) and "The police spotted you again" when the countdown stops. Traffic chases show the
    police player "The suspect gets away in N" too.
- **Fixed: traffic piling up around players, and cars appearing on another player's screen,
  driving a few metres and vanishing, over and over.** Each player's game drives its own share of
  the traffic ("max per player"), but placed those cars around any player at random, while the
  game's own traffic system respawns them around its own camera only. A car placed near the other
  player was soon pulled back to its owner, and the cars piled up wherever both shares met. Each
  player's traffic now spawns and respawns around that player (the car they're in or watching,
  else the camera), still never within sight distance of any player, and BeamJoy no longer moves a
  car that's right in front of another player. Also fixed: with two or more players, most spawn
  points were wrongly refused (only one player's distances were known to the check). *(client only)*
- **Traffic chase arrests : a wrong speed reading can't block them, and the game logs what it
  measures.** The fugitive's speed is now the lower of the one its game reports and how far it
  actually moved in the last second (the 8 m distance limit still applies). Near a fugitive, the
  police player's game writes the measured gap and speed to its log every 2 s
  ("beamjoy_pursuit: arrest check"), and an error in the arrest check is logged instead of failing
  silently. *(client only)*
- **Removed "Show HUD at start" (Config > General).** It didn't open the window at start and is
  of no use now that "Force-enable BeamJoy HUD" is on by default. A server whose saved config had
  forcing off is switched to it once, on its first start with this version ; turning it off again
  afterwards sticks. *(client + server)*
- **Fixed: traffic fugitives escaping as soon as they were about 175 m away.** BeamJoy's traffic
  respawn moved a fugitive like any car out of every player's range (about 150 m from a police car
  that had slowed down), which ended the chase as an escape on the spot. Fugitives are left out of
  it ; they get away by the escape rule (250 m from the police for 20 s). *(client only)*
- **Fixed: the fugitive tag staying after an arrest.** An older fugitive list could reach the police
  player after the chase's end (the server queues messages to everyone and to one player
  separately) and tag the car again, and an arrest that didn't reach the server left the chase
  running until the police drove away. The tag now goes the moment the arrest is made, a chase that
  just ended isn't tagged again by a late list (a new chase on that car still is), and an arrest
  the server hasn't confirmed is sent again every 3 s. *(client + server)*
- **Fixed: traffic chases stopped starting.** A start the server refused got no answer, while the
  police player's game kept counting it as their running chase and so started no other ; the server
  now answers a refusal (and logs why), and a start it never listed is forgotten after 10 s. Turning
  off chases between players (Config > Freeroam) also made every player count as out of all chases,
  so their traffic chases were refused too ; only their own "Police chases" setting and being in an
  activity count now. A chase tick that finds no suspect writes why in the game's log (traffic cars
  in range, out of sight, too far by road). *(client + server)*
- **Fixed: a rammed traffic fugitive "exchanged insurance" instead of fleeing.** The car kept its
  normal traffic behaviour during a chase, so a collision made it pull over, follow you, or stop to
  exchange insurance information, each switching it off the flee. That behaviour is now held off
  while the car is a fugitive, and given back (with the crash forgotten) when the chase ends.
  *(client only)*
- **Fixed: arresting a traffic fugitive barely ever worked.** It needed the fugitive within 5 m,
  under 2 m/s, never more than 1 m from where the countdown began, for 5 seconds in a row, any miss
  starting it over ; another player's traffic car jitters on your screen with each network
  correction (most of all while the cars touch), so the countdown kept restarting. Now closer to
  the game's own police : the fugitive within 8 m and under 3 m/s builds the arrest up over 5
  seconds, a jolt only takes some time back, and the arrest is dropped once it's more than 15 m
  away. A fugitive whose speed isn't reported is measured from its moves. *(client only)*
- **Fixed: two traffic fugitives starting at once.** The server now allows one traffic chase per
  police player at a time, whatever their game sends, and the chase tick of a reloaded copy of the
  pursuit module no longer runs next to the live one. When a police player leaves, their chase ends
  as an escape, and a fugitive whose car is deleted (its owner left) leaves the list instead of
  staying tagged. *(client + server)*
- **Traffic chases : one at a time, and fugitives can now get away.** A police player starts a new
  traffic chase only once their previous one is over (the fugitive tag could end up on two cars : a
  new chase started whenever the previous fugitive was out of reach, while it stayed a fugitive). A
  fugitive more than 250 m from the police player who chased it, for 20 seconds, gets away. Before,
  a chase only ended when the fugitive's owner happened to respawn or remove the car. *(client only)*
- **Fixed: a fleeing traffic fugitive respawned elsewhere and kept its tag.** Besides BeamJoy's
  own respawn (which already ended the chase), the game's own traffic system moves cars that are
  out of sight, without telling anyone, and resets them to normal driving : the car kept its
  fugitive tag, stopped fleeing and couldn't be arrested. The owner's game now holds its fugitives
  out of the game's own respawn until the chase ends, and ends a chase as an escape if its car
  moves further than it could have driven. An escaped fugitive now drives on as normal traffic
  instead of stopping in the road. *(client only)*
- **Traffic chases pick a suspect you can actually catch.** The suspect used to be any traffic car
  within a straight-line distance, picked at random, so it could be on an overpass, a parallel road
  or behind buildings. It's now the nearest traffic car the police car can see that's also close
  by road (no route more than about 1.6 times the straight distance plus 60 m). When no car fits,
  no chase starts that time. *(client only)*
- **Fixed: traffic chases still picking parked cars.** The parked-car check only knew the police
  player's own parked traffic, so another player's parked cars could still become fugitives. A
  traffic chase now only starts on a car actually driving (over 3 m/s), the owner's game drops a
  chase on one of its parked cars straight away, and a fugitive dropped that way loses its minimap
  marker. *(client only)*
- **"Police can chase me" is now "Police chases", and covers every chase.** Turned off (Settings >
  Vehicle), a player stays out of police chases on both sides : police players can't chase them,
  and from their own police car they don't chase other players or traffic. Turning it off
  mid-chase calls off the chases they started or joined (the fugitives get away). The server
  refuses chases started by a player who has it off, traffic chases included. The setting keeps its
  saved value. *(client + server)*
- **Fixed: synced clouds and fog not reaching players who join later.** With weather sync on, a
  player joining after an admin changed the weather got the map's own cloud cover, fog density and
  fog height (the wind was right). The game fades those three in and drops the fade whenever the
  time of day is set, which the time sync does on a join, and the level's own start also re-applies
  the map's weather. Each game now checks a few times a second and sets any synced weather it
  isn't showing, once no fade is running (never while an admin is moving a weather slider). The
  same keeps an admin's change from stopping halfway on other players' screens at a day/night
  switch. *(client only)*
- **Security fixes from a review of what the server accepts from players.** *(client + server)*
  - **Players' IP addresses no longer go to everyone.** Several messages (on joining, spawning or
    switching car, a group change, every save) sent each player's full record to every player,
    IP address and BeamMP ID included. They now leave both out, and an offline player's saved
    record only goes to staff with the DatabasePlayers permission.
  - **No one can take over another player's car through traffic chases.** The server accepted a
    traffic chase on any car, and the owner's game then handed that car to the flee AI, a
    player's own car included. A chase now needs a traffic car and the sender's own police car,
    the owner's game only ever gives its own traffic to the AI, and at most 30 cars are chased
    at once.
  - **/login locks after 5 wrong passwords** for 5 minutes, counted per player name and per IP
    address. Wrong passwords are logged.
  - **Doors, horn and the other controls on another player's car only work from close by.** The
    distance check was skipped when the request didn't name the requester's own vehicle.
  - **Police chases between players are checked by the server.** A start or an arrest must come
    from the sender's own police car, the server checks the distance between the two cars, an
    arrest needs the fugitive nearly stopped and the police player in the chase for a few
    seconds. Before, anyone could start a chase on any player and arrest them at once.
- **Hardening.** *(client + server)*
  - The server drops messages from a player it doesn't know, and a message's parts must all come
    from the same player.
  - Changing a player's group or data is refused when the sender's own group can't be found
    (it used to skip the check).
  - Player names can't reach outside the players folder when used as file names.
  - The game's toasts and messages no longer read "{{" in a text as a template expression, and
    nicknames and crew names can't contain braces.
  - Activity results are checked against the server's own view : a race gate must be crossed
    near that gate, a reported race time can't be more than 5 s under the server's own clock, an
    infected tag needs the two cars close, and a hunter checkpoint needs the car at it. Where
    the server can't read positions, those checks are skipped.
- **Security fix: moderators received the Discord webhook URLs.** Whenever the whitelist was
  switched on or off, or a name was added to or removed from it, every player with the Whitelist
  permission (moderators by default) was sent the full server settings, including the Discord
  webhook URLs. Anyone holding a webhook URL can post to that Discord channel. Each of them now only
  gets the settings their own permissions allow, so the webhook URLs only go to players with
  SetConfig (admins by default). If moderators you don't fully trust were on the server while the
  whitelist changed, regenerate the webhooks in Discord and paste the new URLs into Config.
  *(server only)*
- **Arresting another player's traffic car now ends the chase.** Traffic chases named the fleeing
  car by its id in its owner's game, but every game loads the same map and hands out nearly the
  same ids, so another player's traffic car often shared its number with a different car. The
  arrest could reach the wrong car, and the real fugitive kept going instead of stopping and
  respawning. Chases now use BeamMP's full vehicle id (player + vehicle), the same on every
  game. *(client)*
- **Police chases between players.** A player driving their own police car in freeroam can now
  chase other players, using the game's own police rules : break the law near them (speeding,
  running a red light, reckless driving, wrong way, hitting the police car) and the chase starts.
  The police get "{name} is fleeing from you" and their lights come on (with automatic lights) ;
  the fugitive hears that police are after them, gets a red nametag for everyone, and can't reset
  or move their car while chased (flip upright only). Stopping close to the fugitive for 5 s is an
  arrest (the fugitive is frozen 5 s and shown the ticket or arrest with the offenses) ; losing
  sight of them long enough is an escape. Several police players can chase the same car, and it
  escapes once all of them lost it. Arrests made and police escapes are counted per player and
  shown under Home > You. It works with no traffic running. Not for ghosts, police cars, a car
  its owner isn't in, or anyone in an activity ; players can opt out with Settings > Vehicle >
  "Police can chase me", and the host can turn it off in Config > Freeroam. The existing traffic
  chases stay, but no new one starts while a police player is chasing a player. *(client + server)*
- **Races : rejoin after a disconnect.** A racer who drops out mid-race (a crash, a launcher hiccup,
  a short internet drop) no longer loses the race on the spot. They keep their place for the race's
  new "Rejoin time" (start options and the race editor, default 10 minutes, 0 = retired at once as
  before) ; the race clock keeps running for them, so time away is the penalty, and the race doesn't
  end while they may still come back. Rejoining the server puts them back in : a car that may race
  (the race's required one, the one they're in, else the model they raced with), at the last gate
  they crossed, timed on the race's shared clock. Others see them as "Away" in the standings and
  "Disconnected" in race control. Matched by player name, so a guest (a new random name every
  connection) can't rejoin. *(client + server)*
- **Open doors show for players who join later.** BeamMP sends a door opening or closing as it
  happens, never the state, so a late joiner (or anyone whose game spawned the car later) saw
  every door closed. Each owner now reports their cars' open or broken latches (doors, hood,
  trunk...) ; the server keeps them and they're applied to the car when it appears, through
  BeamMP's own latch sync. Live changes stay BeamMP's. *(client + server)*
- **No more fake "FATAL LUA ERROR" when pausing.** Pausing (J, or the UI's pause button) on a
  server used to throw a deliberate error to stop the game's own local pause, logging a fatal
  error with a stack trace on every press. BeamJoy now stands in for the game's pause toggle and
  just asks the server, which pauses everyone as before. A replay's own play/pause is untouched.
  *(client only)*
- **Fixed: the fugitive tag staying on a car after its arrest** (and still showing once it
  respawned). The end of a pursuit only cleared the tag through the fugitive-list update that
  follows it ; it's now cleared the moment the pursuit stops, and the siren turns off then too.
  Also fixed the cause that could make that update go missing : one module failing while handling
  a server message stopped every other module's handler for it (a dozen share the same cache
  message). Each now runs on its own, and a failure is logged. *(client only)*
- **Weather sync.** Config > General > Environment has a new "Sync weather" toggle. Turning it on
  shares the admin's current clouds, fog and wind with everyone ; after that, what an admin sets in
  the game's own Time and weather panel is applied on every client, fading in over a few seconds.
  Anyone else's changes there are undone. Changing map goes back to that map's own weather. Rain
  isn't included : the game's panel has no rain control. *(client + server)*
- Removed the temporary `racedebugleaderboard` server console command (fake leaderboard entries
  for testing). *(server only)*
- **Races and derby arenas on the Big Map.** The map's BeamJoy section now has a "Races" group and
  a "Derby arenas" group, with a pin for every race and every playable arena on the map, each at
  its own first start position. Set route drives you there, and quick travel puts your car on that
  start, facing the way it starts. Each one also gets a marker on the ground, with a drive-up
  prompt that opens it in Activities with its start form ready ("Open race" / "Open derby" ; an
  arena with a game on shows Join). The markers hide while you're in an activity. Only grid
  races are shown : passive ones can't be started from Activities. *(client only)*
- **Settings > Visual : hide activity markers, hide station and garage markers.** Two new toggles,
  saved on your PC. The first hides the bus line and delivery depot markers, the second the energy
  station and garage markers ; their drive-up prompts go with them (no start line, job board,
  refuel or repair from the marker while hidden). Their Big Map pins stay. The new Visual
  section also takes the dust and particles slider, moved from Vehicle, and a third toggle,
  "Disable ghost transparency" : ghost vehicles stay solid instead of see-through (they're still
  ghosts). The activity markers toggle covers the race and derby markers too. *(client only)*
- **Smoother race / activity starts : one map-marker rebuild instead of several.** Joining or
  leaving an activity made stations, deliveries, bus lines, races and derby each rebuild the map's
  points of interest, 3 to 6 times in the same frame plus once more a moment later, each one
  making the game rebuild every world marker (3-10 ms and ~500 KB of garbage each time). Those
  requests are now gathered into a single rebuild (within ~300 ms, or right away when the Big Map
  opens). *(client only)*
- **Traffic pursuits : none during activities, and other players' traffic flees from you.** The
  pursuit tick no longer starts a pursuit while you're in a race, hunt, infected or derby (lobby or
  game), a delivery or a bus line, and joining one calls off the pursuits you started. Fixed :
  traffic spawned by another player was never picked (the check compared ids from two different
  games), and a fleeing car was never told whom to flee from, so it fled from its owner's own car
  instead of the police. *(client only)*
- **Fixed: BeamJoy's UI staying on screen after "Exit level".** Current BeamMP announces leaving a
  server as `onBeamMPServerLeave` and no longer as `onServerLeave`, which is what all of BeamJoy's
  leave handling listened for, so none of it ran. A disconnect hid it (BeamMP reloads all of Lua
  then), but exiting the level doesn't : BeamJoy kept running at the main menu with its UI up.
  BeamJoy now listens for the new name. *(client only)*
- **Fixed: the game's vehicle selector and pause menu breaking after "Exit level".** Once BeamJoy
  really unloaded on exit (above), it took the game's own `core_vehicles` down with it : an older
  fix unloaded every native it had kept loaded, startup extensions included. The vehicle
  selector, the pause menu's providers and the grid selector went with it, and the main menu
  logged unresolved dependencies on every load until a restart. Those natives now just go back
  to the game's normal lifecycle. Also fixed three UI errors from the unload message arriving
  twice. *(client only)*
- **Fixed: the game crashing when closed while on a server (Alt+F4, the window's X).** Closing
  the game skips leaving the server, so BeamJoy's guard against deleting a server's mods was still
  in place when BeamMP's own exit cleanup deleted them, and the guard stopped it with a Lua error,
  fatal during shutdown. The guard no longer throws, and every game function BeamJoy replaces is now
  put back as the game starts closing too, not only on leaving the server. *(client only)*
- **Fixed: the console flood after leaving a server or exiting the level.** BeamJoy reached the
  game's `spawn` module through the extension system, which turned it into an extension ; when
  extensions were unloaded on leaving, the game deleted its own `spawn`, and its vehicle manager then
  threw "attempt to index global 'spawn'" every frame, which also stopped every other per-frame
  update after it. `spawn` and `commands` are now used directly, and BeamJoy now puts the game's own
  reset functions back when it unloads (Ctrl+R, recover to road, drop at camera and vehicle
  placement went on calling BeamJoy code after leaving). *(client only)*
- **Use other players' cars : doors, hood, trunk, and every button.** Clicking one of the game's
  interactive triggers on another player's car (a door handle, the hood or trunk, a light switch,
  the horn...) now works : the click goes to the car's owner, whose game presses it on their car,
  and everyone sees the result. A held button stays held as long as you hold it. Only on a car
  that's nearly stopped, and not on traffic. Settings > Vehicle > "Lock my vehicles" stops everyone
  but your crew from using yours ; it's off by default. *(server and client)*
- **Hunter GPS colors.** The fugitive's route to their next waypoint is always blue, the hunters'
  route to a revealed fugitive always red, whatever color the GPS was on before. *(client only)*

- **Flip upright and Last road respawns.** Two more respawn options for races (start options and
  the race editor) : every reset or recover during the race, whatever was pressed (a rewind, a
  physics reset, a reload, the other recovery button), becomes the game's flip upright where the
  car is, or its recover to last road. Both keep the car's damage, and the reset penalty applies
  once per reset. *(server and client)*

- **Fixed: the node grabber made the camera go haywire in races without free cam.** The node
  grabber can switch to a free-type camera (Cinematic, Steadycam), which the free cam block then
  kept skipping away from. In a race that blocks free cam but allows the node grabber, those
  cameras are allowed while the node grabber is in use (Ctrl held, or a node still held), and
  letting go puts you back on the vehicle camera you were on. *(client only)*


- **Reset penalties can add time instead of holding the car.** The race's reset penalty has a
  Penalty choice (start options and the race editor) : Hold the car, as before and the default,
  or Add time, where a reset costs no wait but its seconds go on the racer's race time. It shows
  in the same red box as staff penalties and counts the same way in the finishing order, and a
  short "Reset penalty +5s" popup tells the racer. One reset is only counted once. Staff
  clearing a racer's penalties clears these too. *(server and client)*

- **Half-second penalties.** Race control has a +0.5 s button beside +5 s and +10 s, for a cut
  corner or a nudge. Penalties add up to the tenth, and show that way everywhere (the box reads
  "+0.5s", "+10.5s" ; whole seconds stay "+5s"), in the racer's message and the Discord post
  too. *(server and client)*

- **Fixed: no BeamJoy UI on a server whose groups file wasn't a list.** A groups.json keeping
  the groups as a map keyed by name (an older BeamJoy, a hand edit) was merged over the built-in
  groups as-is, so the groups went to players as an object instead of a list : the UI broke on
  it ("findIndex is not a function"), every permission check failed and changing someone's
  group showed nothing. The server turns such a file into a list in rank order at startup and
  saves it back (it says so in the console), and the UI keeps only the list part of anything
  else it gets. *(server and client)*

- **`bj setgroup` works in the server console.** The same as `bj group <name> [group]`, under
  the chat command's name (`/setgroup`), which was easy to type in the console and only printed
  the help. Both now confirm a change ("Player X is now in group Y") ; they used to print
  nothing, which looked like the command had failed. The console help for `bj staffpassword` and
  `bj ownerpassword` no longer names `/staff` and `/owner`, which don't exist : players log in
  with `/login <password>`. *(server only)*

- **Penalties on screen.** A staff time penalty shows as a small red box, "+10s", next to the time :
  beside the gap or time in the race HUD and full standings, the finishing time in race info
  (the Total column widens for it), the podium, and your own clock while you race. The results
  card shows the selected driver's race time with it, and the finish popup says it was added. A disqualified racer gets a black DSQ
  plate and their name struck through. Nothing changes when nobody has a penalty.
  *(client only)*

- **Spectating shows the racer's checkpoints.** Watching a race (as a spectator, or after
  finishing or retiring) shows the checkpoints of the racer you're watching : their next gate
  highlighted, and only as many gates as the race shows its racers, instead of every gate on
  the track. Switching to another racer's car with the game's own vehicle switching moves the
  HUD and the checkpoints to them. *(client only)*

- **The race HUD can be turned off.** Settings > Race HUD layout has a Disabled option : no race
  HUD while racing or spectating. On a controller, the Focus control still brings up the compact
  HUD for its Race info and Retire buttons. *(client only)*

- **Fixed: Start now let the leader start without a car.** The server counts the leader as
  ready when they press Start now, which skipped the vehicle checks the Ready button makes, so
  a leader with no car (or the wrong one) could start a race, hunt, infected game or derby and
  be put on the grid carless. Start now readies the leader up first, through the same checks.
  *(client only)*

- **Race control for staff.** Staff spectating a race get a Race control list in the Races
  tab (under Watching) while it's running : give a racer a 5 s or 10 s time penalty, clear their
  penalties, disqualify them or reinstate them. Penalties are added to a racer's time when they
  finish, so the finishing order (HUD, race info, Discord post) is by time plus penalties.
  A disqualified racer goes to the bottom as DSQ and their leaderboard time is withdrawn (the
  time it replaced comes back) ; one still racing is out, like retiring. Reinstating a finisher
  gives their time back. The racer is told each time. *(server and client)*

- **Joining an activity clears your GPS route.** A route you set yourself (the big map, a
  station or other point) is cleared when you join a race, hunt, infected or derby lobby, take
  a delivery job or convoy, or start a bus line. Routes the activity sets itself are kept.
  *(client only)*

- **Fixed: sliders ran off a small menu.** A slider's track has no fixed width any more, so
  Settings (Dust and particles, freecam FOV and speed) and every other slider shrink with the
  window. *(client only)*
- **Fixed: the freecam FOV and speed sliders showed their value twice.** Also the traffic
  settings' amount, per-player, parked and model weight sliders. *(client only)*

- **Fixed: picking a car while walking put you in the nearest vehicle.** Replacing the unicycle
  turns it into the car, which BeamMP's server always deletes (an edit of a unicycle into
  anything else), so the car vanished and the game moved you to another one. While walking the
  car is now spawned where you stand and you get in it, which puts the unicycle away like
  getting into any car. *(client only)*

- **Removed the unicycle desync workaround.** The fix is in BeamMP itself now (BeamMP/BeamMP#974,
  on its development branch), so BeamJoy no longer clears a destroyed remote vehicle's position
  mailbox. *(client only)*
- **Fixed: the gizmo stayed on screen after saving an arena.** Saving a derby, hunter or infected
  arena with a point selected keeps that point selected (gizmo and all) ; a reload that drops
  the selection hides the gizmo too. *(client only)*
- **Hunters' GPS to the fugitive is red.** With GPS on reveal, the route to a revealed fugitive
  (line, floating arrows, minimap route) is red instead of the stock blue ; every other route keeps
  the stock color. *(client only)*

- **Race updates are a fraction of the size.** Every gate crossing sends the race to every racer and
  spectator, and each update carried every racer's time at every gate plus a second full copy of
  every racer, encoded again for each recipient. On a long track with many racers that was hundreds
  of KB per crossing and more than the server could keep up with, so everything BeamJoy does fell
  further and further behind. Gaps are now worked out by the server and sent as numbers, the
  standings are the racer list itself, each update is encoded once for everyone, and gate updates
  leave out the race settings. The server's JSON encoding is also about 3x faster (same output),
  which speeds up every message and save. Worst case measured (20 racers, 300 gates, lap 40):
  about 1% server CPU instead of more than the whole server, and 80 KB/s per player instead of
  1 MB/s. *(server and client, update both together)*
- **Race times show hours.** From an hour up, times read `1:02:15.40` instead of `62:15.40`, and
  gaps or sector times of a minute or more read as a time instead of thousands of seconds. One shared
  format for the race HUD, race info, the finished popup and the leaderboards. Also fixed: a time
  just under a whole minute could show as `1:60.00` (and `0:60` on the hunter and infected timers).
  *(client only)*
- **The server says when BeamJoyServerHooks is missing.** Without that second plugin folder, chat,
  chat commands and `bj` console commands silently don't work (the console just answers "Unknown
  command"). The server now logs an error at startup saying where the folder should go. The "map is
  invalid" startup warning also names the map it rejected. *(server only)*
- **Everyone gets the green light at the same moment.** Each player's game now keeps an estimate of
  the server's clock, and a race's countdown ends at one shared moment on it. Before, each car
  unfroze and its timer started when the server's "go" reached that player, so higher ping meant a
  later start, and the split between two players was off by the difference in their pings for the
  whole race. The countdown numbers also tick over together, the race no longer starts up to two
  seconds after the countdown reaches zero, and a spectator's live timer no longer includes their
  own ping. A busy server can't skew the shared clock : its replies skip the server's send queue,
  and a clock check made while the server was answering slowly is ignored. *(server and client)*
- **Fixed: race splits drifting, worst on long races.** The gap to a car on a different lap number
  (from when the leader crosses the line until the other car does) counted every completed lap
  twice, so it came out wrong by about a lap time; the longer the race and the more spread out the
  field, the more often it showed. Gaps to a leader who had already finished were also nonsense for
  the rest of the final lap. Race times are also measured on one shared clock from the shared
  green light (see above) instead of each player's own computer clock, which could be corrected by
  the system mid-race and add or remove time. A gate crossing is timed between frames instead of
  rounded up to the next one, the "Finished" popup shows the time the server recorded (it used to
  add your ping), and a spectator's live timer no longer jumps by up to a second on each update.
  *(server and client)*
- **Derby.** A new Activities section with three modes on the map's derby arenas :
  - *Last man standing* : wrecked with no lives left (0-5 extra lives) and you're out ; the last car
    running wins.
  - *Timed* : wrecked cars respawn ; most wrecks when the time runs out wins.
  - *Sumo* : the arena's zone (a circle, rectangle or ellipse) shrinks in steps toward its centre ; leave
    it, fall below it or get wrecked with no lives left and you're out.
  A car counts as wrecked when its engine is destroyed, it hasn't moved for the arena's stuck time
  (pinned or not), or it stays outside the arena zone for a few seconds or falls below its floor, in
  every mode (the zone has bright edge rails, and the derby panel shows how far you are from the
  edge). The last player to hit you before you went down gets the wreck, even when the stuck time
  only runs out later (a kill feed shows it), and the damage you deal is counted and breaks ties.
  Respawns come back repaired at the free start position furthest from the other cars, ghosted for
  a few seconds. A deliberate reset costs a life (only while nearly stopped) ; on your last life
  (and any time in timed) the derby panel offers Forfeit. When a derby ends, a notice opens its
  results. With a vehicle preset, joining the lobby opens the vehicle selector on the preset's
  vehicles (or, with random vehicles, everyone is given one at the countdown) ; a player who still
  has no car 10 seconds into the game is out. A car that's out stays in the arena as a wreck with its hazards on and a greyed nametag,
  and its driver watches the others. Lobbies work like the other modes (invites, crews, Happening
  now, notices), a vehicle preset can be required (or handed out at random), and the results show
  wrecks and damage. Derby wins, wrecks and games go on a leaderboard, and a new Discord option
  posts each derby's standings. The Derby section lists the map's arenas as cards like the race
  list : each card starts a lobby on that arena (its settings open on the card), and an arena with a
  game on shows it and joins its lobby from the card. One game per arena at a time. The full
  window's Leaderboards has a Derby section : ranked by
  wins, win rate, wrecks dealt, damage dealt or derbies played, with each ranking's leader and your
  place listed beside it, your own stats, and every player's wrecks dealt against taken.
- **Derby arenas.** A Derby section in Config > Arenas edits the map's arenas, several per map :
  start positions (one per player), an optional arena zone with its floor depth (needed for sumo),
  and each arena's default settings. The zone is a circle (a radius), a rectangle or an ellipse
  for oval arenas (width and length, turned with the rotate tool, resized by dragging the race
  editor's cyan handles on its sides) ; each keeps its proportions as it shrinks in sumo. The four BeamJoy Free Derby-map arenas come bundled, and Legacy Import brings
  over BeamJoy Free derby arenas (their centre and radius become the sumo circle). A new
  EditDerbyArenas permission (mod by default) guards it. *(server and client)*

- **Staff explode matches the game's own.** It now blasts the car's parts apart like the game's Boom
  (a short repelling burst under the car, fire, every breakable part broken), but only on that car,
  so nearby players' cars aren't thrown about. *(client only)*
- **Dust and particles setting.** Settings > Vehicle has a 0-100 % slider for how much dust, gravel,
  mud, sparks and tyre smoke vehicles throw up, for your game only. *(client only)*
- **Fixed: opening Settings reset saved vehicle settings** (like Automatic lights) to their defaults.
  *(client only)*
- **Arenas tab.** The Hunter and Infected arena editors are now one Config tab with a section each;
  switching sections with unsaved changes asks to discard them first, like switching tabs. The Hunter
  and Infected menus' edit shortcuts open the right section. *(client only)*
- **Fixed: a delivery point's hover text kept saying "Drop-off only"** after it was set to send
  something (the dot's colour already changed). *(client only)*
- **Fixed: couldn't go back to a depot, bus line or station after selecting one of its start slots,
  stops or pumps.** Clicking it deselected it instead ; it now goes back to editing it. *(client only)*
- **Fixed: the editor toolbar showed no tool selected** after switching freeroam sections, or opening
  the Hunter or Infected arena editor, until a tool was clicked. *(client only)*
- **Full name in the menus.** The side panels now say BeamJoy and the big screen says BeamJoy Revived
  instead of BJR ; the sidebar keeps BJR. *(client only)*
- **Import delivery points from BeamJoy Free.** A new Legacy Import row, with the same per-map
  checklist: BeamJoy Free hubs become depots sending packages and vehicles (with a vehicle start slot
  where the hub stood), its points become drop-offs taking packages, cars and trucks. Added alongside
  existing points, skipping any spot within 10 m of one ; a BeamJoy Free point on one of its own hubs
  makes that depot take deliveries too. The new points get jobs once the map is
  saved in the delivery editor, which measures their routes.
- **Pick what Legacy Import brings over.** Each BeamJoy Free importer now shows a checklist instead
  of a yes/no list: one row per race or bus line (grouped by map, and a map's heading ticks or
  unticks all of it), one per map for Hunter and Infected arenas and for stations and garages. Only
  the ticked rows import. Races that can't be imported show greyed out with the reason.
- **Easier to see what's selected with a controller.** The selection highlight in BeamJoy's windows
  is now a white ring with a dark gap instead of orange, which vanished on orange boxes and buttons
  (some buttons showed no ring at all). The pad cursor in the main window, HUDs, vote windows and
  info panel gets the same look, drawn inside the box. *(client only)*
- **Activity posts on Discord.** Each webhook can also post deliveries (each delivery, or one post
  per convoy with everyone's result), hunter rounds (who won, the fugitive and hunters, waypoints),
  infected rounds (who won, the survivors, most infections) and bus lines (a line driven to its last
  stop, or once around a looping line). All off by default, one toggle each.
- **Race distances follow the route.** A race's distance now follows its gates the way the route
  runs (the shortest branch where it splits), includes the stretch back to the first gate on a
  circuit and from the grid to the first gate on a sprint. Every bundled race has one now.
- **Fixed: Discord join and leave posts showed placeholder text.** The server's own language file
  never had those two messages. *(server only)*
- **Fixed Street Course 2 (West Coast USA).** One gate removed from the course. Servers that already
  had the race get the fixed course once, automatically, keeping its leaderboard and settings; a
  server whose admin edited the race keeps their own version. *(server only)*
- **Discord posts without a plugin.** Add channel webhooks in Config > General > Discord and the
  server posts there directly, no ChatHook or other plugin needed (it uses curl, which comes with
  Windows 10+ and most Linux). Up to 10 webhooks, each with its own name and choice of posts (say,
  race results in one channel and votes and chat in another), and a test button for each.
- **Race results on Discord.** A solo run posts its time, what it meant (new server record, new
  personal best and by how much, or how far off the player's best), leaderboard place and vehicle.
  A race with several players posts one message when it ends with the full standings:
  medals for the podium, each time and personal best, and anyone who didn't finish. Can be limited
  to personal bests and records only.
- **Votes, joins and leaves, and chat on Discord.** Map and kick votes post by default; joins,
  leaves and player chat can be turned on. Nothing posted can ping anyone.
- **The UI appears about 2 seconds sooner after the nickname screen.** Start-up waited a fixed 2
  seconds before even checking whether the server's data had arrived. It now goes as soon as it has. *(client only)*
- **Fixed: map and kick vote chat messages showed placeholder text.** The server sends each vote
  message as a translation key and the game translates it with the client's own strings, which
  never had the ten vote messages. They're now in the client's language file. *(client only)*
- **Simple traffic cars are never delivery vehicles.** simple_traffic, and any model named like it
  (starting with "simple", or with "traffic" in the name), is left out when staff build the
  delivery pool, never picked for a job even from a pool built before this, and not listed in the
  pool summary. *(server and client)*
- **Spectating a race shows the full standings.** While watching rather than racing (spectating,
  or following someone after you finish or retire) the race HUD uses its full layout ; it goes
  back to your chosen layout (Settings) when you race again. *(client only)*
- **Fixed: walking players couldn't spawn a car.** Picking a car on the unicycle replaces the
  unicycle, which BeamMP sends as an edit of that vehicle rather than a spawn ; the server only
  accepted edits of vehicles it already listed, and never lists the unicycle, so every one was
  refused and the game dropped the player into the nearest vehicle. It now counts as a new vehicle
  against the group's vehicle cap. The vehicle selector also checks the cap itself before spawning,
  cloning or leaving the unicycle, and says so instead of letting the server refuse it.
  *(server and client)*
- **No resetting other players' vehicles while spectating.** Every reset, recover, reload, repair
  and flip is refused while the vehicle you're watching isn't yours, from key presses and from the
  pause menu's buttons alike. *(client only)*
- **Less lag after joining a server with many vehicle mods.** Each time a server's vehicle mod
  was mounted, BeamJoy's traffic settings rescanned every jbeam file in /vehicles/common/ for
  license plate designs, fully parsing one file per frame (up to 50 ms and several MB a frame, for
  about a minute ; the same scan ran at startup). Files are now read as text and only parsed when
  they mention a plate design, a few milliseconds of files per frame, and a newer scan replaces
  one still running. *(client only)*
- **Also on joining:** BeamJoy built its
  vehicle list by test-loading every mod vehicle's jbeam files, one model per frame, to leave out
  mods that don't load. Every one of those loads also made the game rebuild its whole part index
  from all the files read so far, so each frame took longer than the last (5 ms growing to 40 ms,
  plus garbage collection pauses of up to 120 ms) for about a minute. The list is now built from
  the game's own vehicle data without loading any jbeam, and a mod vehicle is only test-loaded
  where BeamJoy picks vehicles at random (traffic, and the delivery pool when staff rebuild it),
  once per model. A mod vehicle that doesn't load can now appear in BeamJoy's vehicle lists ;
  spawning it fails the same way it does outside BeamJoy. *(client only)*
- **Leaderboards redesigned.** A race's leaderboard (from its results, the Races list, or the big
  screen) now opens on two cards, the track record and your best lap, with how far you are from
  the next place and from the record. Right after a race that set your best it says "New best, up
  N places" (or "First time on the board"). The list shows position, driver, vehicle, best lap,
  gap to the record and when it was set ("3 days ago"). A Top 100 / Around you switch shows the
  record plus five places either side of yours, even outside the top 100, and your row stays
  pinned under the list while it's out of sight. *(server and client)*
- **Big screen Leaderboards tab:** a Races / Deliveries switch. Races lists every race with its
  record and your place (with a search box once there are more than six) ; picking one shows its
  board. Deliveries lists Package delivery and Vehicle delivery with their leaders and your place,
  plus your totals across both. *(server and client)*
- **Delivery leaderboard stats.** The delivery boards now show jobs, success rate, total distance
  and points, and for packages resets and favorite vehicle ; click a column to rank by it (fewest
  resets a job for Resets). Your stats for the board sit above the list. The server now records,
  per player: failed jobs (ran out of time or abandoned ; a vehicle that couldn't spawn doesn't
  count), the route distance of each delivered job, and for package jobs the resets during the
  job and the vehicle it was done in. Scores from before this build have none of these yet, so
  they start from zero (a 100% success rate until a job fails). The boards now hold the top 100
  instead of 50. *(server and client)*

- **The Focus control reaches more overlays.** Besides the race HUD, it now hands the pad to
  the map vote and kick vote overlays (their Vote and Cancel buttons were mouse-only), the bus line
  HUD and the delivery HUD. A running vote comes first, then whichever run is active. The d-pad
  picks, A presses, B or the control again lets go ; the pad is also handed back when the run or
  vote ends. *(client only)*
- **Bus and delivery HUD buttons only show while focused,** like the race HUD's: the bus HUD's
  Stop and the delivery HUD's Unstuck and Abandon no longer sit on screen the whole run. Abandon
  is now a 5 second hold (A or the mouse) instead of a confirm dialog, the same as the race HUD's
  Retire. *(client only)*
- **Fixed: other players saw "Not in Service" on your bus.** Their game put your line's sign on
  the first vehicle you owned rather than the one you were driving, so anyone with another vehicle
  showed the bus's default sign to everyone else. It now follows the vehicle you're in, and moves
  if you switch bus mid-run. *(client only)*
- **Fixed: no bus sign when you had to pick a bus to start a line.** The sign was applied once as
  the run began, sometimes before the new bus was ready, and never retried. It's now reapplied
  whenever the bus you're driving isn't the one showing it, which also covers a respawn or a bus
  swap. *(client only)*
- **Delivery points only ghost you when you slow down.** Every depot zone switched off your
  collisions as soon as you entered it, so driving past one flickered them. Ghosting now starts
  only below about 29 km/h ; once on, it lasts until you leave the zone. *(client only)*
- **Police pursuits skip parked cars.** A parked traffic car (this server's parking pool, or the
  map's own parked cars) could be picked as the fugitive. *(client only)*
- **The controller works on the server's welcome screen.** The pad's menu buttons are held open
  while the welcome popup is up and handed back when it closes, or after two minutes if the close
  is never seen. *(client only)*
- **Main window:** with the rail on the left, the controller cursor is visible again on the
  section that's already open (its active marker was hiding it). The You page's delivery standing
  reads "{points} points, #{rank}". *(client only)*
- **Fixed: the BeamMP launcher dropping players right after they joined.** The server sent every
  part of every message at once, so a join's data burst (well over half a megabyte, ~27 large
  compressed packets in the same instant) reached the launcher together and one arrived corrupt
  (launcher log: `zlib uncompress() failed (code: -3, message: data error)`, then
  `Decompression failed`), which made the launcher quit and drop the game's connection. Messages
  now queue per player and go out at about 40 KB every 100 ms ; small messages still go straight
  out when nothing is queued, and each player's messages keep their order. *(server only)*
- **Fixed: no BeamJoy UI after the connection dropped and the game rejoined.** The start-up that
  builds the UI after the login prompt kept running across a disconnect and crashed on the wiped
  config (`ui.lua:83 attempt to index field 'IntroPanel'`), and the "server data received" flag
  was never reset on leaving, so a rejoin built the UI before the new server's data arrived. The
  start-up now belongs to its session and stops if the session ends, the flag resets on leave,
  and the intro panel check tolerates a missing config. *(client only)*
- **Race HUD takes the Focus control.** During a race the Focus control now focuses the race HUD
  instead of the main window, and shows its Race info and Retire buttons (hidden otherwise). The
  d-pad picks, A presses, B or the control again lets go. Retire is a 5 second hold (A or the
  mouse) that fills the button, letting go early cancels. It also lets go when the race ends or
  the pause menu opens. *(client only)*
- **Infected vehicle presets.** The infected start form has a vehicle preset for each side
  (survivors, first infected) and Randomize, like the hunt. At the countdown a player not in one
  of their side's vehicles (or everyone, with Randomize) is given one ; players infected mid-round
  keep theirs. An arena that forces one vehicle on everyone still wins. The start form is now
  stacked like the hunt's, so it fits the side panel. *(server and client)*
- **Vehicle pool choices are greyed out when the server has no vehicle presets**, with a tooltip
  saying so: the Pool vehicle mode in the race start form and the race editor, and the vehicle
  preset dropdowns in the hunter and infected start forms and the hunter arena editor. The
  controller's cursor skips them too. *(client only)*
- **Race lobby:** the free slots are one row ("5 open slots") instead of a row each.
- **Race results > Leaderboard:** B (or Close) goes back to the results instead of closing.
- **Crews:** "Busy, skips this one" is now just "Busy", and "Free, joins your activities" only
  shows to the crew leader (everyone else sees "Free").
- **Controller:** up / down goes to the nearest row first, then the closest control in it, so a
  toggle at the end of its row (Reveal on final stretch) is no longer skipped. After Start opens
  an activity's options, the cursor lands on the first new option, not the race's Leaderboard
  button. *(client only)*
- **Race info (and the leaderboard / infected results overlay) works with a controller.** While
  it's open it has the pad and the main window steps aside: the d-pad moves between its buttons
  (drivers, laps, Leaderboard, Close) and scrolls a list when there's nothing further that way,
  A selects, LB / RB switch tabs, B closes. Button hints show in its header once the pad is used.
  *(client only)*
- **Fixed: the pause menu losing the d-pad and face buttons.** Opening the game's pause menu now
  lets go of the controller in the BeamJoy menu and any focused notification. While the pause
  menu is up BJS no longer re-grabs the menu inputs, and letting go never switches off an input
  the pause menu is using. *(client only)*
- **Fixed: no "Lobby closes in" timer in race, hunt and infected lobbies** until everyone had
  readied: the client only picked up the lobby's closing time together with the all-ready start
  timer. The Now page's card for your own lobby now shows the timer too. *(client only)*
- **Bus lines list redesigned** like the Jobs depot list: a table with each line's name (loop or
  one way), stop count and route. The controller's cursor selects a row, A (or a second click)
  starts it. *(client only)*
- **Crews:** your own seat no longer shows a status, and a crewmate in the same lobby, race,
  hunt, infected game or convoy as you shows "With you" instead of "Busy, skips this one". The
  leader now gets a hint to select a crewmate to make them crew leader or remove them, and the
  button reads "Make {name} crew leader". *(server and client)*
- **Hunter start options** are stacked (label above the control), like the race start form, so
  they fit the side panel. The win condition and respawn choices use the orange segmented
  buttons, so the selected one stands out. *(client only)*
- **Controller:** when the button under the cursor disappears (Start opening an activity's
  options, a list turning into a lobby), the cursor lands on the lobby's main action if there is
  one, otherwise on the nearest control where the button was, not back on the activity tabs.
  *(client only)*
- **Fixed: the race reset penalty during a hold-to-rewind recover.** With free respawn, the
  penalty now starts when you let go of recover. It used to start when you pressed it, so the
  freeze fought the rewind and the countdown ran down while you were still rewinding. Checkpoint
  respawns and hard resets still apply it straight away. *(client only)*
- **Race HUD and race info redesign.** Both now match the main window's look and are built to
  handle full grids, long races and up to 12 sectors. *(client only)*
  - **Three race HUD layouts**, picked in Settings > Menu > Race HUD layout and saved per player:
    - *Standard:* your position, big gap numbers to the cars ahead and behind, your lap with the
      running lap timer and live delta, this lap's sector strip, last and best lap, and a short
      standings list (the leader, then the cars around you, with the rest folded).
    - *Compact:* the essentials only: position, lap, timer and delta, sector strip, both gaps,
      last and best lap.
    - *Full standings:* every racer with their gap to the leader, the race's progress and the
      fastest lap, for broadcasting or spectating.
  - A chequered flag marks racers who have finished, everywhere they're listed. Folded standings
    say how many in them have finished.
  - **Race info > Live:** one compact row per racer, with this lap's sector strip (purple: the
    fastest anyone has set, orange: the sector they're in), last lap, gaps to the car ahead and
    the leader, and best lap. Finished racers show their time. On a point-to-point stage the lap
    columns count sectors instead. Your row is highlighted.
  - **Race info > Results:** the top three, the classification, and one driver's laps (you by
    default, pick anyone). Every lap is a row with a strip of its sectors coloured by time lost
    (purple fastest in the race, green personal best, amber 0.5s or more lost), so any number of
    laps fits. Selecting a lap shows its sector times. A best-possible-lap row sums the driver's
    best sectors. A Leaderboard button opens the race's all-time times.
  - The info window's frame (also used by the race leaderboard and infected results) has the
    main window's look too.
- **Fixed: the UI flooding errors during lobby countdowns.** The race, hunt and infected lobby
  timers and the Now panel's "your activity" card rebuilt their data on every UI refresh, which
  Angular treats as a value that never settles. Every frame with a timer on screen logged an
  infinite-digest error (over 10,000 in one countdown) and stalled the UI. They now reuse the same
  data until it actually changes. *(client only)*
- **Hide the sidebar when not in use.** New Settings > Menu option. While no panel is open and
  the pad isn't on the menu, the rail shrinks to a small orange handle at its edge (brighter when
  lobbies or crew requests are waiting). Hovering it, the Focus binding or opening a panel brings
  it back. Saved per player, like the rail's position. *(client only)*
- **Crews.** A new Crew tab on the rail and in the full window. A crew is up to 8 players:
  when its leader opens a race, hunt or infected lobby or a convoy, every crewmate who's online
  and free joins it automatically (busy ones skip it and get told why). Crewmates can join the
  leader's private race lobbies. A convoy job with fewer seats than the crew can't be started
  with it. Crews last until the server restarts: disconnecting keeps your seat, and a leader who
  goes offline hands the crew to an online member.
  - Not in a crew: create one (the name is optional), or join from the crew list. Open crews take
    anyone; the others ask their leader first.
  - In a crew: the crew is drawn as eight slanted seats whose signal bars show who's free, busy or
    offline. The leader can invite players (X, or Invite to crew on a player's row in Players),
    accept or decline requests, make someone else leader, remove members and open the crew to
    anyone. The rail's Crew button shows pending requests.
  - Crew invites arrive in the notification stack, last 30 s, and stay while you're busy.
  - Being brought into your leader's lobby or convoy shows a notice in the stack ("Your crew
    joined X's race") with Open lobby (A), which opens the main window on that lobby.
  *(client + server)*
- **Change race settings in the lobby.** The leader has a Change settings button while the
  lobby is open. It reopens the start form with the current settings (the lobby's own timers
  stay fixed). Saving checks them like a start, sets everyone back to not ready, tells the others,
  and steers their vehicle again if the restriction changed. A single-config restriction keeps
  its original capture. *(client + server)*
- **Staff: everyone's vehicles.** The full window's Players tab has an Everyone's vehicles block
  for staff: Freeze all, Unfreeze all, Stop all engines, Start all engines and Remove all
  (Remove asks for a second press). It acts on every player ranked below you. *(client + server)*
- **Staff: cancel any session.** Happening now shows staff a Cancel button on other players'
  races, hunts and infected games (press twice). The players in it get a toast saying staff
  closed it. *(client + server)*
- **Bus lines restyled.** The Bus lines section uses the new card layout: stop count, first and
  last stop, a Loopable tag, and Start straight away (no lobby, bus lines are solo). *(client
  only)*
- **Fixed: empty vehicle picker at the start of a hunt.** A player who wasn't in a car (or was in
  the wrong one for their role) when a hunt started got a vehicle picker with nothing in it, because
  picks were already locked for the countdown. They can now pick freely until they've spawned one;
  with no vehicle preset for their side, that's any vehicle. Hunts start without vehicle presets
  again. *(client + server)*
- **Pick a vehicle before readying up.** Races, hunts, infected games and derbies say so when you
  ready up with no vehicle, unless the game hands everyone one (random vehicles from a preset).
  Before, a hunt, infected game or derby let you in carless. *(client only)*
- **Lobby ready tags.** Each player's ready tag now takes its colour from the same check as its
  text, so a ready leader shows green like everyone else. *(client only)*

- **Private race lobbies.** The race start form's buttons are now Private lobby and Open lobby
  (X). A private lobby is invite only: it's never listed in Happening now or announced, and if
  nobody joins it starts like a solo run as soon as you're ready. One-slot races just have Start.
  The delivery job board keeps X = start solo. *(client + server)*
- **Invites lapse after 15 seconds.** An unanswered race, hunt, infected or convoy invite expires
  after 15 s and the picker (which now refreshes while open) offers Invite again. *(client +
  server)*
- **Delivery leaderboard.** Scores are kept under your nickname when you set one (the same
  identity race leaderboards use), so BeamMP guests who pick a nickname now get on the board;
  guests without one still don't. The Leaderboards tab and the You column refresh every 15 s and
  right after a delivery. *(client + server)*
- **Controller.** A on a dropdown (vehicle pool, grid slot) opens its options as a list: up/down
  pick, A chooses, B closes (left/right still step through them). *(client only)*
- **Fixes.** Picked options in the hunter and infected start forms (waypoints / timed, respawn
  strategy) are orange instead of grey. Double-clicking the rail's logo puts it back again (the
  game's UI didn't pass the double-click on). Starting a bus line closes the menu so the vehicle
  picker is usable. The host's own ready tag matching is sturdier (ids compared as text).
  *(client only)*

### Main window: notifications, lobbies and controller round 2

- **Notification stack.** Race, hunt and infected invites and new lobbies ("X opened a race
  lobby", which used to flash in the middle of the screen) now show as cards beside the rail,
  with Join and Dismiss, in the same stack as the convoy invite. The Focus notification control
  focuses them after the convoy invite: A joins, B dismisses. Joining opens the lobby in the main
  window. *(client only)*
- **Invite players and Start now in every lobby.** Race, hunt and infected lobbies get Invite
  player (X, a player picker showing who's free, busy or already invited) and Start now (Y,
  leader only: starts with everyone who's ready, like the lobby timing out). Hunt and infected
  lobbies now use the same layout as race and convoy lobbies (crown on the leader, ready tags,
  free slots, round settings folded away). *(client + server)*
- **Accepting a convoy invite** opens the convoy's lobby in the main window. *(client only)*
- **Controller.** B on a race's start form cancels back to the race list; the A shortcut on
  Open lobby and the A glyph on I'm ready are gone. Dropdowns (vehicle pool, grid slot) are
  reachable and A / left / right step through their options. The Focus control opens Happening
  now with the cursor on the rail's Now button. Opening a panel with the mouse hands the pad to
  the menu until the panel closes. *(client only)*
- **The menu gets out of the way** when an activity gets under way (a race or game counting
  down, a delivery, a bus run). *(client only)*
- **The rail moves.** It sits lower by default (clear of the race overlay), can be dragged by
  its logo anywhere on screen (double-click the logo to put it back), and remembers where you put
  it. On the left half of the screen, panels, the full window and notifications open to its
  right. *(client only)*
- **Players.** Expanded rows have more room inside the outline. The side panel and Home show a
  Moderate button instead of the moderation box; it opens that player in the full window's
  Players tab, where the box now wraps instead of running off screen. *(client only)*
- **Smaller fixes.** The Welcome screen button only shows when the welcome screen is enabled. Your
  own ready tag in a lobby turns green as soon as you ready up. Settings no longer shows the
  nametag previews that pushed the list off screen. The focus hints ("RB + X") follow your own
  binding of the Focus notification control. *(client only)*

- **The depot list is a table again.** Activities > Jobs shows the depots the way the Jobs window
  did: a count line and filter chips, column headers (depot, distance, jobs, convoy) and one row
  per depot with the selected row highlighted, then Set GPS (A), Join convoy (X) and Change filter
  (Y) underneath. Click a row to select it and click it again to set GPS ; with the pad, the
  cursor selects the row it's on. *(client only)*

- **Convoys in Happening now.** Every convoy forming on the map is its own row (cargo and
  destination, leader, depot, how full) with a Join button that works from anywhere, and counts
  toward the Now badge. Before, other players' convoys only showed as a count on the Delivery
  jobs card. Your own convoy stays as the card at the top. *(client only)*

### Main window redesign: controller and layout fixes

- **The d-pad follows direction.** Up/down/left/right now go to the nearest button in that
  direction instead of stepping through a list, so down from a race's Start goes to the next
  race's Start (not its leaderboard button), and right on a filter goes to the filter beside it.
  Right only leaves a side panel for the rail when there's nothing further right; the full window
  never hands the cursor to the rail (B takes you back to the side panel). *(client only)*
- **Nothing skipped.** Settings toggles, number fields and the nametag colours can all be reached;
  a toggle only counts as disabled when it really is. Number fields take left/right like sliders.
  *(client only)*
- **Player rows.** One row opens at a time, and the pad's outline sits inside the row instead of
  spilling over its buttons. *(client only)*
- **Starting a race survives switching size.** The race and settings you're picking stay put when
  you swap between the side panel and the full window. *(client only)*
- **Only your activity while you're in one.** In a race lobby, a hunt, an infected game, a
  convoy, a delivery or a bus run, Activities shows just that section (side panel and full
  window). Happening now shows your convoy, delivery or bus run too. *(client only)*
- **Race lobby matches the convoy lobby.** Title and lobby line, the timer, chips, numbered grid
  with the leader's crown, ready tags and the free slots, a note on how the start works, then
  I'm ready (A, where the pad lands), Race info (X), Cancel race / Leave, and Paint / Race
  leaderboard. *(client only)*
- **Jobs and convoys are back in the main window.** Activities > Jobs holds your convoy's lobby
  while you're in one (A ready, Y start now for the leader, X invite a player, Leave) and every
  depot otherwise (filter, set GPS, join a convoy). The standalone Jobs and convoy lobby windows
  are gone; the leaderboards live in the full window's Leaderboards tab. A depot prompt's All
  depots opens this section with the pad, and arriving at your convoy's depot brings it up with the
  pad (letting go keeps it down until you've left and come back). *(client only)*
- **Dimming is back.** While a convoy invite or a delivery window has the pad, the rail and its
  panel dim; while the main window has the pad, the invite dims. *(client only)*

### Main window redesign, part 4: controller support

- **Focus the main window from the pad.** The Focus notification control (RB + X / Shift + J,
  Controls > BeamJoy) now covers the main window too, notifications first: with an invite or a
  convoy lobby waiting, the first press focuses it and the next moves on to the main window;
  otherwise it goes straight to the main window, which opens on Happening now. Pressing it on the
  main window lets go (or jumps to a notification that turned up meanwhile). Letting go, or
  backing out with B until you leave the rail, closes the panel or full window; if the rail was
  hidden before, it hides again. *(client only)*
- **Rail.** D-pad up/down picks a button (orange outline), A opens it, left goes into the open
  panel, Y opens or closes the full window, B lets go of the pad. *(client only)*
- **Panels and full window.** D-pad up/down moves through buttons and fields, A presses,
  left/right nudges sliders, right or B goes back to the rail, Y switches to the full window. In
  the full window LB / RB switch tabs and B goes back to the side panel. Starting a race, X starts
  solo. Button hints show at the bottom while the pad is in use. A delivery window that has the
  pad (job board, results, a focused invite) takes priority. *(client only)*
- The controller's menu buttons (and LB / RB for the full window) only leave driving while the
  window is focused; LB is still the clutch otherwise. *(client only)*

### Main window redesign, parts 2 and 3: panels and full window content

- **Starting a race.** Pick a race, then set laps, vehicles and respawns right there; everything
  else (grid placement, pool and tuning options, auto-spectate, DNF and reset penalty, ghosting,
  anti-cheat, gate display and timers) is under **Advanced settings**. Instead of a "joinable"
  switch there are two buttons: **Start solo** (X) and **Open lobby** (A). One-slot races only
  have Start solo. *(client only)*
- **Race lobby.** Your lobby is one card: the race, how long until it closes or starts, chips for
  laps / vehicles / respawns, and the grid with a crown on the leader and a ready tag per player.
  I'm ready / I'm not ready, Race info, Leave and Cancel race (leader) sit underneath. Manual grid
  placement and the paint picker work as before. Joining someone else's race now happens from
  Happening now. *(client only)*
- **Activities.** The section switcher is a row of pills, and Hunter, Infected, Bus lines and
  Settings pick up the new buttons and cards. *(client only)*
- **Players.** Each player is a row with their rank and the car they're in; click it to expand
  their actions (Spectate, Teleport to, Bring here, respawn deleted vehicles), their vehicles for
  staff (Spectate, Freeze, Stop engine, Launch, Explode, Remove) and moderation. In the full
  window, staff also get Freeze all / Stop all engines / Remove all for that player. *(client
  only)*
- **Full window Home.** Three columns: Happening now, Players, and **You** (the car you're in,
  the low fuel button, your delivery standings, and Nametags on/off, Start a vote, Change
  nickname and Welcome screen). *(client only)*
- **Leaderboards tab.** Delivery totals (packages or vehicles, your place pinned) beside race
  best times for any race you pick. *(client only)*
- **Change nickname.** Opens the nickname prompt mid-session (Cancel just closes it). Renaming no
  longer re-runs the connection setup. *(client only)*

### Main window redesign, part 1: edge rail and BJR branding

- **New look, new name on screen.** The main window is now a slim rail on the right edge of the
  screen, branded BJR (BeamJoy Revived) with the new signal-tile logo. Its buttons open small
  panels beside it: **Now** (happening now), **Play** (Activities), **Players** (the count shows
  on the button), **Vote** (if you can start one) and **Setup** (Settings). Press a button again
  to close its panel. The rail stays put and panels open in the same spot every time.
  *(client only)*
- **Happening now.** One list of everything you could jump into: races, hunts and infected games
  forming (Join) or running (Spectate, races only), the activity you're already in (Open takes
  you to its Activities section), and delivery convoys forming (Open jobs). While the panel is
  closed, the Now button shows how many lobbies you could join. *(client only)*
- **Full window.** The rail's **Full** button (or the expand button on any panel) opens a big
  window with tabs: Home (happening now and the player list side by side), Activities, Players
  and Settings. Staff get a Server config button. **Small** takes you back to the matching
  panel. *(client only)*
- **Fuel and hiding.** The low fuel / emergency refuel button moved to the rail. When the host
  lets players close BeamJoy, the rail has a Hide button (the F4 menu brings it back).
  *(client only)*
- **Invites don't cover the panel.** A convoy invite now appears beside the rail, or to the left
  of an open panel, so the panel you're using is never covered. *(client only)*
- **Moved.** The nametags toggle is in Setup > Nametags (it was a duplicate), and the vote
  picker is its own panel. The old main tab is gone. *(client only)*

### Slice 5: Jobs section and leaderboards

- **Jobs window.** Its own centred window, like the job board (the first build put it inside the
  main window, which is too narrow for it). Every depot on the map, nearest first, with its
  distance, open jobs, what it sends and any convoy forming there. Filter by All / Packages / Vehicles, set
  your GPS to a depot, or join a convoy from anywhere (you're brought to the depot when it
  leaves). Job counts refresh every 15 seconds, distances every second. *(client + server)*
- **Leaderboards.** The same section's second view: each player's total for package deliveries
  and for vehicle deliveries, all maps combined, top 50 with your own place pinned below if you're
  further down. *(client + server)*
- **Opening it.** Main window > Activities > **Jobs** shows the nearest depot and how many
  convoys are forming, with an **Open jobs** button (mouse). On a controller, a depot's drive-up
  prompt has a new **All depots** entry that opens the Jobs window driven by the pad: d-pad up/down picks a depot, left/right switches
  between Depots and Leaderboard, A sets GPS, X joins a convoy, Y changes the filter (or the
  leaderboard's type), B closes. Opened with the mouse, it stays mouse-driven. Joining a lobby,
  starting a job or opening a job board closes it. *(client only)*
- **Focus notification control.** Focusing an invite (or the lobby panel away from the depot) is
  now BJS's own control, listed under BeamJoy in the game's Controls menu, instead of borrowing
  the game's Interact. Defaults: RB + X on a pad, Shift + J on a keyboard; rebind it there.
  RB + X is free in every stock input map (RB + Y is the game's Interact, and binding it there too
  stopped RB + Y opening depot prompts). *(client only)*
- Joining a convoy no longer requires being at its depot from any entry point, since everyone is
  brought there when it leaves. *(server)*

### POI sort error (client 2508)

- **"Error while sorting table ... missionMarker ... attempt to compare two nil values"** in the
  log whenever the map's markers refreshed. The game sorts overlapping mission-style markers by
  `data.date`, and BJS's own markers (depots, energy stations and garages, bus line starts) had
  none, so two of them close together crashed the sort. They now carry `date = 0`. Existed since
  Phase 1's station markers, not new with deliveries. *(client only)*

### Job board route fix (client 2507)

- **The route's dots and line didn't line up with the stops** on multi-stop jobs. They were
  drawn in a separate column with fixed spacing; each stop now draws its own dot and the line
  down to the next one, so they stay aligned with any number of stops. *(client only)*

### Job board fix (client 2506)

- **The board's details panel stopped following the selection** (the highlight moved, the
  details kept showing an earlier job). The new route list was rebuilt as a fresh array on every
  UI refresh, which AngularJS never settles on, so it gave up refreshing the panel. The list is
  now built once when the board data arrives; the convoy lobby's slot list had the same pattern
  and got the same fix. *(client only)*

### Slice 4 follow-ups (client 2504, server 2360)

- **Multi-stop package jobs.** Some package offers (about a third, when the map allows) now have
  2 or 3 drop-offs in a row: depot, then stop 1, stop 2 and maybe stop 3, holding at each. Every
  leg stays within the server's route distances, the target time covers all legs plus the holds,
  and the score gets x1.15 for 2 stops or x1.3 for 3 on top of the longer route. The board shows
  "3 stops" and the whole route with each leg's length, the HUD shows "Stop 2 / 3", and the server
  checks each stop's position like the final one. Vehicle jobs stay single-stop. **Needs one save
  in the Freeroam editor's Deliveries section** so the stop-to-stop legs get measured. Every pair
  of package drop-offs is measured, whatever the route distance settings, so changing Shortest or
  Longest route later never needs another save. That first save takes longer than usual; later
  saves reuse the measurements. *(client + server)*
- **Un-readying puts the lobby countdown back.** When everyone is ready the countdown drops to
  5 seconds; if someone then un-readies (or an unready player joins), it goes back to what was
  left when the last player readied. The leader's Start now still sticks. *(server)*
- **Vehicle sync delay.** Vehicle jobs (solo and convoy) now start their clock 8 seconds after
  the vehicles spawn, so every player's new vehicle has synced before anyone drives. The vehicle
  stays frozen and the HUD counts down, then "Go!". *(client + server)*
- **Convoy lobby now waits 180 seconds by default** (slider up to 300). A server that already
  saved its Deliveries settings keeps its saved value. *(client + server)*
- **Vehicle blacklist by configuration.** Config > General > Deliveries lists each model with an
  arrow that opens its configurations, each with its own tick box. Unticking the model still
  blocks all of it, including configurations a later refresh adds; a partly blocked model shows
  "3 / 5". Searching also matches configuration names. Existing model blocks carry over; press
  Refresh from my game once so configuration names show cleanly. *(client + server)*

### Slice 4: convoys and Unstuck

- **Convoys.** Up to 4 players take one job together, one package or one vehicle each (a vehicle
  convoy is capped at the depot's start slot count, and member 1 takes slot 1, member 2 slot 2,
  and so on). On the job board, A starts a convoy on the selected job and X still starts solo.
  *(client + server)*
- **Convoy lobby.** A HUD panel with the job, a countdown and every member: A ready / not ready,
  Y start now (leader only), X invite a player, B leave. The convoy leaves when the countdown
  runs out (Config > General > Deliveries > **Convoy lobby**, 60 s by default), or 5 seconds after
  everyone is ready or the leader presses Start now. Members don't have to wait at the depot:
  when it leaves, everyone is brought there (vehicle convoys: your delivery vehicle spawns on your
  start slot; package convoys: your own car is moved to your start slot, or next to the depot if it
  has none). If the leader leaves, the next member leads; an empty lobby breaks up and its job
  goes back into rotation. *(client + server)*
- **Joining.** Other players join from the depot's drive-up prompt (one "Join <leader>'s convoy"
  entry per lobby forming there), from the board's new **Convoys forming here** list, or from an
  invite. An invite shows top right with a bar counting down 20 seconds and can be accepted from
  anywhere. *(client + server)*
- **Pad buttons never interfere with driving.** An invite takes no pad buttons until you press
  the game's own "interact" chord (RB + Y on a pad, Shift + E on a keyboard, or whatever you
  rebound Interact to), which focuses it: then A joins and B declines. The lobby panel takes the
  pad's buttons while you're at the depot; away from it, the same chord focuses it. Mouse and
  keyboard always work. *(client only)*
- **Grace period and bonuses.** The first delivery starts a grace period (20% of the target
  time, 45 s to 3 min). Delivering inside it earns the convoy bonus (+10% per extra member) and
  the "driving together" bonus: the server checks every member's position once a second (from
  20 s after the start until the first delivery), and the share of checks where you were within
  200 m of another member gives up to +20%. Delivering after the grace period scores without
  either; the 2x target deadline still fails anyone left. Nobody waits for anyone. *(server)*
- **Convoy results.** The results panel adds the convoy and driving-together lines and a table
  of every member (time, condition, driving together, score, or "Still driving" / "Out of time" /
  "Left"), which fills in as the others finish. The HUD shows the convoy size and, once someone
  has delivered, the time left for the bonus. *(client + server)*
- **Unstuck** (vehicle jobs). A HUD button next to Abandon that puts the vehicle back on the
  nearest road it recently drove on, keeping its damage (the pause menu's own "recover to road"
  call with repair off). Only when nearly stopped, then a 30 second cooldown; the button says
  "Stop first" or "Unstuck in 12 s" when it can't be used. *(client only)*
- The job board's details now list the drop-off type and how many players a job takes, and the
  scoring text mentions the convoy bonuses. *(client + server)*

### Slice 3 fixes (client 2501)

- **Delivery vehicle faced backwards at the start slot.** The game's spawner already turns the
  rotation 180 degrees, so the slot direction is now passed as is. *(client only)*
- **Resets repaired the delivery vehicle.** The vehicle's own `recovery.recoverInPlace()` calls
  `spawn.safeTeleport` without a repair flag, and that flag defaults to repairing. During a
  vehicle job, R now uses a keep-damage flip in place (the same call career uses), and
  hold-to-rewind (which repairs when released) does the same flip instead. The pause menu's
  Repair stays blocked. Infected and package jobs keep the repairing in-place recovery, as
  before. *(client only)*

### Slice 3: vehicle delivery

- **Vehicle jobs.** A depot that sends vehicles and has at least one start slot now offers
  vehicle jobs next to its package jobs. Each goes to a point accepting cars or trucks, and the
  vehicle is picked to match (a truck only goes where trucks are accepted). Starting one replaces
  your car with the delivery vehicle at the depot's first free start slot, facing the slot's
  arrow, and you keep the vehicle afterwards. *(client + server)*
- **Vehicle pool.** The server has no vehicle list, so an admin's client builds one from its own
  installed vehicles (BJS clients only ever run stock vehicles plus server mods, so it matches
  every player) and uploads it. This happens automatically the first time an admin joins a
  server with no pool, and again from Config > General > Deliveries > **Refresh from my game**
  after adding mods. Eligible: Car and Truck models; Factory, Service and untagged configs (a mod
  model with only Custom configs keeps those); no police, race, rally or drift builds. The same
  panel lists every model with a tick box: unticking one keeps it out of vehicle deliveries (a
  delivery-only blacklist, separate from the spawn blacklist, which also applies). Stored in
  `BeamJoyData/db/deliveryPool.json`. *(client + server)*
- **Condition score.** The delivery vehicle's part conditions are set up fresh when it spawns
  (`partCondition.initConditions`, the same call the game's own freeroam delivery uses; freeroam
  vehicles otherwise have none). At the drop-off the client counts parts at integrity 0 out of
  all parts, the same count career's vehicle delivery uses. The server bands the share: Pristine
  1.0, Minor up to 5% 0.85, Moderate up to 15% 0.6, Heavy 0.3. It shows in the results as
  "Condition, Minor damage (2 of 58 parts broken)". If the game can't read the parts within
  3 seconds, the job still delivers and the condition counts as undamaged. *(client + server)*
- **No repairs during a vehicle job.** The shared recovery claim now blocks the pause-menu repair
  for vehicle jobs, and garages refuse service until you deliver (a new
  `onBJRequestStationInteraction` handler). Refuelling stays allowed, and resets still only
  recover the vehicle where it stands. Package jobs are unchanged. *(client only)*
- Board, HUD and results show the vehicle's own name as the cargo, with vehicle-specific scoring
  text. *(client only)*

### Slice 2: solo package delivery

- **Depots in the world.** Every point that sends packages gets a floating delivery marker
  (the game's own `poi_delivery_round`) with a drive-up prompt, **View jobs**, sized to the
  depot's zone, plus a Big Map pin under a new **Delivery depots** group in the BeamJoy section.
  Hidden during a Race / Hunter / Infected round, during your own job, and while the Freeroam
  editor is open. *(client only)*
- **Job board**, the first controller-driven BJS window. Lists the depot's jobs (cargo, drop-off,
  route distance, target time). D-pad browses, **X** starts solo, **B** closes, and mouse and
  keyboard work too. It closes itself if you drive away. Jobs come from the server: each depot's
  board is shared by everyone, generated when someone first looks, topped up the moment a job is
  taken, and rotated after a few minutes untaken. Destinations stay within the configured route
  distances. *(client + server: new `services/deliveries.lua`)*
- **Controller navigation** (`beamjoy/uiNav.lua`). While a delivery window is open, BJS turns on
  the game's own per-button menu action maps (`MenuIndependent_menu_item_*`, `cui_action_2`,
  `cui_context`, the same ones the Vue menus use), so the pad drives the window instead of the car.
  The window listens for the game's `UINavigation` event. It re-asserts them every 300 ms because
  the Vue menu tracker switches untracked maps off when it resyncs, and on close it turns off only
  the maps it turned on. The existing BJS windows are unchanged. *(client only)*
- **The run.** GPS to the drop-off, an orange disc on its zone, and a HUD (cargo, destination,
  distance, time against the target, Abandon). Hold inside the zone for the configured seconds
  (default 3). The server then checks your vehicle's position (`MP.GetPositionRaw`, skipped if
  BeamMP can't say) and scores it. The server owns the clock: the job fails at twice the target
  time. The job is tied to the vehicle it started in, so switching vehicles, deleting it or
  teleporting (more than 150 m between two ticks) ends it. Teleport-to-player, walking mode,
  reload, go-home, recover-to-road and drop-at-camera are blocked. A delivery and a bus run can't
  run at the same time. *(client + server)*
- **Ghosting at delivery zones.** Any of your own vehicles inside any delivery point's zone is
  ghosted (new `delivery` reason), whatever the collisions mode, so nobody can block a depot or
  a drop-off. *(client only)*
- **Scoring and results.** Base 100 per route km (min 50) times a time factor (target / actual,
  clamped 0.5 to 1.25). Condition, convoy and cohesion factors join in later slices. A results
  panel (controller-driven: **A** opens the destination's own board when it's a depot too, **B**
  closes) shows the breakdown and your running total for that cargo type with your rank. Totals are
  per player per type, all maps combined, in `BeamJoyData/db/deliveryScores.json` (guests aren't
  ranked). *(client + server)*
- **Shared in-place recovery** (`beamjoy/recoveryPolicy.lua`). Infected's "a reset becomes an
  in-place recovery that never repairs" redirect moved into one module that Infected and
  deliveries both claim, at `beamjoy_inputs`' `onBJRequestCurrentVehicleReset` hook instead of by
  swapping the global `resetGameplay`. Infected's behaviour (speed / relock gate, GAME only) is
  unchanged. A package job allows repairs, since damage doesn't count for packages. *(client only)*
- **Delivery settings** (Config > General > Deliveries): shortest and longest route, target speed
  (default 40 km/h), jobs per depot, job rotation minutes, drop-off hold seconds. *(client + server)*
- Fixed (build 2498, from the first test) job board and results buttons needing two presses.
  The press tracker only saw events while its window was open, so the release of the press that
  closed a window (X starting a job, A on the results) was missed. That button then looked "still
  held" and the next first press was dropped. *(client only)*
- Fixed (build 2498) the pad buttons a delivery window uses also triggering the game's own global
  UI-nav defaults: B toggled the pause menu, Y (driving view) the Big Map, and the d-pad / A moved
  and clicked Crossfire focus. A window-level capture listener on the game's `ui_nav` DOM event
  stops those while a delivery window is open. Start still opens the pause menu. *(client only)*
- Fixed (build 2498) world labels from the Freeroam editor (depots, stations, bus stops) staying
  on screen after switching to another config tab. Only switching sections inside the Freeroam
  tab cleared them. A running bus line or delivery redraws its target disc afterwards.
  *(client only)*
- Fixed (build 2499) BJS Big Map POIs never showing as their own pin on the map, only in the
  sidebar list or inside a numbered cluster of 2+. The pin is drawn from the marker icon atlas
  (`core/art/gui/images/iconAtlas.json`, names like `poi_fuel_round`), a different set from the
  sidebar card's UI icon font that BJS was passing it (`fuelPump`, `garage01`, `bus`,
  `deliveryTruck`). An unknown atlas name draws nothing. POIs now carry a separate `mapIcon` for
  the pin: depots `poi_delivery_round`, stations `poi_fuel_round`, garages `poi_garage_2_round`,
  bus lines `poi_dealer_1_round` (the same icon as their world marker). This affected stations,
  garages and bus lines too, not just depots. *(client only)*
- Fixed the Voting settings panel always showing its defaults instead of the saved values: the
  server never included `Voting` in the config it sends to admins. *(server only)*

### Slice 1: delivery points

- **Delivery points editor** (Config > Freeroam > Deliveries). Each point has a zone (center +
  radius), what it **sends** (packages, vehicles) and what it **accepts** (packages, cars, trucks).
  A point that sends anything is a depot and will offer jobs. Points that send vehicles also get up
  to 4 **vehicle start slots** (position + facing, one per convoy member), with a warning when a
  vehicle depot has none. Same gizmo, world-click, set-to-vehicle and teleport tools as stations.
  *(client + server)*
- **Import from map** adds the current level's own delivery facilities (West Coast USA ships about
  65): real parking-spot positions, tags from the game's logistic types (parcels, food, parts and
  so on become packages; private/repair vehicles become cars; large trucks become trucks).
  Additive; names already in the list are skipped. Vehicle depots get up to 4 start slots: the
  game lists only one vehicle spot per facility (career spawns one vehicle at a time), so after
  that spot and the facility's other spots, the rest are filled from the level's nearest parking
  spots from every sites file (street parking included), within 60 m, car-sized (7.5 m+ for
  truck-only depots) and at least 4 m apart. Facilities that list no vehicle spot at all are
  filled around the depot itself (build 2495 left those with none, and every other one with 1).
  Residential neighbourhoods are skipped because they're whole zones with no single drop-off spot.
  *(client only)*
- **Route lengths measured on save.** The saving admin's client walks the map's road graph
  (`map.getPointToPointPath`) for every depot-to-destination pair a job could use, in a background
  job with a progress counter, then sends the lengths with the points. Lengths already measured
  between the same two positions are reused (seeded from the server's stored routes when the editor
  opens), so only new or moved points cost anything. Stored server-side in
  `<map>_deliveryroutes.json` next to `<map>_deliverypoints.json`; clients only receive the points.
  Gated by the existing Edit Freeroam Data permission. *(server: new `services/deliveryPoints.lua`)*
- Removed the yellow text and dark outline from the selected row's name box in the Stations &
  Garages, Bus Lines, Deliveries and Hunter/Infected spawn lists: the name stays plain black text
  on the highlighted row. *(client only)*
- Fixed the Freeroam editor's Lua side keeping its last section after the tab closed while the tab
  itself always reopens on Stations & Garages. *(client only)*

## [1.10.6] - 2026-09-24

Client build 2494, server build 2354.

- Night speed slider's "limited by the day length" note (and the cycle readout) now wrap instead of
  stretching the config window's column, and the slider with it, off the edge of the interface:
  every table cell inherits `white-space: nowrap` from the shared stylesheet. *(client only)*
- **Fixed a big hitch when opening the config window (and on race/hunter starts, paint and
  config-label lookups, traffic spawns).** Found with BJSpikeProfiler's per-job timing:
  `config.lua`'s `sendModelBlacklistToUI` job took 26 ms and allocated **37 MB** in one frame each
  time the window opened, followed by GC pauses of up to 112 ms. Root cause:
  `beamjoy_vehicles.getAllVehicleConfigs`'s cached path deep-cloned the entire vehicle database
  (`table.clone` is a full `deepcopy`) on every call, twice for cars + trucks, cloning everything
  before filtering. That included callers that only look up a single model (`getConfigLabel`,
  `getAllPaints`) or just check whether a model exists (race/hunter `modelAvailableLocally`). The
  cached path now returns a new top-level map pointing at the shared cached model tables (all
  callers are read-only). It's written directly rather than through `table.assign`, which is itself
  a recursive deep merge. `sendModelBlacklistToUI` also now uses the existing lightweight
  `getAllVehicleLabels`, since it only needs key/label pairs. *(client only)*
- **New standalone debugging tool: `Tools/BJSpikeProfiler.zip`** (separate mod, not part of
  `BJ.zip`, costs nothing unless loaded from the console with
  `extensions.load("bjSpikeProfiler")`). It keeps the game's own per-hook Lua profiler armed every
  frame and logs only frames over a threshold, plus a summary of which hooks show up in spikes.
  First findings: the sunrise/sunset hitch is the game's own night-light sweep (about 5,500
  lights/emissives on West Coast, ~20 ms and ~1-1.4 MB garbage in one frame, once per
  transition). The game's `setTimeOfDay` applies night lights immediately whenever a time is
  written, so it's attributed to whichever of BJS or `core_environment` crosses the boundary
  first. It's never run twice, and it costs the same as in vanilla.
- **Day/night clock redesign: real sunrise/sunset, no per-frame corrections, synced date.**
  - **Night is now real sunset to sunrise.** The day/night split used to be a fixed 18:00-06:00.
    It now uses the same astronomy the game itself uses (a line-for-line port of
    `core_solarTimeOfDay.getSolarNightWindow`: the map's latitude/longitude/time zone/DST rule
    and the date, rounded to whole minutes), so night speed kicks in at the actual sunset,
    matching the vanilla environment panel's own day/night bar. Maps without solar data fall
    back to the old fixed split.
  - **New shared module `envClock`** (`Client/BJ/lua/envClock.lua` and
    `Server/BeamJoyServer/utils/envClock.lua`, byte-identical copies): the whole clock's math, so
    the server and every client compute exactly the same thing. Whole cycles are skipped with a
    modulo and segment layouts are cached, so the per-frame call allocates nothing.
  - **No more per-frame correction.** The engine can only free-run at one speed, so BJS used to
    correct it toward the synced clock every frame at night. The engine is now handed a
    different `dayLength` per phase (`dayLength / that phase's speed`), switched at sunset and
    sunrise, so its own advance already matches the synced rate. Per frame BJS only recomputes
    the synced state (pure math, no engine reads) and writes only on a transition (day/night,
    play/pause, a new date or setting). A 250ms `onSlowUpdate` drift check is the safety net.
  - **Always within the game's own bounds.** The engine's per-phase `dayLength` never leaves
    the vanilla panel's 5 min to 24 h range: the effective day/night speed is limited so that
    `dayLength / speed` stays inside it (`envClock.effectiveScale`). At a 5-minute day length,
    night can't go above 1x. The config slider's range follows the current day length and says
    when it's limited.
  - **Synced date.** A date picked in the vanilla panel by someone with SetEnvironment now
    applies to everyone (sunrise, sunset and the moon all depend on it). It's written to the
    engine only when the synced date changes, never re-pinned continuously, so BJS can't fight
    anything the engine does with its own date. The server seeds it from the first client's
    level date. No midnight rollover yet: still investigating the moon jump (see TODO).
  - **Per-map solar data.** The first client on a map reports that map's
    latitude/longitude/time zone (`envObserver`). The server keeps it per map (persisted) and
    syncs it, and collapses the clock on a map change under the old map's data.
  - **Config readout fixed.** The full-cycle readout now uses the real day/night split for the
    synced date instead of assuming 50/50.
  - `setEnv` now only accepts the fields it's meant to change (the server previously copied any
    key a client sent into its own state), validates the date, and clamps the day length to the
    game's bounds.
  - Level loads reset what BJS thinks it last wrote, so a fresh level's `TimeOfDay` gets
    everything rewritten (date included).
  *(client + server, server needs deployment)*
- **Fixed pausing/unpausing time or changing day length teleporting the clock** (sometimes a whole
  cycle in under a second). The vanilla panel's play button and day-length picker call `setState`
  with a bare partial (`{play = ...}` / `{dayLength = ...}`, no time), and `interceptEnvState` only
  re-anchored the synced clock's epoch when an explicit time came in. Unpausing therefore advanced
  the clock by the entire time spent paused in one step, pausing froze on the last epoch's value
  instead of the current position, and a day-length change applied the new rate to the whole window
  since the old epoch; whichever wrong value resulted was also sent to the server as
  authoritative. Any play-state or rate change (play, dayLength, dayScale, nightScale) now
  collapses first, starting the new epoch from where the clock actually was under the old
  settings, matching the server's own `collapseToD`. *(client only)*
- **Fixed the clock running on through a game pause (J) and snapping back afterwards.** The
  client's `currentToD` didn't check `simPause`, unlike the server's `isToDPlaying`, so clients
  kept advancing while the server's clock was stopped, then got re-anchored back by the whole
  pause's worth of time on unpause. *(client only)*
- **Night speed slider** in Config → Time & Environment (shown while time sync is on), 0.1x to
  10x, backed by the existing `nightScale` sync field (default stays 2x). Underneath it, a live
  **full day/night cycle** readout (total, plus day and night halves) recalculates as the slider
  moves and whenever the vanilla panel's day length changes, since the vanilla panel's own "day
  length" assumes night runs at 1x and stops matching the real cycle once night speed changes.
  Server `changeEnv` clamps `dayScale`/`nightScale` to 0.1-10 and drops non-numeric values.
  *(client + server, server needs deployment)*
- **Gravity sync no longer writes every frame.** `updateGravity` used to call native `setGravity`
  unconditionally on every frame while gravity sync was on. Native's `setGravity` fires the
  `onEnvironmentChanged` hook and queues an `obj:setGravity(...)` Lua chunk into every vehicle's
  own VM (traffic included), so this was compiling and running one chunk per vehicle per frame for
  nothing. Now only writes when the level's actual gravity differs from the synced value (with a
  float32 tolerance, since native never reads back bit-identical). *(client only)*
- **Paused time-of-day no longer writes every frame.** Same pattern: with time sync on and the
  cycle paused, `updateToD` re-pinned the time through native `setTimeOfDay` every frame, firing
  `onEnvironmentChanged` across every extension each time. Now only writes when native is actually
  playing or holding a different time. The playing path already worked this way. *(client only)*
- A stale `nightBrightnessMultiplier` field (setting removed in 1.10.3) in an existing
  `environment.json` is now dropped on server boot instead of being re-saved/broadcast forever.
  *(server only, needs deployment)*
- Resolved the "dayScale/nightScale may be dead code under 0.39" TODO: they are NOT dead. Native
  0.39 no longer reads either field, but BJS's own synced clock (`computeCurrentToD`, both twins)
  does, and enforces it through the per-frame correction in `updateToD` - nights really do run 2x
  faster by default (confirmed live). Kept as-is. (Client build 2488 / server 2351 briefly removed
  them on the wrong premise; reverted in full here.)
- Removed the one-time derby race migration (`migrateDerbyRaces` and its helpers in
  `services/races.lua`) added for the 1.10.5 release. It already shipped and did its job there
  (self-tracking via `dao_bundled`'s own ledger, so any server on 1.10.5 or later either already
  ran it or will on next boot) - no reason to keep carrying that one-shot code forward into ongoing
  development. *(server only, needs deployment)*

## [1.10.5] - 2026-09-24

Client build 2487, server build 2349. A shared-component bug fix affecting every slider in the app,
a bus-line destination-sign timing fix, cross-client bus displays, an optional strict-bus-stops
mode, a "preserve fuel on reset" option, low-fuel HUD buttons, a double-welcome-screen fix, and a
chat display fix.

- **Real, confirmed bug (direct report, live-tested across many captures on two separate players):
  synced time-of-day never actually stayed in sync while playing - the native clock could freeze
  completely (confirmed frozen bit-for-bit for 35+ real seconds) while the server's own authoritative
  ToD kept climbing correctly the whole time, and the visible sky just drifted further and further
  out of sync with no recovery.** Two real, distinct bugs, found and fixed in sequence:
  - First fix: a regression from the earlier "night sky stuttering" fix (which replaced an instant
    per-tick ToD snap with a short native lerp via `onServerTick`). The installed game's own
    `core/environment.lua` `setTimeOfDay` unconditionally cancels any in-progress lerp
    (`if not updatingWholeState then stateLerp = nil end`) - `updateToD` was calling it
    unconditionally on every single onUpdate tick (confirmed via a live capture to be far more often
    than the ~100ms assumed - this client extension's onUpdate fires every render frame, not on the
    server-side polling-timer cadence CLAUDE.md documents for `services/*`) while time-sync was on,
    even when nothing had actually changed, killing `onServerTick`'s own once-a-second corrective
    lerp before it ever had a chance to converge. Fixed by only re-calling `setTimeOfDay` from
    `updateToD` while playing when `dayLength`/`dayScale`/`nightScale` genuinely changed since the
    last time it ran.
  - This fix alone turned out not to be enough - drift still climbed without bound and the native
    clock could still freeze completely, confirmed via a deeper capture showing `updateToD` writing
    the exact same value it had just been told to overwrite, over and over, for over half a minute,
    even with the write attempt itself confirmed to be reaching the engine
    (`core_environment.canChange()` true throughout). Root cause, confirmed by reading the installed
    game's own source: `core_environment.getTimeOfDay()` does not return a fresh table - it returns
    a reference to ONE shared, module-level singleton (`local timeOfDay = {}` in
    `core/environment.lua`) that every caller in the engine reads AND writes. `updateToD` was
    mutating that same shared table in place and passing it straight back into `setTimeOfDay` - but
    `setTimeOfDay` fires the native `onEnvironmentChanged` hook *before* it actually writes to the
    real TimeOfDay object, and anything anywhere in the engine reacting to that by calling
    `getTimeOfDay()` again silently clobbers the pending value back to the stale one (same shared
    table), so the write that follows just reapplies the stale value - a no-op disguised as a real
    write. Fixed by never mutating or reusing that shared table: `updateToD` now only ever reads it
    for a "is there a level loaded" existence check, and builds a fresh, BJS-owned table for every
    outgoing `setTimeOfDay` call instead. `onServerTick` already built a fresh table for its own
    `setState` calls (confirmed safe) and `interceptEnvState`'s own `state` parameter is confirmed
    safe too (`getState()`, unlike `getTimeOfDay()`, already copies into a fresh table on every
    call) - the shared-singleton bug was isolated to this one spot. *(client only)*
  - A third, separate but real bug found by reading the code (not from a confirmed live symptom -
    the "non-admins" report only confirmed drift was fixed, admin behavior was never actually
    tested): the vanilla environment panel calls into `interceptEnvState` continuously while open
    and playing, just to keep its own display current, not only on a genuine user edit.
    `interceptEnvState` tried to tell those apart by checking whether the panel's own displayed
    time differed from BJS's last-known synced time by more than about a minute of in-game time -
    but BJS's own known time only refreshes once a second while the panel's own display advances
    every frame, so ordinary playback drift alone crosses that threshold constantly (worse still at
    short day lengths), and would get misread as "the player dragged the slider" - which then gets
    pushed to the server as the new authoritative time, fighting the real sync. That push only ever
    reaches the server for a player with `SetEnvironment` permission, so this would only ever have
    affected admins. Fixed by only ever treating the panel's time value as a deliberate edit while
    paused - a playing clock was never "at" one specific time for a user to have dragged to in the
    first place, so the threshold-guessing this replaces was never sound to begin with.
    *(client only)*
  - A fourth bug, this one confirmed live (direct report: "not smooth, especially at night...
    gets LESS smooth at higher framerate" - drift itself confirmed gone by this point). The
    vanilla panel calls `setState` on every single render frame it stays open, for all sorts of
    reasons unrelated to time (cloud cover, wind, ...). `interceptEnvState`'s own "rollback
    server-driven settings" step ran unconditionally on every one of those calls, forcibly
    re-pushing time/play/etc through a REAL native `setState` call regardless of whether anything
    actually needed correcting - restarting/interfering with whatever lerp was already in flight
    (onServerTick's own correction, or native's own natural interpolation), every single frame the
    panel stayed open. More frames per second meant more restarts per second, giving any one of
    them even less time to actually settle before being cut off again - exactly explaining "gets
    worse at higher framerate". Fixed by only touching fields that are actually wrong (same 0.001
    drift threshold onServerTick already uses for `time`; exact comparison for the discrete
    host-configured fields) - nothing to correct now means `state`/`lerpSeconds` pass through
    completely untouched. *(client only)*
  - **Fifth: a full redesign, not another bug fix** (direct report after all four fixes above:
    "not smooth, especially at night... some other solution might be required" - correctly
    identifying that this needed more than another round of tuning). Root design flaw underneath
    all four fixes above: the installed game's own native `play` auto-advance has NO concept of
    `dayScale`/`nightScale` at all (confirmed: zero references to either in the installed game's
    own `core/environment.lua`) - it can only free-run at ONE flat rate for the whole cycle.
    Whenever `dayScale ~= nightScale` (the default: nights pass twice as fast), native's own flat
    rate can never actually match the server's real, asymmetric one - not a correction-frequency
    problem no amount of tuning could fix, a structural rate mismatch, worst at night. Cranking up
    the old once-a-second server broadcast (the obvious next lever) was explicitly rejected per
    direct request as "very performance intensive... some other solution might be required."
    Redesigned around an EPOCH instead of a per-tick value, the same "push a duration, not a
    timestamp" pattern this codebase already uses for race/hunt elapsed time: the server pushes
    `{ToD, epochAgoMs}` (ToD at that duration ago, not a raw timestamp - server/client clocks
    aren't comparable directly) only when something actually changes, plus an infrequent 60s
    safety-net resync (down from once a second - a 60x reduction, strictly cheaper on the network
    than before, direct answer to the performance concern) rather than continuously. Every client
    derives its own exact current ToD locally and on demand from that one epoch, via a closed-form
    (not a loop) piecewise day/night calculation - correct for any elapsed duration with zero
    further network cost. While paused, this pins that exact value directly (unchanged - that half
    was already working). While playing, native's own free-run still drives the always-smooth
    per-frame motion (day, at the default `dayScale=1`, needs essentially no correction this way),
    corrected toward the exact target far more often than before (every 200ms, purely local -
    no added server/network cost at all), so even night's unavoidable rate mismatch becomes many
    small nudges instead of few large ones. Also fixed a bug this redesign itself introduced
    before ever shipping (caught in review): `sendEnv`'s default payload used to default to the
    raw epoch-anchored `ToD` for any unrelated change (e.g. toggling `gravitySync` alone) while
    playing, which would have told the server to roll the clock back to that stale epoch value -
    fixed by using the same live local computation there too.
    - **Follow-up, confirmed live (direct report: "much smoother, however at high framerates over
      60 it still can seem jerky... jerking increases with framerate")**: the routine correction
      above initially used a short lerp. The installed game's own `core/environment.lua` steps
      every in-progress lerp with `stateLerp.elapsed = min(stateLerp.elapsed + max(dtReal, 1/60),
      stateLerp.duration)` - it floors EVERY frame's own delta-time at 1/60s, even when far less
      real time actually passed. Above 60fps that means each frame advances the lerp by MORE than
      really elapsed, so it completes proportionally faster than requested the higher the
      framerate climbs (2x fast at 120fps, 4x at 240fps, ...) - a native engine quirk, not
      something fixable from here. These corrections are already meant to be tiny, frequent
      nudges (not the old once-a-second jumps that genuinely needed easing), so they don't need a
      lerp at all - switched to an instant `setTimeOfDay` snap, which sidesteps the native floor
      bug entirely since there's no lerp left for it to distort, while staying visually
      imperceptible as a "jump" given how small each one is. *(client only)*
    - **Second follow-up**: a large jump "forwards then stops" was reported, initially seeming
      noon-specific. Noon (`ToD=0`) genuinely is the point the raw ToD value wraps from
      just-under-1 back to just-over-0 in this codebase's own convention, and every drift/rollback
      comparison (this correction, and `interceptEnvState`'s own rollback check) compared native's
      `.time` against a target with a plain subtraction, which isn't wrap-aware - a real bug in its
      own right, fixed with a proper circular difference (`circularDiff`, shared by both
      comparisons) instead of a raw subtraction. *(client only)* **However**, follow-up testing
      (direct report: the jump got WORSE at higher framerate and disappeared at lower framerate,
      achieved by adding enough traffic to tank the framerate) showed the wraparound fix alone
      didn't explain what was actually being seen - a pure value-comparison bug can't depend on
      framerate. The real cause: the once-a-minute safety-net broadcast
      (`SAFETY_RESYNC_INTERVAL_SEC`) always carries a fresh `ToD`-at-a-new-epoch value, which reads
      as numerically "changed" from whatever epoch the client already had (even though it's the
      exact same continuously-advancing clock, just re-anchored) - triggering the big, *lerped*
      `forceToD` full resync once a minute for no real reason, and that lerp is subject to the
      exact same native high-framerate floor bug documented in `updateToD`'s own doc comment.
      Fixed by comparing PREDICTED CURRENT VALUES before and after applying a new epoch (via
      `circularDiff`, so the noon wrap isn't a problem here either), not the raw epoch-relative
      number - a routine safety-net re-anchor now correctly predicts nearly the same value and
      doesn't trigger the resync at all; a genuine change still does. *(client only)*
    - **Third follow-up, diagnostic only (not yet a fix)**: a video capture after all of the above
      (build 2470) was analyzed frame-by-frame (RMSE pixel diff between consecutive frames) and
      objectively confirmed a real, sudden jump still occurs at high framerate, with the paired
      low-framerate capture at the same moment showing no equivalent jump - so at least one more
      cause remains beyond everything fixed so far. Correlating the video's timestamp against a
      pair of captured BeamNG.logs from both players was attempted but proved unreliable (the
      generic `sendCache` push event fires for ~23 unrelated subsystems, and wall-clock-to-log
      correlation produced an unexplained, consistent offset) and was abandoned. Careful re-review
      of `retrieveCache`/`updateToD` didn't turn up a further obvious logic bug, so shipped
      temporary `[BJToDDebug3]` logging at all three places a correction can actually be issued
      (the `forceToD` decision in `retrieveCache`, the lerped `forceToD` resync itself, and the
      routine 200ms instant-correction branch, logging only when that last one's diff is
      anomalously large) to get definitive evidence from a fresh capture instead of continuing to
      guess. *(client only, temporary - remove once diagnosed, per this changelog's own
      diagnostic-then-remove precedent)*
    - Separately, an Agent-driven audit swept the rest of the codebase (client + server) for the
      same four bug classes uncovered above (shared native-table mutation, the native lerp floor
      bug, wraparound-unaware circular comparisons, and naive raw-value "did this change"
      triggers): no other confirmed or plausible instance of any of them was found. One latent
      (not currently triggered) fragility was noted for future reference: `vehicles.lua`'s
      `getFullConfig()` returns `vars`/`paints` fields that are live references into the native
      vehicle manager's own config rather than deep copies - harmless today since every current
      caller only reads or clones them, but would silently corrupt real vehicle state if a future
      caller ever mutated them in place.
    - **Fourth follow-up: a real, previously-undiscovered clock bug, found by reading the code
      after a fresh `[BJToDDebug3]` capture showed `forceToD` still firing every ~60s (the safety
      broadcast cadence) with a small but not-explained-by-anything-above diff, sign flipping
      between captures (+0.002050, then -0.001500) rather than growing one direction - not the
      signature of a rate or wraparound bug, more like an intermittent, bounded misread of "what
      time is it right now."** Root cause, in the client-only `GetCurrentTimeMillis()` utility
      (`Client/BJ/lua/lua.lua`, used everywhere on the client for millisecond-precision timing -
      12 files depend on it, including this ToD epoch anchor): it built its result from TWO
      separate, independent clock reads a few Lua instructions apart - `GetCurrentTime()`'s own
      whole-second reading, plus a *separate, later* `socket.gettime() % 1` call just for the
      fractional part. Whenever a real second boundary happened to fall between those two reads
      (rare per call, but this runs from every per-frame update path, so at high framerate it's
      called often enough to hit that narrow window occasionally), the two reads disagreed about
      which second it was, and the combined result came out wrong by up to roughly a second, in
      either direction - explaining both the sign-flipping and, via `updateToD`'s per-frame
      `currentToD()` call on the routine-correction path, why this got visibly worse at higher
      framerate (more calls per second = more chances to land in that narrow race window) and why
      it self-corrected a moment later (the very next frame reads the clock cleanly again). Fixed
      by deriving both the whole and fractional second from one single `socket.gettime()` call
      instead of two. *(client only)* **Not yet confirmed as the full explanation** - the
      `[BJToDDebug3]` diagnostics are being kept in for one more retest rather than removed, to
      confirm `forceToD` stops firing on these safety ticks (barring a genuine change) now that
      this is fixed.
    - **Fifth follow-up: the real, deterministic root cause, found after a direct follow-up report
      ("it looks like the diff only happens every 60 seconds exactly") ruled the fourth follow-up's
      client-side clock race out as the dominant explanation** - a rare per-call race wouldn't fire
      on literally every single safety tick without fail, which is what was actually happening.
      Root cause, server-side this time, in `collapseToD()`/`buildEnvPayload()`
      (`services/environment.lua`): both measured elapsed real time as the difference between two
      `GetCurrentTime()` readings, and that function only has WHOLE-SECOND resolution (`os.time()`).
      Subtracting two whole-second readings always throws away up to just under a second of the
      true elapsed time - not a rare race, a deterministic rounding loss on literally every single
      call, with an essentially-random sign/magnitude each time depending on exactly where in the
      current second each reading landed - exactly matching "every 60 seconds, without fail, flips
      sign." Fixed by backing the ToD epoch with a genuine sub-second-precision monotonic clock
      instead (`MP.CreateTimer()`, already wrapped by `utils/math.lua`'s own `math.timer()` but
      previously unused anywhere) - `GetCurrentTime()` remains in use only for the safety broadcast's
      own once-a-minute cadence check, which was never the problem (a 1-second-resolution "has ~60s
      passed" gate doesn't need sub-second accuracy; the ToD *value* math reading it twice and
      subtracting did). *(server only, needs deployment)* The fourth follow-up's client-side fix
      (`GetCurrentTimeMillis()`'s two-clock race) remains in place regardless - a real bug in its
      own right, independent of this one. `[BJToDDebug3]` diagnostics still in for one more retest.
    - **Sixth follow-up, confirmed live (direct report after the server fix above: drift is now
      negligible - "0.000003" on ticks that show anything at all - but "the shadows still jerk at
      high fps").** With actual drift ruled out, this is the same architectural tension raised
      earlier ("is that fixable without nuking the framerate") surfacing on its own now that
      everything masking it is fixed. Root cause: the routine playing-time correction was throttled
      to fire at most once every fixed 200ms, an explicit wall-clock wait rather than a drift-
      threshold one - so whenever native's flat rate drifted from the real target faster than the
      threshold needed 200ms to allow for, the correction still waited out the full window before
      applying whatever had accumulated, in one instant snap, however large that turned out to be.
      At high framerate many more frames render within that same fixed window, so the eye sees a
      long smooth run then one comparatively large snap - more perceptible the higher the
      framerate, exactly the report. Checking for drift is a cheap local computation (no native
      write unless a correction is actually due), so there's no real need to gate the check itself
      on a timer at all - removed the fixed 200ms throttle entirely; the check now runs every frame
      and corrects the moment the existing 0.0001 threshold is crossed, bounding every individual
      snap to close to that minimum instead of whatever a fixed window happened to accumulate. The
      only remaining timing gate is a brief exclusion window right after a `forceToD` lerp starts,
      so this doesn't fight that lerp mid-transition. *(client only)*
    - **Seventh follow-up, and the end of this saga: confirmed NOT a BeamJoy bug at all.** Direct
      report after the sixth follow-up: night sky confirmed smooth, but "shadows still jerk around
      noontime" - then, after being asked to check, direct confirmation that the exact same jerk
      reproduces in **vanilla BeamNG, with BeamJoy not involved at all**. A native engine rendering
      quirk (most likely a shadow-map/sun-angle numerical sensitivity near a near-vertical sun,
      structurally similar in spirit to the native lerp-floor quirk already documented above), out
      of scope for this mod to fix. All `[BJToDDebug3]` diagnostic logging (`retrieveCache`, the
      `forceToD` lerp branch, and the routine correction, including its near-noon logging added for
      this specific follow-up) has been removed now that every BJS-side question it was added to
      answer has a confirmed answer. *(client only)*
    *(client + server, server needs deployment: `services/environment.lua`)*
- **Real, confirmed bug, found immediately after the ToD saga above (direct report: "when skipping
  from noon to night, sometimes it breaks the lighting for both clients and it won't fix until you
  click sunrise or something and then go back to night" - confirmed via a solo-mode test to NOT
  reproduce without BJS, unlike the noon-shadow issue above).** Root cause, in
  `interceptEnvState`: the installed UI's own time-of-day quick-jump/preset buttons (confirmed by
  reading `TodControl.vue`'s `applyTodTimeToEngine`) call `setState({time, play: !!next.play})` -
  `play` stays whatever it already was, it never pauses first. `interceptEnvState` only ever
  forwarded a picked time to the server while paused, on the theory that a deliberate pick only
  makes sense then (see this session's earlier fix above) - so a preset click made WHILE PLAYING
  was silently dropped (never sent to the server at all), and then the rollback logic further down
  overwrote it back to the old synced time before it even reached native - explaining why the skip
  needed an unrelated second change (e.g. jumping to sunrise, then back to night) to "unstick": that
  second click is what finally got a value through. `play` was never actually the right signal for
  "is this deliberate" - whether the picked time is meaningfully different from the live
  `currentToD()` is, using the same ~0.0001 tolerance `updateToD`'s own routine correction already
  relies on to keep native accurately pinned, regardless of play state. Also fixes a second bug this
  one would otherwise have exposed: setting `M.data.ToD` here without also resetting
  `M.data.ToDEpochAtMs` left the new value anchored to a stale epoch, so `currentToD()` would have
  over-advanced it by however long that epoch had been sitting there the instant anything next read
  it - harmless for the pre-existing paused case (pausing already forces `dayNightCycle=false`,
  which makes `currentToD()` skip its epoch math entirely) but not for this newly-honored playing
  case. Both are now set together. *(client only)*
- **Real, confirmed bug (direct report: refuelling at one of the MAP'S OWN vanilla gas stations -
  as opposed to a BJS-placed one - filled the tank instantly, to full, with no camera hold, despite
  the refuel-amount/5s-hold/camera fixes earlier in this changelog).** Root cause: those fixes only
  ever run through `startProcess`, only ever reached via `stations.lua`'s own
  `onActivityAcceptGatherData` for BJS's own "bjEnergyStation" markers. A vanilla gas station is a
  completely separate native POI type contributed by the installed game's own
  `freeroam/gasStations.lua`, with its own independent `onActivityAcceptGatherData` calling its own
  `refuelCar` directly - confirmed by reading that file: unconditionally
  `setEnergyStorageEnergy(tank.name, tank.maxEnergy)`, synchronously, no hold/camera/tuning-awareness
  at all. Real maps ship with plenty of these and players naturally use whichever pump is nearest, so
  this was likely the MORE commonly hit path in practice, not an edge case. Fixed by overriding
  `extensions.freeroam_gasStations.refuelCar` itself (same pattern already used for
  `core_environment.setState`/`setTimeOfDay`) and routing it through the same `startProcess`/
  `applyRefuel` flow as a BJS-placed station - same 5s hold, same external camera, same
  `initialStoredEnergy`-aware fill amount, same toasts - preserving vanilla's own "any fuel type"
  station semantics (including electric) rather than falling back to BJS's own stations-only default
  fuel-type list. Falls back to vanilla's original instant behavior if BJS's station system is
  disabled server-side or a hold is already in progress, so a refuel attempt is never just silently
  dropped.
  - **Follow-up, confirmed live (direct report: "nothing changed" after the above shipped).** Root
    cause: `onInit` fires once at MOD load, before any level is loaded - `core_environment` (what
    the hook approach was modeled on) is a core extension always present from the main menu, but
    `freeroam_gasStations` is a FREEROAM GAMEPLAY extension that likely doesn't exist yet at that
    point, so the hook attempt silently found nothing there to hook and gave up for good. This
    file already has to handle exactly this for another native extension
    (`gameplay_playmodeMarkers`, checked fresh every frame in `onUpdate` rather than assumed
    present from `onInit`) - applied the same fix here: retries every frame from `onUpdate` (a
    cheap no-op once actually hooked) instead of only ever trying once, too early.
  - **Second follow-up, in progress (direct report: "same issue" persists even after the retry
    fix, plus a captured log showing native's own `gameplay_achievement.unlockAchievement
    ("VEHICLE_REFUELLED")` firing right after the refuel click - a call that only exists inside
    vanilla's OWN unmodified `refuelCar`, proving that function is still what's actually running,
    hook or no hook).** That log predates this round's diagnostics, so it can't yet show *why* the
    install itself isn't taking. Added `[BJRefuelDebug]` logging at every relevant point: a
    throttled line showing whether `freeroam_gasStations`/its `refuelCar` field ever actually
    appears at all while unhooked, a one-shot line the instant the hook succeeds, an entry log in
    `interceptRefuelCar` itself (proves the hook fired at all, and logs every individual fallback
    condition), and an entry log in `applyRefuel`/`startProcess`. *(client only, temporary - remove
    once diagnosed)*
  - **Third follow-up: found the real root cause via that diagnostic build's own log, plus a
    control test (direct report: adding a NEW BJS-placed station worked correctly - 5s hold,
    camera, tuned amount - proving `startProcess`/`applyRefuel` themselves were never broken; the
    same vanilla station retested right after still showed the original instant-fill behavior).
    The captured log confirmed neither of `tryHookGasStations`' own diagnostic lines - not even the
    throttled "not yet installed" one - had fired even once across an entire ~160s session, despite
    the previous follow-up moving the retry into `onUpdate`, called every frame... except nothing
    actually calls `onUpdate`. Confirmed by reading `main.lua` directly: it only ever dispatches
    `onBJClientReady` and `onSlowUpdate` via `extensions.hook(...)`; `onUpdate` isn't one of the
    installed game's own generically-auto-dispatched extension hook names either (confirmed by
    reading its own `lua/common/extensions.lua`), and nothing else in the client calls it by name -
    this whole file's own `onUpdate` (the pre-existing marker-radius touch-up included, not just
    this new addition) has apparently never actually run. Moved the retry to `pollFuelStatus`
    instead, which this file already relies on `onSlowUpdate` to actually dispatch (`M.onSlowUpdate
    = pollFuelStatus`, confirmed real via `applyRefuel`'s own diagnostic firing correctly earlier in
    this same investigation) - still cheap, and its ~250ms cadence is plenty fine-grained for this.
    *(client only, temporary diagnostics still in - remove once confirmed fixed)*
  - **Fourth follow-up, in progress**: direct pushback ("onupdate is dead code?" / "onUpdate isn't
    ticking?") correctly caught that the previous follow-up's blanket claim didn't hold up -
    `environment.lua`'s own `onUpdate` demonstrably DOES tick every frame (this whole session's ToD
    work depended on it), which the "nothing dispatches onUpdate" framing directly contradicted.
    That framing overreached: not finding an explicit Lua-level dispatch call doesn't prove one
    doesn't exist (it's very likely a native, per-frame engine call into every loaded GE extension,
    invisible to grepping Lua source) - it just meant this file's own onUpdate specifically wasn't
    observed ticking, which is a narrower, still-unconfirmed claim. Added a direct, unconditional,
    throttled diagnostic at the very top of `onUpdate` itself (not gated behind anything else) to
    settle whether it ticks here at all, one way or the other, instead of continuing to reason about
    it indirectly. Confirmed live: it ticks reliably, every ~2s as throttled, right through an
    actual refuel attempt - the "dead code" claim was simply wrong.
  - **Fifth follow-up, in progress**: that same capture, spanning an actual refuel click, showed
    `onUpdate` ticking throughout but NEITHER `tryHookGasStations`' own diagnostic line (unconditional
    at the top of `pollFuelStatus`) NOR anything from `interceptRefuelCar`/`startProcess`/
    `applyRefuel` - despite the third follow-up's fix specifically moving the retry to
    `pollFuelStatus`/`onSlowUpdate` on the (incorrect, in hindsight) assumption that `onSlowUpdate`
    dispatch was already confirmed via `applyRefuel`'s own diagnostic. That assumption doesn't
    actually hold up: `applyRefuel` runs off `startProcess`'s own `async.delayTask` timer, not
    `onSlowUpdate` at all - so `onSlowUpdate` dispatch for this extension was never actually
    verified, the same kind of gap the `onUpdate` claim just turned out to have. Added the identical
    direct, unconditional, throttled diagnostic to `pollFuelStatus` itself instead of assuming
    either way again. Confirmed live: `onSlowUpdate` genuinely dispatches here too, reliably,
    including right through an actual refuel click - yet STILL neither of `tryHookGasStations`' own
    lines showed up in that capture.
  - **Sixth follow-up: the actual root cause.** With both dispatch mechanisms now directly confirmed
    working, the only way for `tryHookGasStations` (provably called every ~250ms) to produce
    NEITHER of its two possible log lines is if `baseRefuelCar` was already truthy - the one-shot
    "already hooked, never check again" guard silently returning early every time - meaning a hook
    attempt HAD succeeded at some earlier, unlogged point. Yet the vanilla achievement still fired
    instantly on the actual click, with no `interceptRefuelCar` output anywhere near it. The only
    way both facts hold together: the hook succeeded onto a `freeroam_gasStations` table that was
    live AT THE TIME, but the installed game later replaced it with a fresh, unhooked one (a level
    transition or reconnect reloading that extension) - and the one-shot guard had no way to notice
    its hook was no longer the active one. Fixed by never treating a past success as permanent:
    every ~250ms tick now checks whether the CURRENTLY installed `refuelCar` is still actually this
    file's own interceptor, and (re)installs it if not - self-healing against any number of future
    reloads. Also removed the (now redundant) `onUpdate`/`onSlowUpdate` tick diagnostics, since both
    are conclusively confirmed dispatched.
  - **Confirmed fixed, live.** All `[BJRefuelDebug]` diagnostic logging (`applyRefuel`,
    `startProcess`, `interceptRefuelCar`, `tryHookGasStations`, and the `onUpdate`/`onSlowUpdate`
    tick checks) has been removed now that every question it was added to answer has a confirmed
    answer.
  - **Seventh follow-up: NOT actually a bug, confirmed via the `[BJRefuelDebug2]` capture itself -
    the fuel-type filtering was working correctly all along.** The capture: a gasoline vehicle at a
    real electric-only vanilla charger, `allowed={electricEnergy}`, tank `energyType=gasoline`,
    `allowedMatch=false` - exactly as it should behave, just a mismatched vehicle/station pair, the
    same class of confusion as the original "gas vehicle refuelled at an electric charger" report
    (which - now confirmed - was never real either). One genuine, unrelated bug caught while reading
    that log though: `interceptRefuelCar` read `gasStation.name`, but `gasStation` there is the
    installed game's own ACTIVITY-ITEM shape, whose name field actually lives one level down at
    `gasStation.facility.name` - always nil as written. Fixed (harmless today, nothing currently
    displays it mid-refuel, but wrong regardless). `[BJRefuelDebug2]` removed now that the filtering
    itself is confirmed correct.
  - **Eighth follow-up: a real UX bug the capture above surfaced, direct report** ("it says its
    refuelling while changing the camera and then saying tank is already full while not filling the
    tank at all - it should just reject all that and say wrong fuel type"). Confirmed: a vehicle
    with NO compatible tank for a station's fuel type still got the full freeze/camera/"Refuelling…"
    hold every time, only to be told "Tanks already full" at the very end - technically true
    (nothing was filled) but a misleading reason for it, on top of a wasted multi-second hold for
    something knowable upfront. Added `startRefuelProcess`: checks for at least one tank compatible
    with the station's own types BEFORE starting the hold at all (one extra `core_vehicleBridge`
    lookup, same primitive `applyRefuel` already uses) - rejects immediately with a new, accurate
    "wrong fuel type" toast if there's no compatible tank, and only ever starts the real hold once
    success is already confirmed. Wired into both the vanilla-station hook and this file's own
    BJS-station activity prompt (repair is untouched - it has no fuel-type concept at all).
  *(client only)*
- **Bundled default freeroam content audit (direct request), following straight from the vanilla
  gas station work above.** Went through every bundled `_stations.json`/`_garages.json` file
  (`Server/BeamJoyServer/bundledContent/activities/`) and cross-referenced each entry's position
  against the real vanilla facility positions extracted from each map's own level data, since a
  BJS-placed station/garage sitting at the same physical spot as a real one is just a confusing
  duplicate marker.
  - Removed 34 conflicting bundled gas stations across `west_coast_usa` (all 20, file now empty -
    17 from the initial position-matching pass, plus a final "Tyrannos" + two "KEVee" entries
    confirmed - direct report - to actually be the real `apex_commercial`/`apex_commercial_KEVee`
    pair, just mislabeled and positioned slightly off, which the automated pass alone hadn't
    caught), `italy` (15), `hirochi_raceway` (1), `johnson_valley` (1, also now empty), `utah` (2),
    and `automation_test_track` (1). Left alone every entry with no real vanilla equivalent at all
    (e.g. Hirochi's "Charg.IN", Utah's "Airport", Automation Test Track's two Kurupae Aero Club
    pumps) - those are genuine custom additions, not conflicts.
  - Garages: initially removed West Coast USA's "Belasco City Garage" (6.2m from the real
    `servicestationGarage`) on the same reasoning - then reverted, per direct correction: vanilla's
    own `garage` facility opens BeamNG's Garage Mode, which isn't usable in BeamMP at all, so there
    was never an actual conflict there to begin with. Restored with its exact original position/
    radius. No other map's bundled garages needed any change - none of the other five even define a
    vanilla `garages` facility type on their own map.
  - **Important caveat, independent of any of the above:** `dao/bundled.lua`'s seeding is ledger-
    gated per (map, type, name) and only ever adds, never removes or updates - a server that already
    seeded a now-removed conflicting station still has it in its own live data, unaffected by this
    change. This only stops it seeding on brand-new installs going forward; an existing server needs
    that entry deleted by hand via the in-game station/garage editor.
  - **One-time migration, added separately (direct request): corrects two "derby" races that were
    fixed in the bundled content after some servers had already seeded the older version** -
    `placementMode: "random"` added to all three bundled derby races' defaults, plus a gate-geometry
    correction (distance 945->947, three gate positions/widths adjusted) to "The Big 8" specifically,
    landed in a past release but never reached a server that seeded before that release, for the
    exact same "seed once, never touch again" reason as the caveat above. Unlike the bundled-content
    audit above, this one **actively patches existing live data** - but only when a race still
    exactly matches the original, pre-fix values field-for-field; if an admin has since edited that
    same race themselves, their edit is left completely untouched and the race is simply marked
    handled rather than retried. One-time and self-tracking, the same ledger mechanism `dao_bundled`
    already uses for seeding, so it can never re-apply. *(server only, needs deployment)*
- **Real, confirmed bug (direct report): the Race/Hunter/Infected lobby's "Starting in Xs" countdown
  showed a wildly inconsistent number instead of a real, always-the-same wait** - a live-tested
  capture showed the ACTUAL wait before a round started was consistently correct (~10-11.5s across
  four separate races), but the displayed countdown ranged from the full duration down to 0/instant
  depending purely on how long players took to ready up. Root cause: `gridReadySecondsLeft` was a
  floor measured from when the LOBBY was CREATED, not from when everyone actually finished readying
  up - the client only shows "Starting in Xs" once everyone's ready, so what a player saw was
  "however much of that floor happened to be left over" at that moment, not a fresh countdown.
  Re-anchored to the moment every participant is actually ready (`session.allReadyAt`, cleared again
  the instant that's no longer true - someone leaves unready, joins unready, un-readies via a
  vehicle change) in `raceGrid.lua`/`hunterGrid.lua`/`infectedGrid.lua` alike, so it's now a real,
  consistent `gridReadyTimeout`-second wait starting from ready-up every time, matching what
  "Starting in Xs" actually implies. *(server only, needs deployment)*
- **Real, confirmed bug (direct report): Hunter's round-start spawn queue still sometimes needed a
  manual click of BeamMP's own "spawn queue" button.** Shipped with temporary `[BJQueueDebug]`
  logging to catch a real repro (see this changelog's own diagnostic-then-remove precedent) - a
  captured BeamNG.log confirmed the fix actually works as designed (a queued participant spawn gets
  auto-applied ~1s after being queued, with no click needed); the diagnostic logging has been
  removed now that it's confirmed. **Same gap found and fixed in Race and Infected**, which had
  none of this spawn-queue handling at all (confirmed via a separate captured log: another
  player's vehicle spawn sat in BeamMP's native queue mid-race with nothing to auto-apply it) -
  ported the identical force-`enableSpawnQueue`-on / auto-flush-every-second / restore-on-teardown
  flow from `hunterRunner.lua` to `raceRunner.lua` and `infectedRunner.lua`. *(client only)*
- **Real, confirmed bug: no chat message ever appeared on a BJS server, including the player's own
  plain messages with no command involved.** BJS's server-side chat handling intercepts every
  message for its own crash-workaround relay (see `services/chat.lua`'s own header comment) instead
  of letting BeamMP's native chat broadcast fire, so every message's display depended entirely on a
  client-side bridge (`ui/.../override/chat.js`) that called a specific BeamMP chat UI app's own
  global `addMessage` function directly. BeamMP now ships a second, newer Vue-based chat app
  ("BeamMP Chat 2") alongside the classic one, and only the classic app exposes that global - Chat2
  is fully self-contained, so the bridge silently failed whenever Chat2 was the active app, or the
  classic one wasn't mounted at all. Replaced with `guihooks.trigger("onBeamMPChatMessage", {id,
  message})` - the exact call BeamMP's own native chat messages trigger, confirmed by reading its
  own `UI.lua` - which both chat apps listen for directly, with no dependency on which is currently
  mounted; the old app-specific bridge (`override/chat.js`, and the now-unused `bjChat` Angular
  service injection in `beamjoy.js`) was removed entirely. *(client only)*
- **Real, confirmed bug: typing a multi-digit value into ANY `bj-slider`'s number-entry mode could
  silently land on a completely different, unintended value** - reported for Hunter's reveal
  distance (typing "1000" ended up as "50"), but the bug lived in the shared `cmps/slider`
  component, so it affected every slider in the app that had one. Root cause: rounding/clamping to
  the slider's configured `step`/`min`/`max` ran on every single keystroke, not just once typing
  was actually finished - so typing "1" alone would immediately get rounded/clamped and written
  back into the field mid-edit, meaning the next keystroke landed on top of an already-mutated
  number instead of extending what was actually being typed. Depending on the exact digit
  sequence and step size, this could compound into a final value nothing like what was entered.
  Rounding/clamping in number mode is now deferred until the field is actually left (blur, Enter,
  or toggling back to slider mode) instead of running on every keystroke; the field holds the raw
  typed text untouched the whole time it's being edited.
- **Real, confirmed bug: the bus destination sign didn't apply when starting a line required
  picking a bus first** (only worked when already in one). The sign command was sent the instant
  the freshly-picked vehicle was detected as a bus, which can be before that brand new vehicle's
  own vlua VM (and its "bus" controller specifically) has actually finished initializing -
  silently dropping the command. Now polls the vehicle's own native `isReady()` (the same signal
  the engine's own vehicle-spawn helper waits on) before sending it, instead of assuming the
  vehicle is ready the instant it's detected.
- **Real, confirmed bug: the welcome screen sometimes showed twice on join.** `communications/
  ui.lua`'s `onBJClientReady` calls the native `reloadUI()` global 1s after every connection - a
  full CEF UI reload mid-connect (a player's own `BeamNG.log` shows this as "In-game reload
  detected, holding UI boot until all preloading is done," plus a stray failed/retried "play" route
  transition around the same moment). That tears down and re-executes the entire Angular app from
  scratch, including `beamjoy-store.js`'s own one-time "BJReady" bootstrap - cache init, window
  init, and the welcome-screen scheduling all ran a second time, with nothing on the GE-Lua side to
  tell a replayed "BJReady" apart from the real first one. Whether this was visibly a *double*
  welcome screen (vs. just a slower/janklier connect) depended on timing, matching the "sometimes."
  - **First fix attempt removed the `reloadUI()` call outright, reasoning it was dead weight left
    over from the unrelated stale-UI-cache investigation (1.8.22) that had already proven
    `reloadUI()` doesn't bypass CEF's module cache.** That reasoning was wrong in a way live
    testing caught immediately: **removing it broke the entire mod UI on connect** (config menu,
    main HUD, login screen, and welcome screen all failed to show at all - only a manual UI reload
    recovered it), confirming this call is genuinely load-bearing for the mod's own UI actually
    mounting on a fresh connect (plausibly: BeamMP's own resource sync delivers this mod's
    `ui/modModules/...` files into the CEF context after the page has already started loading, and
    nothing runs them without a reload to pick them up) - whatever its original purpose, dropping
    it wasn't safe. Reverted; `reloadUI()` is back, unconditionally.
  - **Real fix**: a new `M.introPanelShown` flag, reset only on server leave. Since this GE-Lua
    module keeps running continuously through the reload (only the JS/Angular side gets torn down
    and rebuilt), a flag here correctly survives across a replayed "BJReady" and guards the welcome-
    screen scheduling specifically to fire once per real server connection, not once per reload-
    triggered re-bootstrap - without touching the reload itself, or anything else `proceedAfterLogin`
    does that genuinely needs to re-run after one (window init, cache init).
  *(client only, no server changes)*
- **Real, confirmed bug: the Settings tab's "About" section neither showed a working version nor
  opened a browser for its GitHub link.** Both were plain `<a href>`/Angular bindings, and CEF's
  `local://` UI scheme has nothing for a plain anchor navigation to hand off to an external browser
  with - the link never worked, full stop. Removed from Settings entirely, per direct request. The
  version display and GitHub link both already existed correctly in the ImGui top menu bar's own
  "About" dropdown (`imgui/menu.lua`) - added a "Copy GitHub link" action there instead of an
  unusable open-in-browser one, via `ui_imgui.SetClipboardText` (the same call the installed game's
  own asset browser "Copy path" actions use), with a confirmation toast. *(client only)*
- **Real, confirmed bug: refuelling at an energy station always filled every tank to its raw
  capacity, ignoring a smaller amount the vehicle's own BeamNG tuning menu configured it to start
  with.** Some vehicles (citybus confirmed by reading its own jbeam) expose a "Fuel Volume"-style
  tunable variable under the vehicle's own Config > Chassis tuning, distinct from the tank's raw
  capacity (jbeam `startingFuelCapacity` vs. `fuelCapacity`) - a player who deliberately tuned a
  partial load got it silently topped back up to full on every refuel. Fixed by refuelling back to
  what the tank actually started with instead - captured once per vehicle instance, the moment
  it's ready and before the player's ever touched it, so it needs no knowledge of the tuning
  variable's own name (different per vehicle/mod, same reasoning as the strict-bus-stops door
  detection elsewhere in this changelog). Falls back to the tank's own raw capacity only in the
  narrow window before that one-time snapshot has resolved. *(client only)*
  - **Real, confirmed follow-up bug: the refuelled amount still didn't match the tuning menu.** The
    one-time snapshot above captured `currentEnergy` via an async engine round-trip whose actual
    reply can land a noticeable delay after the vehicle spawns (the registration job that resolves
    it polls in .01-.25s steps waiting for BeamMP/owner data) - if the engine was running and
    burning fuel during that window, the snapshot ended up lower than the true tuned starting
    amount, so refuelling filled back to less than what the tuning menu actually set. Fixed by
    reading each tank's own `initialStoredEnergy` instead: a vehicle-side field written once at
    tank init from the tuned starting-capacity variable and never touched by consumption afterward,
    so it's correct no matter how late the callback lands. The engine's own vehicle-bridge lookup
    doesn't expose that field, so this goes straight to vehicle-side Lua and reports back through
    `obj:queueGameEngineLua`, the same callback primitive the engine's own vehicle-side modules use
    for this exact purpose. *(client only)*

### Added
- **Bus displays now work for everyone, not just the driver, and the interior next-stop screen is
  now driven too.** Previously the destination sign was set via a plain GE `queueLuaCommand` on the
  driver's own local copy of their vehicle - invisible to anyone else, since BeamMP doesn't sync
  arbitrary vehicle-controller state on its own (confirmed by reading `vehicles/citybus/lua/
  controller/bus.lua` directly: the sign is an HTML-rendered texture, not part of the `electrics`
  table BeamMP does sync). There IS an open, unmerged upstream BeamMP PR for this
  (BeamMP/BeamMP#884, a generic "synced controller" mechanism) - not depended on, since it'd only
  work for servers running that specific fork. Built as a BJS-side relay instead:
  - New server module `services/busRuns.lua` (deliberately separate from `services/busLines.lua`,
    which only ever owns the static line *definitions* - mirrors the hunter.lua/hunterGrid.lua
    static-vs-live split) tracks which player is driving which line, and how far along, purely as a
    relay - broadcasts on start/advance/stop, and hands a snapshot to anyone who (re)joins.
  - The interior next-stop/route screen (a second, separate physical display, confirmed from the
    same vehicle source) is now driven too, via the vehicle's own `bus_setLineInfo`/
    `bus_onDepartedStop` events - both the destination sign AND this screen matter for a
    **passenger**, not just a bystander (BeamMP does support riding along in someone else's
    vehicle). Every other `bus_*` gameplay event this controller defines was checked against the
    real source and confirmed to have no display/UI output at all - nothing else is relayed.
  - Every receiving client mirrors the same two calls onto its own local copy of that player's
    vehicle, whether that vehicle is already loaded or registers later (a join-time catch-up, or a
    mid-run vehicle swap). *(client + server, server needs deployment: `services/busRuns.lua`,
    `BeamJoyServer.lua`)*
- **Real, confirmed bug (found from a bystander's own `BeamNG.log`, not the driver's): a bystander's
  copy of a remote bus's interior next-stop screen re-flickered through the entire route history on
  every single stop the driver passed**, instead of taking one clean step forward. The remote-mirror
  path always did a full `bus_setLineInfo` reset + replayed every already-passed stop from scratch
  on every relayed update, even a routine one-stop advance - each replayed step rendered its own
  intermediate frame on the physical screen, visible as a flicker. Now tracks what's actually been
  applied to each remote vehicle so a routine +1 advance sends a single incremental
  `bus_onDepartedStop`, the same lightweight step the driver's own client already used; a full
  reset+catch-up only happens for a genuinely new run, a different line, a different vehicle
  instance, or a jump/rewind. *(client only)*
- **Real, confirmed vanilla BeamNG bug (reproduced on a genuine native scripted bus route too, not
  just a BJS one - confirmed unrelated to our own sync): the citybus interior next-stop screen's
  "Next Stop" footer silently never appears once a real, multi-stop route is active**, even though
  the underlying computed value is correct (confirmed via temporary instrumentation logging added to
  a diagnostic copy of the file, since removed - the JS itself was never the problem). Root cause:
  the stock `citybusStopDisplay.css` never sets an explicit height anywhere in the html/body/
  controller-root chain, which made the footer's `position: absolute; bottom: 0px` behave
  inconsistently depending on how much content was above it - it happened to work with an empty stop
  list (the "off duty" reset state) and silently landed off-screen with a real one. Fixed with a
  CSS-only BJS-side override of `citybusStopDisplay.css` (same relative path as the stock file, so
  BeamNG's own mod loading takes ours instead) that flows the footer normally right after the stop
  list instead of relying on that ambiguous positioning - not bottom-anchored, per direct request.
  The new `busLine` overlay app (see Added, below) is an *additional*, opt-in HUD panel for the new
  stop-request light, not a replacement for this screen - most players never enable it, so the
  interior dashboard fix stays in place regardless. *(client only, overrides a stock BeamNG vehicle
  file - worth re-checking after future BeamNG updates in case the base file changes)*
- **Optional "strict bus stops" mode**: a new Freeroam config toggle (`StrictBusStops`, off by
  default, in Config > General > Freeroam) makes a BJS bus-line stop also require the bus's own
  doors to be open, and kneeling active on any bus that supports it, before it counts as arrived -
  instead of proximity alone, closer to how a real, vanilla scripted bus stop behaves. GE-Lua has no
  synchronous way to read a vehicle's own VE-side electrics, so this polls it explicitly each tick
  while the toggle is on: a small VE-side snippet reads them fresh and calls back into GE, the same
  "call back into GE" pattern `bus.lua`'s own `geCallback` already uses.
  - **Real, confirmed bug (direct report, a stock md_series school bus): the door check never
    passed even with the doors visibly open.** Originally checked one fixed field
    (`electrics.values.dooropen`), which only citybus's own "bus" controller actually computes - the
    school/prison/derby bus configs register their door controller under a different name
    (`"doorsF"`) and never populate that field at all. First fix attempt generalized this to scan
    every `electrics.values` key for a case-insensitive "door"+"open" match instead of one fixed
    name - **this still didn't fix the school bus** (direct re-report after testing). Root cause,
    found by reading the installed game's own `controller/pneumatics/actuators.lua`: the school
    bus's door input (`"toggle_doors"`) flips that controller's *internal* `valveState` directly and
    never writes to `electrics.values` at all - the electrics key it optionally reads
    (`frontDoorOpenValve`) is only for an external override that ordinary keyboard play never uses,
    so it sits unused/nil forever and no `electrics.values` scan, however generic, could ever have
    found real data there. Fixed properly this time: when the `electrics.values` scan finds nothing
    (citybus is unaffected and still takes that fast path), a fallback reads the controller's real
    internal state directly - `debug.getupvalue` on one of its own public functions to reach its
    private beam-group table (the same introspection technique the installed game's own
    `powertrain.lua` uses on itself), for every `"pneumatics/actuators"` controller whose own
    instance name mentions "door" - then checks each beam group whose name mentions "open" for
    `valveState > 0`, the exact value that controller's own door-toggle function sets. No exact
    controller or group name hardcoded either way, so this still isn't tied to citybus or this one
    other stock platform specifically.
  - **Real, confirmed follow-up bug (direct report): the above worked for the first stop, then
    stopped requiring the doors at all for every stop after.** Checking the "open" group's
    `valveState > 0` in isolation was the problem: `toggleBeamGroupValveState` only ever flips a
    group between -1/1 with no auto-revert, and this school bus's own door uses two SEPARATELY
    toggled groups (an "open" one and a "close" one, its own two-line pneumatic setup) - closing
    the door again toggles the *close* group, not the open one back to some "closed" sign. So the
    open group's own sign, once ever toggled, doesn't reliably mean anything on its own afterward.
    Fixed by comparing the two paired groups directly instead of reading one in isolation -
    whichever was toggled more recently/dominantly wins, which is correct regardless of which
    absolute sign this particular valve pair happens to use for "open". A single-group door (no
    distinct close group at all) has no pairing to compare against, so still falls back to that one
    group's own sign, unchanged from before.
  - **Direct re-report: the same symptom persisted even after that fix.** Two guesses in a row at
    this exact mechanism (electrics.values contents, then valveState sign semantics) had both
    turned out wrong once actually tested live, so build 2450 shipped a temporary diagnostic
    instead of a third guess (same precedent as the 1.8.21 entry above): `onBJBusStopElectrics`
    logging the RAW state to `BeamNG.log` under `[BJDoorDebug]` every poll.
  - **Root cause confirmed from that capture, not guessed.** `electrics.doorsF_state` - a clean
    0/1 flag, correlating perfectly with the real door state through the entire captured log - was
    correct the *entire time*. The bug was the fuzzy "door"+"open" scan itself matching the WRONG
    key: `doorsF_frontDoorsOpen_pressure_avg` also contains both substrings, and it's continuous
    pressure telemetry, not a boolean flag - after the door is first opened, residual pressure in
    that line lingers at tiny-but-nonzero values (0.39, 1.94, ...) for a very long time rather than
    ever cleanly settling back to exactly 0, and the old `nv>0` check treated any of that residue
    as "still open," permanently, from the first open onward - exactly matching "worked once, then
    never required it again." Fixed by trying three tiers in order, each only attempted if the
    previous one found nothing: (1) any key containing "door" and ending "_state" (a clean flag) ;
    (2) the original fuzzy "door"+"open" scan, now excluding any key that also contains "pressure"
    (continuous telemetry can't safely answer a boolean "is it open" question on any vehicle) ;
    (3) the `debug.getupvalue`/`valveState` controller introspection from the previous build, kept
    as a last resort. **Confirmed working live across multiple stops** (direct report); the
    `[BJDoorDebug]` diagnostic logging from build 2450 has been removed now that it's done its job.
  - **Bus HUD now tells you what strict mode is actually waiting on.** Previously the "Approaching
    stop, hold here" message only ever appeared once kneeling AND the doors were both already
    satisfied - a driver sitting in a stop's radius with the doors still shut got no indication
    anything was expected of them at all. Now, while in range but not yet arrived, the HUD shows a
    distinct amber hint for exactly what's still missing ("kneel the bus" / "open the doors" /
    both), switching to the existing green "hold here" message once satisfied.
  *(client + server, server needs deployment: `services/config.lua`)*
- **"Preserve fuel on reset" (from old BeamJoy)**: a new Freeroam config toggle
  (`PreserveFuelOnReset`, off by default, in Config > General > Freeroam). Native BeamNG vehicle
  reset (Ctrl+R "Recover Vehicle") always refills every energy storage back to spawn state -
  confirmed by reading the installed game's own `lua/vehicle/main.lua`: `onVehicleReset` (a genuine
  engine-invoked callback, fired uniformly for every reset type) calls `energyStorage.reset()`
  unconditionally, with no vanilla setting to stop it. Took three attempts to get right:
  - **First version tried to work around this from the outside**: keep a rolling snapshot of the
    vehicle's own energy storages (polled every slow-update tick) and reapply it via
    `setEnergyStorageEnergy` the instant `onVehicleResetted` fired. **Two real, confirmed bugs from
    direct reports**: (1) resetting fast enough could race past the restore and win, since there
    was always a window between the native refill and the catch-up call ; (2) changing the
    vehicle's fuel via BeamNG's own tuning/config menu, then resetting, silently reverted it back
    to the stale cached snapshot.
  - **Second version tried skipping `energyStorage.reset()` entirely** (stubbing it to a no-op
    around the call to the real, original `onVehicleReset`) instead of fighting it after the fact.
    **Two more real, confirmed bugs from direct reports**: (1) setting the vehicle on fire (to
    deliberately burn fuel) kept draining fuel forever after a reset, even once the fire itself was
    out - `energyStorage.reset()` also clears each tank's own "damaged/leaking" flag
    (`damageTracker.setDamage("energyStorage", name, false)`, confirmed by reading the installed
    game's own source) as a side effect, and skipping the whole function skipped that too. (2)
    tuning a smaller starting fuel amount, then resetting, left the vehicle acting as if it had NO
    fuel despite the tank showing some - the same function's second half re-registers every
    powertrain device with its own energy storage after `powertrain.reset()` runs, and skipping it
    silently severed that connection.
  - **Fixed a third time, correctly**: let the real, unmodified `onVehicleReset` run in full (so
    damage flags clear and powertrain devices re-register exactly like vanilla), and only overwrite
    the resulting fuel amount afterward - synchronously, in the same Lua call, directly on each
    storage's own `storedEnergy` field (the same one-line assignment `setEnergyStorageEnergy`'s own
    action handler uses, just without that action's own round-trip). Snapshotting immediately
    before the real reset and restoring immediately after, both within one synchronous call, closes
    the race window entirely and never goes stale, since the snapshot is always taken fresh at the
    moment of *that* reset. The (idempotent) install and the live flag value are still re-sent
    together every slow-update tick, not just once at spawn, so a reset type that reconstructs the
    vehicle's own VE environment from scratch (plausible for a full reload) self-heals instead of
    silently losing the override.
  - **A "preserve damage on reset" companion toggle was also attempted and has been removed**
    (direct report: "doesn't even work"). This one turned out to be structural, not a bug to
    iterate on: damage repair on reset happens at the native physics/engine level (actual node
    position restoration), not through any Lua-side function this mod can intercept -
    `damageTracker.reset()`/`beamstate.reset()` (the only Lua-side hooks available) are just
    bookkeeping for the damage tracker's own UI/scoring records, not the repair mechanism itself.
    Skipping them left the vehicle physically repaired anyway while the damage tracker's own
    records went stale/wrong - worse than doing nothing. No further attempt planned.
  *(client + server, server needs deployment: `services/config.lua`)*
- **Low-fuel HUD button (from old BeamJoy)**: a single gas-pump button next to the Start Vote
  button on the main BJS panel, shown once the current vehicle's own fuel/energy runs low (≤15%) -
  `stations.lua` already polls the vehicle's own energy storages for the Refuel/Repair flow, this
  reuses the same `core_vehicleBridge` calls on a slow-update timer instead of only on demand at a
  station. Green while there's still some left - click sets a real, native GPS route
  (`core_groundMarkers.setPath`, the exact call the big map's own "navigate here" uses) to the
  nearest station carrying the vehicle's currently-low energy type. Considers BOTH BJS's own
  custom-placed stations AND the map's own vanilla gas stations (`freeroam_facilities`/
  `freeroam_gasStations`, the same native modules driving the map's own drive-up prompt), not just
  one or the other. Turns red once actually empty (≤2%) - click instead does a free "emergency
  refuel": a genuine emergency measure, not a substitute for driving to a station, so it only tops
  the affected tank(s) up to 15% (enough to reach a station, not a free full fill), is cooldown-
  gated per vehicle instance so it can't be spammed, and - per direct request - holds the vehicle
  in place for 10 seconds through the same freeze-and-hold flow a real station refuel already
  uses. Hidden whenever stations themselves are (an active Race/Hunter/Infected round without
  `allowStations`), matching every other station-related feature. *(client only)*
  - Originally shipped as two separate buttons on the minimal `windows/hud` overlay (one a
    waypoint icon, one a labelled "Emergency Refuel" button) - moved and merged into the one
    button described above per direct follow-up request, since that overlay isn't what "the
    BeamJoy HUD panel" meant.
  - **The cooldown is now host-configurable** (`EmergencyRefuelCooldown`, seconds, default 300 -
    matching the original hardcoded 5 minutes - next to "Preserve fuel on reset" in Config >
    General > Freeroam), per direct request, instead of a fixed constant. *(server needs
    deployment: `services/config.lua`)* Its slider is now hidden until "Preserve fuel on reset"
    itself is ticked, per direct request, matching the existing hide-until-relevant pattern
    already used for the respawn-ghost-timeout slider elsewhere on the same tab. *(client only)*
  - **The hold now switches to the external camera** while refuelling, per direct request - the
    same one-time, not-locked "set camera, restore only if the player never manually switched
    away themselves" pattern `raceRunner.lua`'s own countdown camera already uses, so a genuine
    manual camera change during the hold isn't fought or overridden back.
  - **Follow-up per direct request: a real station refuel/repair now gets the same external-camera
    hold, not just the emergency one.** The freeze-and-hold flow both share was already ~5 seconds
    by default (`RefuelDuration`/`RepairDuration`), so this only adds the camera switch - moved out
    of the emergency-only code path and into `startProcess`/`endProcess` themselves so every kind
    (refuel, repair, emergency) gets it uniformly. *(client only)*

## [1.10.4] - 2026-09-15

Client build 2429, server build 2339. Unicycle desync fix (+ upstream BeamMP PR) and several Hunter
mode changes.

### Fixed
- **Real, confirmed bug: a remote player's unicycle (walking) position could desync for over a
  minute after leaving a vehicle**, landing wildly off from where every other client actually sees
  them. Root cause is in BeamMP itself: position packets are delivered through an engine mailbox
  keyed by the vehicle's server-assigned id; when that id gets reused for a new vehicle (e.g.
  spawning a fresh unicycle right after the old one is destroyed), the mailbox can still hold the
  OLD vehicle's last packet, which the new vehicle's position code reads as valid on arrival -
  teleporting to a stale location and adopting its old timestamp, which then makes every real
  subsequent packet look "older" and get rejected until the new vehicle's own clock catches up.
  `vehicles.lua`'s `onVehicleDestroyed` now overwrites a destroyed remote vehicle's mailbox with a
  neutral marker so the next vehicle reusing that id starts clean. Confirmed fixed live. Also
  reported and fixed upstream: [BeamMP/BeamMP#974](https://github.com/BeamMP/BeamMP/pull/974).
  *(client only)*

### Changed
- **Hunter mode.** Round-start vehicle spawns are now forced through BeamMP's native spawn queue
  AND auto-applied every ~1s while active, so simultaneous spawns at COUNTDOWN no longer require
  manually clicking the native "spawn queue" button to see other players' vehicles. Default reveal
  distance raised from 50m to 500m (all 5 bundled arenas, both config sliders' visible range). New
  **"GPS to fugitive on reveal"** arena option (off by default): while enabled, every hunter's GPS
  automatically points at the fugitive's live position for as long as they're revealed, clearing
  the instant the reveal ends. New **"Queue deleted vehicles"** action on the main HUD's player
  list (staff+, next to Remove): re-requests a spawn for any of that player's vehicles this client
  still remembers as deleted. *(client + server, server needs deployment: `services/hunter.lua`,
  `services/hunterGrid.lua`)*

### Fixed (follow-up, builds 2426-2428)
- The new "Queue deleted vehicles" button wasn't showing for any target player outranking the
  viewer - it was gated on the same "must outrank the target" check as Freeze/Engine/Delete, which
  doesn't apply here (it's a benign, local-only respawn request, not an action taken against the
  target). Build 2426 relaxed this to "any staff member, any target rank"; per direct follow-up
  request, build 2427 removed the permission gate entirely.
- The button had no color (plain white/grey, unlike every sibling action button). Styled yellow
  (`.btn.warning`), matching its own "recovery/utility action" tone.
- **Build 2428: now only shown for a player that actually has a deleted vehicle to restore, and
  never on yourself.** Whether a vehicle is "deleted" is tracked entirely client-locally by
  BeamMP itself (`MPVehicleGE.getVehicles()`'s own `isDeleted` flag) and never synced through the
  server, unlike every other field on the player list - so `players.lua` now polls it locally
  (`onSlowUpdate`, plus once on UI ready/reconnect) and pushes the current set of playerNames with
  a deleted vehicle to the UI as its own small, change-only broadcast (`BJPlayersWithDeletedVehicles`),
  consumed by the player-list row the same way every other conditional action button already is.
  *(client only)*
- **Real, confirmed bug: reveal distance had no server-side upper clamp at all.** Typing a value
  past the slider's own hard-max (a client-only widget limit) would be accepted and stored
  unbounded - reported with a screenshot showing 1000 typed in visually settling back down near 50,
  the pre-this-session default. Rescaled reveal distance across the board per direct request:
  **steps of 50m** (was 10m), **cap raised to 2500m** (was 600), default unchanged at 500m. Both
  `services/hunter.lua` and `services/hunterGrid.lua` now clamp `[10, 2500]` (previously no upper
  bound existed server-side at all, only a floor), both reveal-distance sliders now use
  `step="50"`/`max="2500"`/`hard-max="2500"`, and the "Increments of Nm" tooltip is corrected to
  50m across all 13 client locales. *(client + server, server needs deployment:
  `services/hunter.lua`, `services/hunterGrid.lua`)*

## [1.10.3] - 2026-09-13

Client builds 2412-2419, server builds 2335-2336. A cluster of environment/lighting fixes, mostly
root-caused by reading BeamNG 0.39's own engine/UI source directly against assumptions this
codebase had been carrying since an earlier game version.

### Fixed
- **Time-of-day changes snapped instantly instead of fading**, desyncing the engine's real-time
  lighting/exposure adaptation until the next sunrise - looked like "lighting breaks until
  sunrise," worse at night, sometimes map-dependent. `interceptEnvState` (BJS's wrap of
  `core_environment.setState`) was dropping the native panel's own `lerpSeconds` argument; now
  forwards it, restoring the intended smooth fade.
- **Night sky visibly jerked forward** while day was smooth. The server's own periodic resync
  (`onSlowUpdate`) was applying its per-second correction via an instant snap whenever
  client/server drifted past a small threshold - which, at night's 2x time scale, tripped almost
  every tick. Now goes through a short lerp instead, matching the fix above.
- **A newly-joined (or resyncing) player alone could see badly broken lighting** (near-black scene)
  even with everyone else fine. A second, separate instant-snap path (`forceToD`, used only for
  that one player's resync) had the same issue as the two above; now also lerps.
- **Day/night cycle duration ("day length") kept resetting / capped at 300 minutes**, and got
  hard-reset to 30 minutes whenever BJS's own time sync was turned off. BJS was enforcing its own
  separately-tracked day length instead of ever reading it back from the vanilla environment panel.
  The BJS-side "day & night cycle duration" slider and its server console command are removed
  entirely; day length now always follows whatever's picked in the vanilla panel, uncapped.
- **"Open environment settings" opened the wrong, pre-0.39-vintage panel**, then a follow-up fix
  landed on the wrong *tab* of the right panel. Now correctly opens `pause.environment.weather`
  (Time & Weather).
- **A play-only time-of-day patch (no `time` key) crashed with a Lua arithmetic error** on a `nil`
  field, from a caller other than the standard panel path (e.g. a hotkey). Guarded.
- Removed the night brightness multiplier setting entirely - no longer has any visible effect under
  0.39's rendering pipeline (confirmed by direct testing), so it's dead weight rather than a real
  control.
- Big Map's "BeamJoy" custom sections (garages and bus lines) were rendering as two separate boxes
  with the same title instead of one merged section. Now share a single section regardless of which
  internal pipeline built it first.

*(client + server, server needs deployment: `services/environment.lua`)*

## [1.10.2] - 2026-09-12

Client builds 2408-2411. Continued Freeroam/Bus lines fixes plus a time-of-day regression.

### Added
- **Individual pumps/chargers per energy station.** A station can now optionally hold several
  sub-points (`pumps`), each with its own world position, radius, and fuel type(s) - not just one
  shared type list for the whole station. Legacy/simple stations (the vast majority) are
  unaffected. New dedicated station/garage editor UI (`stationsEditor.lua`) replaces the old shared
  point-list editor for this section. *(client + server, server needs deployment:
  `services/freeroamData.lua`)*

### Fixed
- A bus stop could land on top of the map's own parking-spot markers, letting BJS's parked-traffic
  spawner block it with a parked car. Parked-vehicle placement now excludes any spot near a bus
  stop, and any already-parked car occupying one gets relocated.
- Real bug: fuel-type toggle chips on an imported station could silently mutate a *different*
  station's fuel types (classic AngularJS nested `ng-repeat` `$index` shadowing - clicking a chip
  sent the fuel type's own 0-4 position instead of the actual station's row index).
- Bus lines still weren't showing in their own "Bus Lines" Big Map group after the previous round's
  fix; a second, unrelated bug (`bigmap.lua` now builds that group directly instead of depending on
  native's own custom-group pipeline, which turned out unreliable in practice).
- Time-of-day Play button immediately paused itself again after pressing it. BJS's own 100ms poll
  was overwriting the just-applied play state with stale local data before the server's echo came
  back; now updates optimistically like the rest of the environment sync already does.

*(client only)*

## [1.10.1] - 2026-09-11

Client builds 2399-2407. Feedback/bugfix round immediately following the 1.10.0 bus-lines release,
plus the freeroam editor's fuel-type override.

### Added
- Per-station fuel-type override in the Freeroam editor (electric chargers etc.) - a toggle-chip
  row per station; no type selected still means "any combustion fuel," matching the gameplay
  side's existing default.
- Legacy BJI ("BeamJoy Free") importer for energy stations, garages, and bus lines, in the same
  Core config tab as the existing race/hunter/infected importers. *(client + server, server needs
  deployment: `services/freeroamData.lua`, `services/busLines.lua`)*

### Fixed
- Big Map: bus lines were appearing under BOTH the generic "Other" category and their own "Bus
  Lines" group; several rounds of root-causing landed on wrapping `getGroups()` directly (native's
  own POI-type bucketing has no opt-out hook).
- World-space bus stop icon went through three iterations (a parking icon, then a wrong "delivery"
  icon, then the user picked a proper icon from a rendered gallery of every real candidate in the
  game's icon atlas - `poi_dealer_1_round`) after confirming no dedicated bus icon exists at all.
- Starting a bus line from the Main window's Activities list didn't teleport to the first stop;
  later revised (per user correction) so only that entry point does, not the drive-up-at-stop-1
  prompt.
- Freeroam editor's Discard button now confirms before discarding, matching every other editor.
- Loopable-line indicator's icon/color/visual-update bugs, across three separate rounds of user
  feedback.
- Bus destination sign (front/side/rear) now actually shows the line's terminus + route number
  while driving, instead of sitting on its unset jbeam default the whole run.
- GPS didn't route correctly when starting a line via teleport (the Activities-list entry) - fixed
  with a delayed re-assert after the teleport settles.
- Fixed a vehicle-selector native engine bug (confirmed BeamNG-side, not BJS) that could leave the
  freeroam vehicle selector stuck/blank on its first use each session - every BJS call site that
  opens it now goes through the pause menu's own selector route instead, which doesn't hit the bug.
  Also backported to Race/Hunter/Infected's own vehicle-pool steering, which shared the same
  vulnerable pattern.
- Fixed a real bug where picking a bus from the filtered selector could delete/replace an unrelated
  traffic vehicle or another player's vehicle.

*(client only)*

## [1.10.0] - 2026-09-11

Client v1.10.0 (build 2398), server v1.10.0. Freeroam bus lines (server-defined stop-to-stop
routes, driven with native GPS guidance), plus naming for stations and garages. Redeploy
`BeamJoyServer/` to the live server, not just the client mod.

### Added
- **Freeroam bus lines.** Server-owner-authored, ordered routes of named stops per map
  (`EditBusLines` permission, default rank mod), edited in-world alongside stations/garages in
  the same Config > Freeroam tab (now split into Stations/Garages and Bus Lines sub-sections)
  with drag-and-drop stop reordering (reusing the race editor's own gate-reorder component).
  Three ways to start a line: a Big Map POI at the first stop (also gets its own "Bus Lines" Big
  Map group, alongside the map's catch-all "Other"), a drive-up "Start line" prompt there, and a
  browse list in the Main window's new Activities tab. Driving holds briefly inside each stop's
  radius to advance, loops if the line is marked loopable, and shows a HUD (current stop, total
  stops, hold progress). Any bus works - detected via the game's own "Body Style" field, matched
  at both the model and per-config level so school/prison/derby buses (config-level only) and
  citybus (model-level) all count. Client-only, no server round-trip, no rewards.
- **Main window's Activities tab** is now split into per-gamemode sub-tabs (Races / Bus Lines)
  instead of showing races directly.
- **Garages and stations can be named**, shown on the world marker, drive-up prompt, and Big Map
  card - extends the shared point-list editor's own drag/gizmo tooling.

### Fixed
- **A real BeamNG engine bug could strand the vehicle selector blank** on the very first click
  into a vehicle's configs after any mod opens the freeroam vehicle-selector route directly
  (`menu.vehiclesnew`) - that route has no child route for viewing configs, unlike the pause
  menu's own selector, so the click re-navigates the same route and can lose a race against the
  router's internal 1-second timeout, with no native fallback. Confirmed via a console-triggered,
  fully unfiltered repro that this has nothing to do with BJS's own vehicle filtering. Every BJS
  call site that opens the vehicle selector (bus lines, and vehicle-pool steering in
  Race/Hunter/Infected) now opens the pause menu's selector instead, which has a real child route
  and structurally avoids the bug; an event-driven recovery (listening to the router's own
  cancellation hook) is also kept as a defensive safety net.

## [1.9.1] - 2026-09-10

Client v1.9.1 (build 2378), server v1.9.1. The freeroam energy-station / garage feature (see
TODO.md for the full plan). Redeploy `BeamJoyServer/` to the live server, not just the client mod.

### Added
- **Freeroam energy stations (refuel) and garages (repair).** Server-owner-placed points, synced
  per map. They register as real BeamNG POIs, so the game's own marker system renders them (a
  floating icon, no ground ring) and drives the drive-up activity-accept prompt (BeamNG styling,
  controller navigable) - the same path the map's own gas stations use. The button offers
  Refuel / Repair; the vehicle freezes for a short configurable countdown, then refuels every
  compatible tank (empty type list = gasoline / diesel / kerosine / n2o, not electric) or repairs
  in place. All local, no server round-trip. Blocked during a Race / Hunter / Infected round.
- **Config > Freeroam tab** (needs the new `EditFreeroamData` permission, default rank mod): an
  in-world editor for placing stations and garages. Drive somewhere, hit Add, drag with the
  gizmo, set a trigger radius, give it a name, Save. The live markers hide while it's open. The
  name shows on the world marker label, the drive-up prompt heading, and the Big Map card.
- Server config (General > Freeroam): `RefuelDuration`, `RepairDuration` (both default 5s).
- Translations for the new station / garage / Freeroam-tab strings in all 12 non-English
  client locales.

### Fixed
- **The map's own gas stations had no world marker or refuel prompt on a BJS server.** The game
  loads the marker-interaction system lazily via a path nothing triggers in a BeamMP session, and
  even then it only runs while the game state is "freeroam"/"career", not "multiplayer".
  `bigmap.lua` now force-loads those extensions and accepts the multiplayer state (BJI patched the
  same gap). Native gas stations get their pump icons + drive-up refuel prompt, and are blocked
  during a BJS round like the mod's own.
- **The Big Map was broken by a BeamNG update.** The game replaced its Big Map POI provider
  (`freeroam_bigMapPoiProvider` -> `freeroam_vueBigMap`); `bigmap.lua` still tagged its custom
  POIs as missions, which the new provider fatals on - and the fatal wiped every vanilla POI off
  the map too. `bigmap.lua` now passes the real POI list through (minus career
  missions / scenarios / challenges, same as before - a sandbox server doesn't run them) and
  appends BJS POIs in the shape the new provider expects. Its dead
  `sendCurrentLevelMissionsToBigmap` / `getMissionById` overrides and the stale BJReady
  vanilla-POI snapshot are gone.

### Changed
- **Stations and garages are hidden and unusable during a Race / Hunter / Infected round** (the
  map's own gas stations included). Infected and Hunter arenas get an **"Allow fuel stations &
  garages"** default (off) to re-enable them mid-round; races have no opt-in. Previously the
  garage markers were hidden but the map's gas pumps still worked mid-round.
- **`beamjoy_context.isScenarioLocked()`** - one place the "is a Race / Hunter / Infected round
  locking things down" check lives, instead of each caller OR-ing the three runner predicates by
  hand. `bigmap.lua`'s big-map block now reads it. No behaviour change.
- Refuel / repair (BJS points and the map's own gas stations) are blocked during a
  Race / Hunter / Infected round, via a new `onBJRequestStationInteraction` authorization hook
  each runner implements.
- Every bundled Infected arena now defaults to role colors on, infected nametags hidden, and the
  infected color set to a deep purple (0.271, 0.149, 0.569). Bundled `derby` map activities
  (Infected arena + races) refreshed.

## [1.9.0] - 2026-09-09

Client v1.9.0, server v1.9.0. Infected mode complete: this release finishes out the Infected
gamemode work and rolls it up with everything else on the 1.8.x line into one numbered release.
Server-side changes here need redeploying `BeamJoyServer/` to the live server, not just the client
mod.

### Changed
- **Race gates now draw as just their left/right edges (two thin posts) during a live race**,
  instead of a solid filled quad - less visually cluttering with several gates on screen at once,
  and reads more like a gate to drive through than a wall. Top/bottom edges dropped too, per
  follow-up request. The race editor and test-builder preview keep the solid quad.
- **All 12 non-English locales are now fully translated**, covering every string added throughout
  the Infected mode work (login/nickname, Infected arena config and HUD, results screen, one-way
  gates, race share codes, and more). All locales were previously missing these entirely and fell
  back to English for them.
- **Several of this release's own tooltips were simplified** to be shorter and more direct.

## [1.8.100] - 2026-09-09

Client v1.8.100. Client-only, no server-side change in this range.

### Changed
- **Race gates now render as just their four edges (a thin wireframe rectangle) during a live race,
  instead of a solid filled quad**, per direct request - less visually cluttering with several
  gates on screen at once, and reads more like a gate to drive through than a wall. Uses the same
  `shape.addLine` primitive the race editor's own selection-highlight outline already draws with,
  just lighter. The editor and test-builder preview keep the solid quad, still useful there for a
  clear sense of the gate's own plane while actually placing/sizing one.

## [1.8.99] - 2026-09-09

Client v1.8.99. Client-only, no server-side change in this range.

### Fixed
- **"Loading" spinner stuck on screen (until a full UI reload) when spawning traffic, worse with
  more players connected.** Root cause: `spawnNewTrafficVehicles`'s whole spawn job
  (`core_jobsystem.create`) never wrapped its body in a `pcall` anywhere - `uiHelpers.applyLoading(
  true)` ran unconditionally near the top, but any uncaught Lua error partway through the per-
  vehicle spawn loop (a config missing paints, a spawn call returning nil, any other edge case
  more likely to actually get hit once there's real multiplayer load/traffic volume) killed the
  whole coroutine outright and skipped every line after it, including the matching
  `applyLoading(false)` at the end - permanently wedging the spinner AND `spawnLock` (silently
  blocking every future traffic setting change too) until a full client restart. The entire job
  body is now wrapped in a `pcall`; `applyLoading(false)`/`spawnLock = false`/the
  `onBJTrafficUpdated` hook now always run regardless of whether the spawn actually succeeded, and
  a caught error is logged instead of silently swallowed.

## [1.8.98] - 2026-09-09

Client v1.8.98. Client-only, no server-side change in this range.

### Fixed
- **The pause menu's own "Vehicle" rail (top nav System/Freeroam/Vehicle/Environment/BeamMP, a
  third UI surface distinct from both the ESC "Current vehicle" card and the radial quick-access
  menu) had two more buttons with the exact same v1.8.97 hole: "Recover vehicle to last road" and
  "Flip the vehicle upright"**, confirmed by reading the installed game's own
  `ui/pause/providers/routeData/vehicle.lua`. Recover-to-road calls `spawn.teleportToLastRoad`
  directly (already overridden client-side, but none of Races/Hunter/Infected's own authorization
  hooks previously checked it, only the native keybind's action-filter entry did) ; Flip-upright
  calls `spawn.safeTeleport` with the identical "teleport to my own current position" signature
  v1.8.97's Repair fix already recognizes, just with `resetVehicle=false` instead of `true` (fixes
  orientation only, not damage) - now recognized as its own distinct case there too. Both now route
  through the same per-gamemode authorization every other reset type already goes through: Races
  closes the one gap its existing checkpoint-redirect logic couldn't reach (a norespawn-strategy
  button click bypassing the action filter) ; Infected blocks recover-to-road unconditionally
  during GAME/COUNTDOWN (matching its own existing policy) and gates flip-upright exactly like
  Repair (disableResets / speed-relock) ; Hunter gates both exactly like Repair (COUNTDOWN,
  huntedResetDistanceThreshold, velocityGatedResets).

**Still not covered by anything in this codebase**: this same rail's "Vehicle Selector" button (a
different native entry point, `ui_vehicleSelector_general.openFromPause`, than the one this mod's
own vehicle-restriction checks currently watch) hasn't been specifically verified yet, and the
pause menu's separate "Reset" tile (flagged as a known gap in v1.8.97) is still unfixed.

## [1.8.97] - 2026-09-09

Client v1.8.97. Client-only, no server-side change in this range.

### Fixed
- **The pause menu's "Repair" tile still worked mid-round regardless of speed or disableResets, in
  Races, Hunter, and Infected** - v1.8.96's switch_next_vehicle/switch_previous_vehicle fix never
  actually reached it. Root cause, confirmed by reading the installed game's own source: the tile's
  click handler (`ui/pause/providers/vehicleTabInteractions.lua`'s `tryRepairVehicleHere`) calls
  `spawn.safeTeleport(vehicle, itsOwnCurrentPos, itsOwnCurrentRot, nil, nil, nil, nil, true)`
  directly - the exact same "reset in place" effect as recover_vehicle, just reached through a
  completely different call chain that goes through neither the action filter (no key press exists
  here) nor `resetGameplay`, and the tile's own "disabled" flag is purely a cosmetic render-time
  hint the click callback never actually re-checks. `beamjoy_inputs.lua` now recognizes this exact
  call shape (own vehicle, position within 3m of its own current position, `resetVehicle=true`,
  every other optional argument nil) and routes it through the same `onBJRequestCurrentVehicleReset`
  authorization hook every other reset type already goes through, before the real teleport ever
  runs - any other `spawn.safeTeleport` call (vehicle spawning, traffic, this mod's own
  `beamjoy_vehicles.setVehiclePositionRotation`) passes through completely unaffected. Races blocks
  it outright whenever the race is locked ; Infected mirrors recover_vehicle's exact policy
  (COUNTDOWN blocks it, GAME blocks it when disableResets is on or applies the same speed/relock
  gate otherwise) ; Hunter mirrors its own recover_vehicle policy too (COUNTDOWN blocks it, the
  fugitive's own huntedResetDistanceThreshold gate applies, velocityGatedResets applies to either
  role when on).

**Known related gap, not fixed here**: the same pause-menu panel's "Reset" tile
(`tryResetVehicle`) has an identical hole - it calls `vehicle:requestReset(RESET_PHYSICS)` +
`vehicle:resetBrokenFlexMesh()` directly, a third code path distinct from both `resetGameplay` and
`spawn.safeTeleport`, so none of the reset-blocking machinery in this codebase (this fix included)
catches it yet.

## [1.8.96] - 2026-09-08

Client v1.8.96, server v1.8.70. Server-side changes here need redeploying `BeamJoyServer/` to the
live server, not just the client mod, or the fixes/new option won't actually apply.

### Fixed
- **The ESC-menu "Repair" tile (and the rest of that same panel: Reset/Clone/Delete) stayed usable
  mid-race/mid-hunt regardless of speed or any other restriction, in Races and Hunter.** Confirmed
  by reading the installed game's own `ui/pause/providers/vehicleTabInteractions.lua`:
  `canModifyVehicles()`, which every tile in that panel is gated behind, checks nothing but whether
  `switch_next_vehicle`/`switch_previous_vehicle` are currently blocked - and neither Races nor
  Hunter's own restriction list ever blocked those two at all (only Infected did). Blocked now in
  both, unconditionally whenever the round/hunt is locked, closing off a free way to erase crash
  damage mid-round.
- **Infected's tag detection used a bounding-CIRCLE touch test (sum of half-diagonals vs center
  distance), not an actual collision.** A circle always overestimates a rectangular footprint,
  worst for long vehicles approached at an angle - two such vehicles could register a tag well
  before their actual bodies were anywhere near each other. Replaced with a real oriented-
  bounding-box overlap test (Separating Axis Theorem, on each vehicle's own real length x width
  footprint at its own current heading, plus a vertical check) - still not a true physics contact
  query (this mechanic stays deliberately self-reported/client-side, same as every other mechanic
  of its kind in this codebase), but a far tighter proxy for one than a circle ever was.
- **A logged-in nickname (services/identity.lua's own player-chosen display identity) never showed
  up in the Races/Hunter/Infected lobby roster, live HUD opponent names, or the race
  results/leaderboard panels** - only the general player list and nametags ever resolved it. Each
  affected session (`raceGrid.lua`/`hunterGrid.lua`/`infectedGrid.lua`) now resolves every
  broadcast participant/starter name through the same `services_identity.getIdentityKey` lookup the
  race leaderboard already used internally, and every client-side re-map/template that was
  independently dropping the field along the way (session-status panels, `raceHud`'s ahead/behind/
  standings, `raceInfo`'s live/results tables) now carries and displays it too.

### Added
- **Infected's "Disable resets" option is now also selectable at start time**, not just in the
  arena editor's own defaults - same override->default resolution every other per-start option
  here already has.
- **Infected's own results screen**, matching Races' existing auto-popup convention instead of
  living inline in the activity tab: a floating panel (the same reusable `beamjoyInfoPanel`
  framework Races' own Live/Results tabs already use) auto-opens ~3 seconds after a round actually
  finishes, showing every participant's time survived and how many others they personally infected,
  longest survival first. Also reachable manually via a new "Show results" button on the FINISHED
  status panel.

### Changed
- **The Unstuck button (Infected/Hunter HUD) now teleports to the nearest arena spawn point**
  instead of the nearest road, per direct request - a known-good, always-on-track location, unlike
  `recover_to_last_road`'s own "nearest road, wherever that happens to be" behavior, which could
  land a participant far outside the actual arena on a track bordering open terrain. Infected picks
  from the participant's own role's spawn list; Hunter reuses the exact same "prefer a spawn clear
  of the fugitive's own reset-lock" refinement (for a hunter) or the fugitive's own spawn list (for
  the hunted) the crash-respawn strategy already established.

## [1.8.95] - 2026-09-08

Client v1.8.95, server v1.8.69. Server-side settings additions here need redeploying
`BeamJoyServer/` to the live server, not just the client mod, or the new options won't actually
apply.

### Added
- **Race editor: "One-way gates" option, off by default.** `BJRace.oneWayGates` (author-level,
  per-race, sanitized/normalized in `services/races.lua` exactly like `branchingEnabled`). While
  off (the new default), a gate registers as crossed the instant a participant passes through its
  plane in EITHER direction - so a missed gate no longer needs backing through AND then driving
  forward through again, just backing through it once now counts. While on, only a forward
  crossing (matching the gate's own authored `dir`) registers, exactly reproducing every race's
  prior hardcoded-only behavior. Purely about which crossings register as progress at all: no
  penalty of any kind is attached to a wrong-way crossing in either state.
- **Infected: "Disable resets" arena option, off by default.** `BJInfectedDefaults.disableResets`.
  When on, every reset/recover/reposition path is blocked outright during GAME, including
  `recover_vehicle` itself - the one method the existing policy always otherwise leaves available,
  speed/relock-gated. A genuinely harder opt-in mode for a host who wants resetting off the table
  entirely, not just gated.
- **Hunter: "Velocity-gated resets" arena option, off by default.** `BJHunterDefaults.
  velocityGatedResets`. When on, every reset type (recover_vehicle, recover_vehicle_alt,
  recover_to_last_road, reset_physics, reset_all_physics) is blocked outright for whichever role is
  resetting while that participant's own vehicle is moving faster than
  `hunterRunner.lua`'s own fixed `RESET_MAX_SPEED` (2 m/s, same threshold Infected already uses,
  not host-configurable), for both hunter and hunted alike - applied ON TOP OF the existing
  distance gate (hunted) and respawn-delay penalty (hunters), not instead of either.
- **Infected/Hunter HUD: hold-to-confirm "Unstuck" button.** Holding it for 5 seconds teleports the
  local vehicle to the last known road (the same native behavior `recover_to_last_road` provides,
  which is otherwise unconditionally blocked while a round is active) - a controlled, deliberately
  hard-to-abuse-mid-chase escape hatch for a genuinely stuck vehicle. Routed through
  `beamjoy_inputs.onReset`'s own existing reset-authorization pipeline (the exact same call chain
  the real key/menu action itself goes through), rather than reaching for the native
  `spawn.teleportToLastRoad` directly, which `beamjoy_inputs` permanently redirects into that same
  pipeline anyway. Respects Infected's own new `disableResets` (blocked outright when that's on)
  and Hunter's existing `huntedResetDistanceThreshold` fugitive-proximity lock; does not apply
  either mode's speed gate, since the 5-second hold is itself the anti-abuse mechanism.
- **Infected results screen.** The FINISHED state's session status panel now shows a full
  leaderboard - one row per participant, longest survival first - with time survived and how many
  others each one personally infected (`tagCount`, already tracked live). `survivedMs` is computed
  once, server-side, the moment a round actually ends (`infectedGrid.lua`'s `endGame`): 0 for the
  round's original infected (never a survivor at all), time-to-tag for anyone converted mid-round,
  the round's own full duration for anyone never caught.

## [1.8.94] - 2026-09-08

Client v1.8.94. Client-only, no server-side change in this range.

### Fixed
- **Big Map wasn't actually blocked during Infected, unlike Races and Hunter.** `lua/ge/extensions/
  bigmap.lua`'s own `getCurrentTaskdataTypeOrNil` override (the real, non-reactive fix - it makes
  `enterBigMap` refuse outright at its own native entry point, the same check a vanilla mission
  already relies on to block Big Map for itself, rather than the old approach of reactively
  switching the camera back a frame after it had already started opening) already had the Infected
  check written into it locally, but had never actually been deployed - the real repo and the
  shipped zip still only had the original Race/Hunter-only version from v1.8.39. Deployed now, so
  Infected gets the same clean block Races and Hunter already had, instead of the camera-block
  layer's own unavoidable one-frame-late "zoom in, then get yanked back" glitch.
- **Vehicle switching mid-race was never actually blocked in Races**, unlike Hunter/Infected (see
  v1.8.80's identical fix there). `onBJRequestCanSpawnVehicle` rejected spawning an additional
  vehicle or cloning one, but a normal vehicle-selector tile pick ("replace") was deliberately left
  alone since it deletes the existing vehicle rather than leaving two around - which is a real
  distinction for the "second vehicle" concern that check exists for, but still let a locked-in
  racer freely swap to any other allowed vehicle mid-race with zero consequence. Blocked now too,
  matching Hunter/Infected's own treatment exactly.

## [1.8.93] - 2026-09-08

Client v1.8.93. Client-only, no server-side change in this range.

### Changed
- **reset_physics/reset_all_physics (default key "R") now redirect to recover_vehicle's own
  in-place recovery, instead of being blocked outright.** Done by overriding the GLOBAL
  `resetGameplay` function (`lua/ge/main.lua`'s own definition - confirmed by reading the
  installed game's source it's a plain one-line reassignable global with no other side effect:
  `function resetGameplay(playerID) extensions.hook('onResetGameplay', playerID) end`), not by
  watching input at all: both actions, and quickAccess's own camelCase `resetVehicle` binding,
  execute this exact function directly, so overriding it catches every caller uniformly regardless
  of what triggered it. The redirect applies the identical speed/relock gate `recover_vehicle`
  itself is already held to, and is installed only while the local player is an active participant
  in an Infected GAME round, removed the instant that's no longer true - and is self-gating on top
  of that (checks its own applicability on every call), so even a missed removal on some round-end
  path would just leave a harmless pass-through wrapper, not resets staying redirected outside
  Infected. `reload_vehicle` and quickAccess's own camelCase `recoverVehicle` binding aren't
  reachable through this mechanism (neither calls `resetGameplay`), so they remain simply blocked.

## [1.8.92] - 2026-09-08

Client v1.8.92. Client-only, no server-side change in this range.

### Fixed
- **The actual cause of "clearing one role's color paints the other role's color instead" -
  found at last.** `applyRoleColor`'s own `role == "infected" and settings.infectedColor or
  settings.survivorColor` was a classic Lua and/or-as-ternary trap: that pattern is only safe when
  the middle value can never itself be falsy. The instant `infectedColor` is `nil` (exactly the
  "cleared" case), the `and` short-circuits to `nil` and the `or` falls through to
  `survivorColor` regardless of which role it actually is. Confirmed via a live save-data dump
  (arena data itself was always correct and independent - this was purely a runtime paint-lookup
  bug) and fixed with an explicit if/else, which has no such trap.

## [1.8.91] - 2026-09-08

Client v1.8.91. Client-only, no server-side change in this range.

### Changed
- **Infected's allowed-reset policy reworked again, per direct request after live testing.**
  `recover_vehicle` (BeamNG's classic hold-to-recover) is now the ONE reset method actually left
  reachable during GAME, velocity-gated exactly like `reset_physics` used to be. Every other
  reset/recover/reposition path is unconditionally blocked instead - `recover_vehicle_alt`,
  `recover_to_last_road`, `loadHome`, and now also `reset_physics`/`reset_all_physics`/
  `reload_vehicle` themselves (an instant physics/damage reset, no longer the allowed exception),
  along with the ESC-menu Reset-tile bypass and the quickAccess binding layer's own camelCase
  action names. Redirecting whichever key triggers those to actually perform `recover_vehicle`
  instead wasn't attempted - too fragile to guess at blind without live testing - so they're simply
  blocked now, per the accepted fallback.

## [1.8.90] - 2026-09-08

Client v1.8.90. Client-only, no server-side change in this range.

### Changed
- **Infected's countdown now also extends through infectedStartDelay**, same mechanism just
  applied to Hunter in v1.8.88 (missed doing both at the time). The overlay keeps ticking
  continuously through the post-countdown release delay instead of vanishing at 0 and freezing
  again with no visible timer; survivors are unaffected (no delay at all, per the earlier change
  removing that option). Infected's own separate HUD hold-indicator is unchanged, this is about
  the same big countdown overlay experience Hunter now has too.

## [1.8.89] - 2026-09-08

Client v1.8.89. Client-only, no server-side change in this range.

### Fixed
- **Reverted v1.8.88's color-clear round-trip "fix" - it made things worse, not better.**
  Picking a new color in the Infected arena editor became impossible (cleared itself back to unset
  almost immediately) after that change. Reverted both sides of it back to the prior behavior
  while the actual round-trip issue gets properly root-caused instead of guessed at again.
- **Hunter/Races vehicle-preset dropdowns could crash with "presets.map is not a function".** An
  emptied-out preset list can arrive from Lua as `{}` instead of `[]` (Lua can't distinguish an
  empty table from an empty object), which `presets || []` doesn't catch since `{}` is truthy.
  Fixed in all six places this same copy-pasted pattern appeared (hunter/races arena+main-tab
  vehicle pool pickers, the vehicle presets manager and its editor).

## [1.8.88] - 2026-09-08

Client v1.8.88, server v1.8.68. Server-side change in this range needs deploying to the live
server separately; the client is a straight mod update.

### Changed
- **`/staff` and `/owner` chat commands merged into a single `/login <password>`.** Tried against
  the owner password first, then staff, so a password that happens to match both grants the higher
  tier. Console commands to set each password are unchanged (`bj staffpassword`/`bj
  ownerpassword`) - still two independent passwords, just one command to log in with either.
- **Infected survivors' release delay removed entirely, not just defaulted to 0.** It's no longer
  a host-configurable option at all (removed from both the arena Settings tab and the per-session
  Start options) - survivors always release the instant GAME starts, same as a survivor created
  mid-round by a tag.
- **Hunter's countdown now extends through the post-countdown release delay instead of vanishing
  at 0 and freezing again with no visible timer.** Hunters (default 5s head start held back for
  the fugitive) used to see the countdown overlay disappear the instant COUNTDOWN hit zero, then
  sit frozen for their own start delay with nothing on screen explaining why. The same overlay now
  keeps ticking continuously through both phases for whichever role actually has a delay (fugitive
  defaults to 0, so this is a no-op for them); this player's own vehicle freeze/release timing is
  completely unchanged, only the display.

### Fixed
- **Forced "reset in place" during Infected didn't actually hold up.** Two native paths reposition
  or reset a vehicle without ever going through the restriction system BJS uses at all, confirmed
  by reading the installed game's own source: the ESC-menu's per-vehicle "Reset" tile calls
  `vehicle:requestReset()` directly with no filter check whatsoever (only closable as a side effect
  of also blocking vehicle-switching, since that pause-menu panel is gated behind that check
  instead); and the radial menu's "Go Home" (teleport to a player-bookmarked point) was never
  included in the blocked-action list at all, letting a bookmarked spot bypass the reposition block
  entirely. Both are now covered - see infectedRunner.lua's own onBJRequestRestrictions for the
  full breakdown of what's closed and what's an unavoidable native-UI limitation.
- **Clearing one role's color in the Infected arena editor could corrupt both.** A cleared color
  never round-tripped back to a clean "unset" state on the live-editing path (only the actual Save
  action sanitized it) - it could sit as a value that was neither a valid color nor recognized as
  properly cleared, which kept re-triggering its own resend indefinitely instead of settling.
  Sanitized the same way at every hand-off point now, both client Lua and Angular.

## [1.8.67] - 2026-09-08

Server v1.8.67. Server-only, no client change in this range - just deploy the updated server
files, no need to touch Client/BJ.zip.

### Fixed
- **Login nickname reverted to the raw connection name as soon as anything else touched player
  data (spawning a vehicle, `/staff`/`/owner`, mute/kick/etc.).** `displayName` was only ever
  computed on the fly inside `onBJRequestCache`, never stored on the player object itself. Several
  places (`vehicles.lua`'s own `onVehicleSpawn`, `services_players.savePlayer`) broadcast that raw
  object directly via `updatePlayer` instead of going through `onBJRequestCache` - the client's own
  handler for that event replaces its whole cached copy of the player, so any of those raw
  broadcasts silently clobbered the nickname back to the connection name. `displayName` is now a
  real field set directly on the player object at login, alongside `identityNickname`, so every
  broadcast path carries it correctly instead of just the ones that happen to go through the cache
  builder.

## [1.8.87] - 2026-09-08

Client v1.8.87, server v1.8.66. Server-side change in this range needs deploying to the live
server separately; the client is a straight mod update. (The 1.9.x version line is reserved for
the Infected-mode-complete release; everything until then stays under 1.8.x.)

### Added
- **Nickname "login" workaround, until BeamMP's own account system is reliable again.** A new
  prompt shows before the rest of the mod's UI unlocks (right after connecting, before the
  welcome message/main window), letting a player type a nickname. Skippable ("continue as guest")
  - this is a convenience, not a requirement, and has no password of its own (a deliberate choice:
  anyone can type anyone else's nickname and inherit their tag/leaderboard history, same trust
  model as any LAN-party "just type a name" convention). Once logged in, that nickname becomes
  what's shown as this player's nametag and in race leaderboard rows going forward, instead of
  their raw, possibly-volatile BeamMP connection name. Nothing identity-critical is affected by
  this: bans, mutes, permissions, vehicle ownership, and BeamMP's own native chat all still use the
  real connection name, completely unchanged. A 45-second safety timeout automatically proceeds
  as a guest if the prompt is never resolved, so a rendering surprise or an inactive player can't
  get stuck unable to connect.
- **`/staff <password>` and `/owner <password>` chat commands**, gated by a single shared password
  per tier set from the server console (`bj staffpassword <password>`, `bj ownerpassword
  <password>`) - never typed in a chat message or stored anywhere but a hashed (SHA-256) file. On
  a correct password, directly assigns the player's group to the lowest staff-flagged group (or
  the single highest-ranked group for owner), the same persisted group change as any other -
  there's deliberately no separate revocation command; demote with the existing `/setgroup` or
  console `group` command. No password set for a tier yet just tells the player that, rather than
  silently failing.

### Fixed
- **Infected/Hunter arena editor: spawn list showed empty until you moved a point.** The
  `<bj-point-list-editor>` sidebar list is torn down and recreated every time its host switches
  section tabs (Settings <-> Spawns, or Hunter's Waypoints too) - real `ng-if`, not just hidden.
  Lua only ever pushes the current list data on an actual mutation (or the editor's initial open),
  so a freshly recreated instance had no way to learn what was already there and just sat empty
  until some other action happened to trigger a fresh push. The 3D world markers were never
  affected (Lua's own rendering is separate from this), which is why it looked like only the
  sidebar list was broken. Reproducible on a totally fresh, untouched editor open too, since both
  arenas default to the Settings tab first - the very first push was always missed. Fixed at the
  shared toolkit (`ui/pointListEditor.lua` / `cmps/pointListEditor/app.js`) both editors are built
  on: a freshly mounted list now asks Lua to re-announce its current state instead of only ever
  listening passively.
- **Login nickname wasn't showing in the Main window's player list.** The roster row component
  (`windows/main/main/player-line/app.html`) still rendered the raw `playerName` directly instead
  of the `displayName` field players.lua's cache already exposes (this same entry's own login
  feature above) - nametags and the race leaderboard already picked this up correctly, this one
  template was just missed.

## [1.8.86] - 2026-09-08

Client v1.8.86, server v1.8.65. Server-side change in this range needs deploying to the live
server separately; the client is a straight mod update.

### Fixed
- **Applied the same two Infected arena-editor fixes (v1.8.85) to Hunter.** Hunter's arena save
  and lobby-join code was a direct structural mirror of Infected's, so it had the exact same two
  bugs: a rejected `hunterArenaSave` never sent a definitive response, leaving the editor's
  enabled toggle and all four point lists stuck showing an unsaved attempt forever even though the
  server's real arena was untouched; and the "Open Lobbies" list never checked `arena.enabled`, so
  a lobby stayed joinable by new players even after its arena got disabled. Same fix in both
  places: the server always answers the save now (and the editor resyncs + shows the real error on
  failure), and `hunterJoin` now applies the same enabled/spawn-minimum gate `hunterStart` already
  did, alongside hiding the list client-side while the arena's disabled.

## [1.8.85] - 2026-09-08

Client v1.8.85, server v1.8.64. Server-side change in this range needs deploying to the live
server separately; the client is a straight mod update.

### Fixed
- **A rejected Infected arena save used to leave the arena editor lying to you.** Enabling the
  arena with too few spawns configured (or any other save the server refuses) got silently
  dropped: the server sent a toast with the real error but never answered the editor's own
  save-result event at all, and that event's client-side handler just expired 5 seconds later
  with no callback firing either way. The editor's "enabled" toggle and both spawn lists never
  got reverted, so it kept showing whatever was just attempted - including "enabled" sitting on
  top of an empty spawn list - forever, even though the server's real arena (the one actually
  used to gate starting/joining a round) was never touched and still held its last valid state.
  The server now always answers explicitly on both success and failure, and the editor resyncs
  itself back to the real, still-valid arena and shows the actual error on a rejection instead of
  sitting there dirty.
- **A lobby stayed joinable by new players even after its arena got disabled out from under it.**
  Infected's "Open Lobbies" list only checked whether a lobby existed, never whether the arena was
  currently enabled - so it could sit right below a "not currently available" message and still
  let someone join. Existing sessions keep running fine off their own frozen spawn snapshot either
  way (that part was never broken), but new joins are now blocked, both in the UI (list hidden
  while the arena's disabled) and on the server (mirrors the same check `infectedStart` already
  applies to creating a session, so a modified client can't bypass the UI-only gate).

## [1.8.84] - 2026-09-07

Client v1.8.84, server v1.8.63. Server-side change in this range needs deploying to the live
server separately; the client is a straight mod update.

### Added
- **Reworked Infected's reset policy, per direct request.** Resetting used to be entirely free
  mid-round, the most permissive of any mode in this project. Researched against both reference
  mods this project is based on (BJI/BeamJoy Free's ScenarioInfected.lua, and the community
  "Outbreak" mod's own outbreak.lua) to inform the new behavior:
  - Recovering/teleporting to a different spot (`recover_vehicle`, `recover_vehicle_alt`,
    `recover_to_last_road` - confirmed by reading the installed game's own
    core/input/actions/gameplay.json that these explicitly search for or teleport to a different
    location) is now always blocked during GAME. Resetting always happens in place.
  - The remaining in-place reset actions (`reset_physics`, `reset_all_physics`, `reload_vehicle` -
    confirmed these resolve to `be:resetVehicle()`, no repositioning) are only allowed while
    moving slower than a fixed threshold, matching the community "Outbreak" mod's own default
    `disableResetsWhenMoving`/`maxResetMovingSpeed` behavior, so a reset can't be used to
    instantly escape a chase.
  - New host-configurable "Reset relock" setting (Config > Infected Arena, default 1 second, 0 to
    disable): resetting is additionally blocked for this long right after any reset actually
    happens, matching BJI's own resetLock convention (there, a fixed non-configurable 1s window).
  - **Real bug, found during this same research: a mid-round reset left a participant genuinely
    non-collidable for a while afterward.** Infected never had its own `onVehicleResetted` hook
    (unlike Hunter, which already needed one for the same reason) to strip back off the generic
    Freeroam respawn-ghost protection every vehicle reset re-applies by default, so a reset
    actually broke contact-based tagging for however long that protection is configured to last.
    Fixed alongside the above. *(server + client)*

## [1.8.62] - 2026-09-07 (server only)

Server v1.8.62. No client changes.

### Changed
- **Infected's "Survivors release delay" now defaults to 0** (no head start freeze for survivors
  at round start) instead of 5 seconds. Only affects new/never-configured arenas; an arena that
  already has an explicit value saved keeps it. *(server only)*

## [1.8.83] - 2026-09-07

### Removed
- **Infected's native-GPS beacon to the sole remaining survivor, entirely, per direct request.**
  This was also the confirmed root cause of the camera issue reported around getting tagged/
  infected (see 1.8.82 below for the full mechanism): it passed a raw vehicle ID to
  `core_groundMarkers.setPath`, which only ever accepts a navgraph node name, a `{x,y,z}` table, or
  a vec3 position, crashing native route-building code right at the end of the countdown whenever
  exactly one survivor was left. Rather than keep a fixed version of a feature that wasn't wanted,
  it's been removed outright. Hunter's own equivalent (GPS guidance to the fugitive's next
  waypoint) already passed a real position and is unaffected. *(client only)*

## [1.8.82] - 2026-09-07

### Fixed
- **Real bug, actual root cause of the camera issue reported around getting tagged/infected:
  a fatal Lua error was thrown from Infected's own GPS-guidance-to-the-last-survivor feature right
  at the end of the countdown (the moment GAME starts and this first has something to point at).**
  `core_groundMarkers.setPath` only ever accepts a navgraph node name, a `{x,y,z}` table, or a
  vec3 position, never a raw game vehicle ID; this passed the survivor's bare vehicle ID straight
  through, which native route-building code choked on ("attempt to index local 'b' (a number
  value)"), confirmed from a real BeamNG.log capture. Critically, that exception was thrown from
  inside this mod's own `onSlowUpdate`, which the engine calls with no error-catching anywhere in
  the chain, so it didn't just break the GPS marker quietly - it unwound straight up through the
  main per-frame update loop, plausibly explaining why a camera update went missing for the rest
  of the round instead of just failing silently. Fixed by resolving the vehicle ID to its actual
  live position before calling setPath, and refreshing that position every tick instead of only
  once (passing a raw vid was never capable of live-following a moving survivor either - the
  marker would have stayed frozen at their spawn position all round even without the crash).
  *(client only)*

## [1.8.81] - 2026-09-06

### Changed
- **Hunter and Infected arena editors split into Settings/Spawns(/Waypoints) tabs**, matching the
  race editor's own already-established Settings/Waypoints/Starts split instead of scrolling
  gameplay settings and spawn-point placement together in one long view. Infected gets
  Settings/Spawns; Hunter gets Settings/Spawns/Waypoints (hunter/prey spawns and respawn hubs
  under Spawns, the route under its own Waypoints tab). Editing itself is unchanged - this only
  reorganizes how the editor is laid out. *(client only)*

## [1.8.80] - 2026-09-06

### Fixed
- **Real bug: locked-in Hunter/Infected participants could still swap to a completely different
  vehicle mid-round with zero consequence.** The vehicle-spawn authorization hook only ever
  rejected "clone" and "spawn" (leaving a second vehicle behind), never a normal vehicle-selector
  tile pick ("replace"), which deletes the old vehicle and swaps in a new one instead. A locked-in
  participant can no longer change vehicle at all once the countdown starts, in either mode.
  *(client only)*
- **Real bug: an Infected participant's role paint color, once cleared back to unset, still got
  forced to a hardcoded fallback color instead of actually freeing that role to choose any paint.**
  The vehicle repaint now checks the raw configured color directly and skips entirely when unset,
  rather than falling through to a default; the always-on nametag color (a separate, always-on
  feature) is unaffected and keeps its own default. *(client only)*

### Added
- **Color pickers (Config > Infected Arena's survivor/infected colors) can now be cleared back to
  "unset"** via a small clear button next to the swatch, shown whenever a color is actually set.
  Paired with the fix above, clearing a role's color now genuinely lets that role choose any paint
  of their own instead of being forced to a fallback. *(client only)*

## [1.8.79] - 2026-09-06

### Fixed
- **Corrects 1.8.78's own fix below, which didn't actually address the reported symptom.** Real
  root cause, found from further testing: tagging in Infected requires actual contact, and
  players are deliberately non-ghosted for exactly that reason, so a successful tag always
  coincides with a real, full-force collision against a network-synced remote vehicle. That
  collision can leave the camera visually detached from the vehicle on BOTH sides of the hit -
  fully drivable, camera name/mode unchanged, but the rendered view stops tracking it entirely.
  1.8.78's per-frame check only ever corrected being stuck on a *blocked* camera name (Free/Big
  Map/etc.), which never applied here since the displayed camera name was normal the whole time;
  that check has been removed. Both the tagger and the tagged side now force a real camera
  reattachment (re-issuing the current camera mode) at the exact moment of a successful tag.
  *(client only)*

## [1.8.78] - 2026-09-06

### Fixed
- **Real bug: getting tagged (or tagging someone) in Infected could leave the camera stuck in
  free cam, with no manual camera switch able to reach a working one again, and could also leave
  a just-converted participant unable to tag anyone themselves afterward.** No vehicle recreate is
  actually involved in a plain tag (the repaint only ever does a live color update), so the exact
  native trigger couldn't be pinned down; both symptoms trace back to the same native vehicle
  query (`be:getPlayerVehicle(0)`) going stale around vehicle-attach transitions. Camera
  restrictions are now continuously re-applied every frame while a round is locked in, which
  self-corrects a stuck camera within one frame regardless of what caused it; tag detection now
  falls back to this mod's own vehicle bookkeeping instead of solely that native query, so it
  keeps working through the same stuck window. *(client only)*

## [1.8.77] - 2026-09-06

Client v1.8.77, server v1.8.61. Server-side change in this range needs deploying to the live
server separately; the client is a straight mod update.

### Added
- **New Infected Arena setting: "Hide infected nametags from survivors"** (Config > Infected
  Arena, off by default). Fixes a real bug: an infected participant's nametag was unconditionally
  colored by their role, visible to every viewer, so a survivor could tell exactly who's infected
  just from nametag color alone, trivially defeating the point of the mode. Turning this setting
  on hides an infected participant's whole nametag from survivor viewers specifically; staff,
  spectators, and other infected still see it normally. *(server + client)*

## [1.8.76] - 2026-09-06

### Fixed
- **Real bug: getting tagged (or otherwise respawning) mid-round could leave the camera stuck in
  free cam, with no manual camera switch able to reach a working one again.** A fresh vehicle
  object mid-round (the same respawn this repaint already accounts for) can leave BeamNG's camera
  system pointed at the old, now-destroyed vehicle, which the engine falls back to free cam for;
  nothing was re-targeting the camera at the new object afterward. Camera restrictions are now
  re-applied and reset the moment the new vehicle appears. *(client only)*
- **Real bug: the release-freeze delay at round start had no indicator at all.** Survivors and
  infected each freeze briefly at GAME start (the infected's built-in head start for survivors),
  but a held participant had no way to tell they were frozen on purpose rather than stuck. The HUD
  now shows "Held, released in Xs" for as long as the hold lasts. *(client only)*
- **Real bug: a participant's role color (Force role paint) only became visible once the
  countdown ended, instead of during it**, even though roles are already assigned and known the
  moment the countdown begins. Colors are now applied at countdown start. *(client only)*

## [1.8.60] - 2026-09-06 (server only, TEMPORARY)

Server v1.8.60. No client changes.

### Changed
- **TEMPORARY, for 2-player testing:** Infected's minimum participant count lowered from 3 to 2
  (`services_infected.MINIMUM_PARTICIPANTS`), so a 2-player lobby can actually reach GAME instead
  of being permanently blocked by the floor described in 1.8.75 below. Revert to 3 once real
  3+-player testing resumes; this is not meant to ship as a permanent lower floor. *(server only)*

## [1.8.75] - 2026-09-06

Client v1.8.75, server v1.8.59. Server-side change in this range needs deploying to the live
server separately; the client is a straight mod update.

### Fixed
- **Real bug: Infected never actually started even after both players readied up**, showing
  "Starting in 0s" that just sat there forever. Infected requires a real minimum of 3
  participants (Hunter's own floor is 2), so a 2-player lobby can never leave LOBBY no matter how
  long everyone waits, but the UI's countdown badge had no way to know that floor existed and
  happily ticked down to 0 regardless. The lobby now tells the client its actual minimum
  participant count, the countdown badge only shows once there are actually enough people to
  start, and a "Need more players to start (2/3)" message explains the wait instead.
  *(server + client)*

## [1.8.74] - 2026-09-06

### Fixed
- **Real bug: opening the Legacy Import preview (Hunter, Infected, or Races) crashed with
  "results.filter is not a function" whenever the scan found nothing to import.** An empty scan
  result is correctly sent from server to client as a JSON array, but the client then re-forwards
  it to the UI through BeamNG's own native `guihooks` bridge, a second, separate JSON encode pass
  that can't tell an empty Lua table was meant to be an array and turns it into a plain object
  instead. The UI's own "nothing to import" guard checked `results.length === 0`, which is
  `undefined` (not `0`) on a plain object, so it fell through to `.filter()` on a non-array and
  threw. All three preview handlers now check real arrayness first. *(client only)*

## [1.8.73] - 2026-09-05

### Fixed
- **Real bug: parked traffic vehicles spawned, and stayed, with their headlights on at night.**
  `automaticLights.lua` has no way to tell a parked car apart from moving traffic, both are the
  same `simple_traffic` model and `isAi` alone doesn't distinguish them: its periodic day/night
  sweep force-set headlights on every AI vehicle in the world, parked ones included, and a second,
  separate spot (its per-vehicle spawn hook) applied the player's own "Automatic Lights" preference
  to every vehicle this client spawned, again with no distinction between the player's own car and
  an AI one. The sweep now excludes traffic's own parked set, and the spawn hook now only ever
  touches the vehicle the player is actually driving. *(client only)*

## [1.8.72] - 2026-09-05

### Fixed
- **Traffic could still land a vehicle overlapping another one, mostly in multiplayer.** The
  spawn-point search already rejects any point within 15m of a known vehicle (further ahead of a
  fast-moving one), but that check runs before the point gets snapped to a random lane, and every
  connected player spawns their own traffic independently, so a spot that looked clear on one
  client can already be filled by another player's just-spawned vehicle before it network-syncs.
  The actual final position is now re-checked immediately before committing to it, and simply
  discarded (the existing retry loop tries again) rather than used, on a miss. *(client only)*

## [1.8.71] - 2026-09-05

### Fixed
- **Real bug found in live multiplayer testing: traffic vehicles braked to a stop the instant they
  spawned.** Traffic is spawned directly via `spawn.spawnVehicle` and then given
  `setAIMode("traffic")`, which only tells a vehicle's own vlua AI which personality to run.
  Actually driving it (route, speed target, steering, every frame) is native `gameplay_traffic.lua`'s
  job, and that logic only ever runs for vehicles registered into that module's own internal
  tracking via its `insertTraffic` call, which is also the only thing that flips its internal state
  from "off" to "on" in the first place. Spawning outside its own `activate()`/`spawnTraffic()` flow
  skipped that registration entirely, so every traffic vehicle had an AI mode set with nothing ever
  actually driving it. Each spawn now also registers itself the same way native's own `activate()`
  does per vehicle, so the vehicle actually gets driven from the moment it lands. *(client only)*
- **Real bug: `beamjoy_nametags`' per-frame update was the single largest source of garbage
  collection pressure in the mod**, showing up as the reported "massive lag while moving the mouse"
  and intermittent stutter, worse the more vehicles were in play (traffic included). It rebuilt a
  whole throwaway list through two freshly-allocated closures and a full extra array copy every
  single frame; both branches now use a plain loop with the exact same filtering logic and zero
  per-frame allocation. *(client only)*

## [1.8.70] - 2026-09-02

### Fixed
- **Infected's role-color repaint didn't survive a mid-round `reload_vehicle`.** Ordinary
  reset/recover keeps the same vehicle object, so the live paint override `enableColors` applies
  already survived those with no extra work (Infected deliberately has no reset penalty at all,
  unlike Hunter, so nothing here needed to hook resets themselves). A full reload is different: it
  creates a genuinely new vehicle object with none of that override and no snapshot of its own
  default color either. `onBJVehicleInstantiated` now also fires during `GAME` (previously
  early-returned for any state but `COUNTDOWN`), re-snapshotting and reapplying the current round's
  role color to a freshly-reloaded vehicle the same way a fresh round start already does.
  *(client only)*

## [1.8.69] - 2026-09-01

### Added
- **Infected's `enableColors` now actually repaints vehicles**, the one piece v1.8.68 shipped
  stored/exposed in the UI but never applied. Every participant's own client force-repaints its
  own vehicle (all 3 paint slots) to the current role's flat color at round start, and again the
  instant a survivor gets tagged, via the same `beamjoy_vehicles.paint()` call (and therefore the
  same BeamMP paint sync) traffic's own livery randomization already uses, so the repaint reaches
  every other player normally. The original color is restored the moment the round ends or the
  player leaves.

### Fixed
- **Real bug caught before it shipped further: the color-format mismatch this repaint work
  surfaced.** `<bj-color-picker>` only ever speaks hex strings, but the arena's `survivorColor`/
  `infectedColor` settings are plain `{r, g, b}` objects everywhere else in this codebase (what
  Lua's `BJColor` actually is). The arena editor's defaults panel now converts at its own edge
  (`services/settings.js`'s own identical `rgbToHex`/`hexToRgb` boundary conversion for nametag
  colors, reused via `beamjoyStore.utils`), and the client-side color lookup normalizes a
  plain `{r,g,b}` table (no metatable, since nothing server-sent ever reconstructs `BJColor`'s own
  methods) into a real `BJColor` instead of assuming one arrives ready-made.
  - Also fixed the snapshot source for the restore-on-round-end above: `beamjoy_vehicles.
    getFullConfig(veh).paints` is empty for the common case of a vehicle using its `.pc` file's own
    baked-in colors with no explicit runtime override recorded, which would have made the restore
    silently do nothing for most players. Reads the vehicle's real live color fields
    (`veh.color`/`colorPalette0`/`colorPalette1`) instead, the same snapshot source the standalone
    community "Outbreak" mod uses for this identical temporarily-recolor-then-revert case.
  *(client only)*

## [1.8.68] - 2026-09-01 (server v1.8.58)

### Added
- **Infected mode**, a new gamemode alongside Race and Hunter: a lobby of survivors (green
  nametags) starts with a random subset already infected (red nametags), who spread the infection
  by touching a survivor's vehicle; survivors win by outlasting a host-configurable round timer,
  infected win once every survivor is caught. Built as a close structural mirror of Hunter
  (`services/infected.lua` + `services/infectedGrid.lua` server-side, `infected.lua` +
  `infectedRunner.lua` client-side), reusing its exact LOBBY/COUNTDOWN/lock/freeze-release/
  restriction conventions rather than inventing a new shape, but trimmed to what Infected actually
  needs: no vehicle-pool/respawn-penalty/reveal system, and a genuinely new client-side two-tier
  proximity tag-detection loop (coarse cull every slow-tick, precise bounding-radius check every
  frame, deduped so a held touch doesn't spam the server) since Infected's win condition has no
  equivalent in Hunter's own waypoint-chase design.
  - Full UI: an in-world arena editor (survivor/infected spawn points, built on the same shared
    point-list-editor toolkit Hunter's own arena editor uses), a lobby/join window with live
    roster and per-infected tag counts, countdown and in-round HUD overlays, and a start-options
    panel (starting infected count, round length, asymmetric release delay, optional forced
    role-color repaint).
  - **Legacy BeamJoy Free (BJI) import**: reads the exact same `<map>_hunter.json` files Hunter's
    own importer already reads (BJI stores both modes' spawn points in that one file), a new row
    next to Hunter's own in Config > Core > Legacy Import.
  - New `EditInfectedArenas` permission (mod rank by default), gating both arena edits and the
    legacy import row, mirroring `EditHunterArenas` exactly.
  - One deliberate departure from BJI: a genuine host-configurable round timer for survivors to
    win by outlasting, since neither BJI's own client reference nor the standalone community
    "Outbreak" mod this design was cross-checked against expose one, and a mode where the only way
    to end is every survivor eventually getting caught felt like a real gap.
  - **Not yet wired up**: `enableColors`' vehicle-repaint behavior is stored and exposed in the UI
    but not yet applied client-side (nametag role-coloring works unconditionally regardless; only
    the optional flat vehicle-paint override is the deferred part). Untested against the real
    engine (no BeamNG access from this environment) : this is careful, closely-mirrored code
    against an already-shipped Hunter implementation, not confirmed-working via actual play yet.
    *(client + server, server needs deployment)*

## [1.8.67] - 2026-08-31

### Added
- **Race Share Codes.** The race editor (Config > Races) now has "Copy Share Code" and "Import
  from Code" buttons. Export serializes the currently-open race (name/mode/loopable/sectors/
  branching/gates/start positions/defaults, not id/author/leaderboard, and not any vehicle
  restriction capture since that's local to the exporting server), rounds every number to 3
  decimal places, gzips the compact JSON, base64-encodes it behind a `BJRACE1:` prefix, and copies
  the result to the clipboard entirely client-side (native `CompressionStream`/`btoa`, no bundled
  library). Import decodes a pasted code the same way and replaces the editor's in-progress race
  with it (confirming first if there's anything unsaved worth losing), but nothing about the
  imported data is trusted any further than a race authored from scratch would be: it still has to
  go through the existing `sanitizeRace` validation server-side the moment it's actually saved, no
  server-side change was needed for this at all. Scoped to races only for now, per the original
  design note; Hunter arenas weren't extended to this.

## [server 1.8.57] - 2026-08-30

### Fixed
- **Same "increments of 10m" gap as revealProximityDistance (server 1.8.56), found on the other
  two fields that make the same promise.** Searched the whole locale file for every tooltip
  promising a specific increment; `huntedResetDistanceThreshold` and `hunterNametagFadeDistance`
  are the only other two ("Increments of 10m."), and both had the exact same issue: their
  `services/hunter.lua` and `services/hunterGrid.lua` resolve steps only ever floored the value
  (at 0, since unlike revealProximityDistance both explicitly allow 0 to mean "disabled" per their
  own tooltips), never rounded it to 10. Both now round to the nearest 10, floor unchanged at 0.
  Other sliders with a non-1 step (`huntedStuckDistance` at 0.1, `gridTimeout` at 10 in both
  Hunter and Races) don't make an explicit increment promise in their own tooltips, so they're not
  the same class of bug and were left as-is. *(server only, needs deployment)*

## [server 1.8.56] - 2026-08-30

### Fixed
- **Real bug: Hunter arena's reveal distance wasn't actually guaranteed to be in 10m increments.**
  The Config UI's `bj-slider` widget for it (min 10, step 10) does correctly snap to 10m while
  actively dragging or typing in it (its own tooltip promises "Increments of 10m"), but that's
  purely a client-side widget behavior. The actual value used by gameplay resolves through
  `services/hunter.lua` (arena defaults) and `services/hunterGrid.lua` (per-session start
  overrides), and both only ever clamped it to a floor of 1 (`math.max(1, ...)`) with no rounding
  to 10 at all. Any value saved before that slider behavior existed, or set through any other
  path, silently kept whatever precision it already had and got used exactly as-is by the real
  proximity check (`hunterRunner.lua`'s `nearestHunterDist <= settings.revealProximityDistance`).
  Both resolve steps now round to the nearest 10 (floor raised to 10 to match the slider's own
  minimum) instead of just flooring at 1. *(server only, needs deployment)*

## [1.8.66] - 2026-08-30

### Fixed
- **Real bug: parked vehicles still ended up in the middle of the road after v1.8.65's spawn-time
  fix, for larger parked amounts (e.g. 10/player).** The actual cause was never at spawn time; it
  was `onRubberbandTick`, the moving-traffic relocation tick. A parked vehicle is still
  `simple_traffic` by model name, so the instant each one individually finishes registering
  (`onBJVehicleInstantiated`, well before the whole `"autoParking"` batch finishes) it's
  `isAi=true` and lands in `M.vehs` too, exactly like moving traffic. `M.onVehicleGroupSpawned`
  only claims the *entire* batch into `M.parkedVehs` once `core_multiSpawn.spawnGroup`'s own
  async job is completely done, and `updateVehs`' own `M.vehs`/`M.parkedVehs` reconciliation only
  runs at specific trigger points (settings changes, `BJReady`), not every tick. With a large
  batch (10 per player) taking a few seconds to spawn and `onRubberbandTick` firing roughly once a
  second, an early-registered parked vehicle could sit in `M.vehs`, unclaimed, long enough for a
  tick to treat it as moving traffic and teleport it via the road-graph spawn search instead of
  leaving it at its parking spot. `onRubberbandTick` now filters `M.parkedVehs` out of its
  candidate list directly (instead of trusting `M.vehs` to already be clean) and skips entirely
  while a parked batch is actively spawning (a timed flag, cleared early once
  `M.onVehicleGroupSpawned` confirms the batch actually finished, with a 15s ceiling as defense in
  depth against the same permanently-stuck-flag class of bug fixed for `spawnLock` earlier).
  *(client only)*

## [1.8.65] - 2026-08-30

### Fixed
- **Parked vehicles still occasionally spawned on the road after v1.8.63/v1.8.64's spot-count
  clamp.** Clamping the requested amount to a spot count found beforehand still left
  `gameplay_parking.setupVehicles` free to run its own internal `getRandomParkingSpots` search a
  second time when actually spawning, moments later. That second search can disagree with the
  first (map/vehicle state can shift between the two calls, or `filterParkingSpots`' own
  randomization can select a different subset), and if it comes up short, `setupVehicles` still
  falls back to `core_multiSpawn.spawnGroup`'s generic `"roadBehind"` mode exactly like before.
  `updateParkedVehs` no longer calls `setupVehicles` at all: it builds the spawn transforms
  directly from the exact spots already confirmed by its own check, and calls
  `core_multiSpawn.spawnGroup` itself (the same lower-level call `setupVehicles` makes
  internally, and the same `"autoParking"` groupName `gameplay_parking`'s own
  `onVehicleGroupSpawned` listens for to register the result into its own tracking), removing the
  second search, and the race, entirely. *(client only)*

## [1.8.64] - 2026-08-30

### Fixed
- **Real bug: v1.8.63's own parking-spot check regressed parked vehicles to never spawning at
  all.** `gameplay_parking.getRandomParkingSpots` bails out to an empty list
  (`if not sites then return {} end`) instead of loading that data on demand the way
  `setupVehicles` does; unlike `setupVehicles`, it never calls native's own `loadSites()` itself.
  `updateParkedVehs`' new pre-check called it directly, so on a fresh connect (before anything
  else had triggered a load) every request saw zero spots and clamped to 0, silently disabling
  parked vehicles entirely instead of just avoiding the road-placement fallback. Now calls
  `gameplay_parking.getParkingSpots()` first (its own `if not sites then loadSites() end` is
  exactly what native's own tooling relies on to trigger this), which guarantees `sites` are
  loaded before the real spot-count check runs. *(client only)*

## [1.8.63] - 2026-08-30

### Fixed
- **Real bug: parked vehicles spawning in the middle of the road.** Native's own
  `gameplay_parking.setupVehicles` only builds real parking-spot placements when its own internal
  search finds at least as many usable spots as requested (`if psList[amount] then transforms =
  {...} end`); short of that, it doesn't reduce the count or skip spawning, it silently falls
  through to `core_multiSpawn.spawnGroup`'s generic `"roadBehind"` placement mode instead, putting
  every vehicle in that batch along the road rather than at an actual parking spot. This happened
  on any map with fewer usable parking spots nearby than the requested parked amount.
  `updateParkedVehs` now checks the actual usable spot count first, via
  `gameplay_parking.getRandomParkingSpots` with the exact same filters `setupVehicles` uses
  internally, and clamps the request to it, so the request never crosses into that fallback path.
  *(client only)*

## [1.8.62] - 2026-08-30 (server v1.8.55)

### Added
- **License plate controls for traffic**, ported from Agent's Traffic Tool and scoped to the parts
  of it that don't require detecting a specific third-party plate mod: front plate usage
  (Normal/None/Random), plate shape (native US square / EU wide, swapped via each config's own
  `_licenseplate_F/R_US`/`_EU` alternate parts), and a plate design dropdown. The design list is a
  real scan (`FS:findFiles` + jbeam parse over `/vehicles/common/` for any part tagged
  `licenseplate_design_2_1`), the same method Agent's own tool uses, not a preset list, so it stays
  accurate as new plate-design content gets installed. Shape intentionally stops at native US/EU:
  unlike design, a plate *shape* is a genuinely different jbeam part per mod, not a different skin
  of the same slot, so there's no way to discover a new shape by scanning, only by hardcoding a
  specific mod's naming scheme the way Agent's own tool does per-shape; going beyond native US/EU
  would mean maintaining that same kind of mod-specific list. Implemented by loading each spawned
  vehicle's base `.pc` config, mutating its `parts` table, and passing the resulting table (rather
  than a file path) to `spawn.spawnVehicle`, which native's own `spawn.lua:setVehicleObject`
  already supports (serializing a table the same way it would read one from disk) - confirmed by
  reading the engine source, not assumed. Applies to moving traffic only; parked vehicles spawn
  through native's own separate `gameplay_parking` pipeline, which doesn't offer the same hook.
  *(server-side services/traffic.lua and services/config.lua changes need deployment)*

## [1.8.61] - 2026-08-30 (server v1.8.54)

### Added
- **Per-source rarity weighting for traffic.** Config -> Traffic's model list now shows a Rarity
  slider (0-100%, plus Rare/Medium/Common quick-set buttons, matching Agent's own Traffic Tool
  convention) next to each selected source once more than one is selected. `createGroup` now picks
  a source (raw model or vehGroup) weighted by this value first, then a config uniformly within
  that source, instead of pooling every config from every source together where a large pack (e.g.
  128 configs) would dominate a small one (e.g. 5) purely by config count. Defaults to 100
  (Common) for any source without an explicit weight, so nothing goes quiet unless deliberately
  turned down. *(server-side services/traffic.lua and services/config.lua changes need deployment)*

## [1.8.60] - 2026-08-30

### Fixed
- **Real bug: traffic content from a vehGroup whose model name doesn't contain "traffic" (e.g.
  SimpleNG's SNG_120a, SNG_510, ...) broke traffic entirely once spawned.**
  `beamjoy_vehicles.lua`'s `isAi(model)` decides whether a spawned vehicle counts as AI-controlled
  traffic purely by checking whether its model name contains the substring "traffic"; it has no
  idea a vehGroup even exists. For a model that doesn't follow that naming convention,
  `registerVehicle` misclassified the spawn exactly like the local player spawning their own car:
  it left `playerUsable` true, force-exited free cam, applied respawn protection to a car nobody
  is driving, and attributed local ownership to it, which is why it showed an orange "You"
  nametag. Separately, `traffic.lua`'s own spawn loop waits for the just-spawned vid to land in
  `M.vehs`, which only happens via the same `isAi` classification, so with it wrongly false that
  wait span forever, leaving the loading overlay up and (more seriously) leaking `spawnLock = true`
  forever, which permanently blocked every later traffic setting change from taking effect until a
  restart. Added `beamjoy_vehicles.markVehicleAsAi(vid)`, a per-vid override any spawner can call
  immediately after spawning a vehicle it knows is meant to be AI regardless of its model's name;
  `traffic.lua` now calls it right after every traffic spawn. Also bounded the spawn loop's own
  wait to 10s as defense in depth, so any future gap of the same shape fails gracefully (releasing
  `spawnLock`) instead of wedging the whole traffic system again. *(client only)*

## [1.8.59] - 2026-08-30 (server v1.8.53)

### Added
- **Parked vehicles and population/region "Smart Selection" for traffic.** Two additions to the
  Config -> Traffic panel, both requiring the server-side update too (v1.8.53):
  - **Parked vehicles**, sourced exclusively from stock simple_traffic's own dedicated "_parked"
    configs (e.g. `bastion_base_parked.pc`), which `beamjoy_vehicles`' regular config scan
    deliberately excludes. Placed via native's own `gameplay_parking` extension, using real
    hand-authored parking-spot markers on the map, not the road-graph search moving traffic uses,
    so they won't appear on maps without that data, same as native single-player. Gets its own
    independent amount/max-per-player budget and per-player server-side balancer (mirroring the
    existing moving-traffic one, generalized into a shared `computeBalancer` helper server-side),
    separate from the moving-traffic total so it doesn't compete for the same slots. Unlike moving
    traffic, `gameplay_parking.setupVehicles` has no incremental "spawn N more" primitive, so a
    parked-count change always fully replaces this client's own current parked set rather than
    diffing it.
  - **Smart Selection**, a toggle mirroring native's own "Smart Selection" traffic setting:
    weights which config gets picked by each stock config's real `Population`/`Region` metadata
    (e.g. `info_bastion_base.json`: `{"Population":10000,"Region":["northAmerica"]}`), instead of
    picking uniformly at random, biasing toward whatever's actually common for the current map's
    own region. Only appears in Config when `simple_traffic` is the sole selected traffic source,
    since third-party vehGroups/models generally don't carry that same metadata; applies to both
    moving and parked vehicle selection. *(server-side services/traffic.lua and services/config.lua
    changes need deployment to the live server)*

## [1.8.58] - 2026-08-30

### Fixed
- **Real bug: vehGroup traffic bundles added in v1.8.57 never showed up for BeamMP server mods
  (Resources/Client), only for mods already active at game boot.** `scanVehGroups()` only ran once,
  from `traffic.lua`'s own `onInit`, which fires at GE extension load, before a BeamMP server mod
  (like a Resources/Client traffic pack) has necessarily been downloaded and mounted by
  `MPModManager` during the actual connection. `beamjoy_vehicles` already solves the identical
  problem for its own vehicle/config scan via a custom `onBJVehicleModChanged` event
  (`ge/extensions/mods.lua`, hooked into `MPModManager.onModActivated`/`onModDeactivated`), but
  `traffic.lua` was never wired into it. Added an `onBJVehicleModChanged` handler that rescans
  vehGroups, so a server-provided traffic pack's groups now appear once it actually mounts instead
  of only if it happened to already be active before the game finished loading. *(client only)*

## [1.8.57] - 2026-08-30

### Added
- **Support for native BeamNG "Vehicle Group" (`*.vehGroup.json`) traffic bundles.** BJS's traffic
  system previously only picked spawns from raw model names configured in Config -> Traffic
  (`M.data.models`), scanning every config a whitelisted model happens to have. It had no support
  at all for `.vehGroup.json` files, BeamNG's own format for a curated, named list of specific
  `{model, config, paintName}` combos (used e.g. by third-party regional/themed traffic packs that
  reuse a shared model like `simple_traffic` with only a subset of its configs, rather than
  shipping a whole new model). `traffic.lua` now scans `/vehicleGroups/**/*.vehGroup.json` at init
  (mirroring native's own `trafficUtils.lua:getTrafficGroupFromFile` discovery convention) and
  lists each discovered group as an extra selectable entry in the existing Config -> Traffic
  models list, prefixed internally so it can't collide with a real model name; no changes needed
  to the Config UI itself, since it already treats that list as a generic key/label multi-select.
  Selecting a vehGroup is additive: its curated entries become one more pool the random spawn pick
  draws from, alongside whatever raw models are also selected, and an explicit non-"random"
  `paintName` in a vehGroup entry now overrides the primary paint slot instead of always
  re-randomizing it. *(client only)*

## [1.8.56] - 2026-08-30

### Fixed
- **Reduced remaining pop-in after v1.8.55.** `getNewRandomSpawn` computed `targetDist` (the
  point past which `findSafeSpawnPoint`'s search stops requiring a candidate be hidden from the
  camera) as 25% into the speed-scaled min/max search band. Native's own call site for this exact
  function uses the band's midpoint instead (`clamp(lerp(minDist, maxDist, 0.5), 120, 500)`), so
  BJS was giving up on requiring a hidden spawn spot noticeably sooner than native itself does with
  the same underlying search. Matched native's midpoint convention. Some residual pop-in on long,
  unobstructed straight roads is inherent to any on-demand spawn system and can't be fully
  eliminated without a much larger vehicle budget or a genuine dormant vehicle pool, which BJS
  doesn't have (each traffic vehicle is a real BeamMP-synced entity, unlike native's local-only
  pool). *(client only)*

## [1.8.55] - 2026-08-30

### Fixed
- **Traffic still sparse and now also popping in visibly at speed, after v1.8.53/v1.8.54.** Root
  cause was the spawn-point search method itself: `getNewRandomSpawn` called
  `trafficUtils.findSpawnPointRadial` directly, a raw "somewhere within a ring" search that can
  land a vehicle on any nearby road segment, including one behind the player, a side road, or one
  that curves into direct view around a bend or over a rise. BeamNG's own native traffic never
  uses that function for its actual live spawn maintenance; it uses `findSafeSpawnPoint`, which
  tries a route generated along the road graph ahead of the player's travel direction first, and
  only falls back to a radial search if no point on that route validates. Both methods share the
  same camera-occlusion check (a candidate must be hidden from view unless past a target distance,
  which BJS sets to only ~25% into its speed-scaled min/max band), but without route-ahead
  placement, most candidates fell outside that narrow hidden window and could pop straight into
  view, while cars placed on unrelated nearby roads were simply never driven past. Switched
  `getNewRandomSpawn` to call `findSafeSpawnPoint` instead, matching what native traffic actually
  uses. *(client only)*

## [1.8.54] - 2026-08-30

### Fixed
- **Real bug: AI traffic still stayed sparse at high speed after v1.8.53's spawn-direction fix.**
  Two compounding issues in `onRubberbandTick`: (1) the server only fires a
  `trafficRubberbandTick` event to a given player at most once per second (`onSlowUpdate`,
  round-robined across players who own traffic), and the client only rubberbanded a single
  out-of-range vehicle per tick, no matter how many actually needed it; at 100+ mph a player can
  leave several owned traffic vehicles beyond max distance in the same second, but only one got
  repositioned, leaving the rest invisible out of range for multiple seconds. (2) the "pick the
  furthest vehicle" selection was dead code: its `distance` accumulator was initialized to `0` and
  only updated via `if dist < distance`, but `dist` (a max-distance value) is always positive, so
  the condition was never true and every candidate tied at `0`, making the "sort by furthest
  first" pick effectively arbitrary. Now rubberbands every vehicle that's out of range in a single
  tick instead of one, and drops the broken distance-sort entirely since it's no longer needed.
  *(client only)*

## [1.8.53] - 2026-08-30

### Fixed
- **AI traffic felt sparse while driving, fine while parked.** `traffic.lua`'s spawn placement
  (`getNewRandomSpawn`) always called `findSpawnPointRadial` with `pathRandomization = 1`
  (fully random road direction), regardless of the observing player's speed. Compared against
  BeamNG's own native traffic system (`gameplay/traffic.lua`), which scales that same parameter
  down as speed increases so spawns get biased ahead of the player's travel direction, BJS never
  carried that scaling over, even though its own code comments cite the native functions it was
  modeled on. Combined with `getMinMaxDistFromPlayer`'s existing min/max spawn-distance band
  widening at speed, spawns kept landing uniformly all around the player at any speed, so most of
  the fixed traffic budget (`total`/`maxPerPlayer`) ended up behind or beside the player and was
  never actually driven past, reading as "traffic disappeared" once moving. Added
  `getPathRandomization(speed)`, mirroring the existing `getMinMaxDistFromPlayer` speed-scale
  convention (1 at 20 km/h and below down to 0.15 at 200 km/h and above), and wired it into both
  `getNewRandomSpawn` origin branches. *(client only)*

## [1.8.52] - 2026-08-29

### Fixed
- **Real bug: "random" grid placement never teleported anyone to their start position.**
  `beginCountdown`'s random branch shuffled the participant list via `table.shuffle`, which
  deep-CLONES its input (`table.clone` all the way down) before shuffling, so the slot-assignment
  loop wrote every `startPosition` onto throwaway copies while the real session participants
  never received one. Each client then hit raceRunner.lua's "no start position to teleport to"
  fallback and stayed wherever it was. Deterministic/manual modes were unaffected (`values()`
  rebuilds the array but keeps real references; no clone involved). Now shuffles in place with a
  plain Fisher-Yates over the values array. Verified under the server-side test harness: the
  regression test asserts every REAL participant record ends countdown holding a distinct grid
  slot, and fails on the previous code exactly as reported. *(server only, needs deployment)*

## [1.8.51] - 2026-08-29

### Fixed
- **Real bug: manual grid-slot assignment (v1.8.50) never actually applied.** Picking a new slot
  in the lobby's per-player dropdown showed the change for about a second, then reverted, with or
  without a collision. Root cause was client-side, in `bj-select`'s ng-change plumbing (this was
  the first consumer of it): the component invoked its `&` callback with a positional argument,
  which Angular `&` bindings ignore, so the caller's expression read the slot back off its own
  two-way-bound `player.gridSlot`, which still holds the OLD value at the instant ng-change
  fires (the binding's write-back to the parent scope runs later in the digest). The client
  therefore sent the player's current slot to the server, which correctly treated "already on
  that slot" as a no-op, and the once-a-second lobby status tick then repainted the authoritative
  (unchanged) state: exactly the observed show-then-revert. Server-side placement logic
  (seeding, swap, free move, countdown assignment) was verified correct under a test harness,
  including 0-based player IDs and float-typed wire arguments. Fixed by having `bj-select` expose
  the freshly picked value to its ng-change expression as a named local (`value`) and sending
  that; also `track by player.playerID` on the lobby player list so those rows (and an open
  dropdown) survive the once-a-second status pushes instead of being torn down and rebuilt every
  tick. *(client only, no server changes)*

## [1.8.50] - 2026-08-28

### Added
- **Race grid placement strategies**, contributed by Bytestorm5 via
  [PR #1](https://github.com/foodcache3/BeamJoy-Revived/pull/1) (originally opened and tagged
  v1.8.48-v1.8.50 upstream; renumbered here to 1.8.50-1.8.52 to land after this fork's own
  v1.8.48/v1.8.49 below, which used those same numbers for unrelated work first). How starting
  slots are assigned when a race's countdown begins is now a real, host-configurable choice
  (per-start option in the start panel, per-race default in the race editor's Settings section,
  only shown for multi-slot races): **Join order** ("deterministic") places players in the order
  they joined the lobby, host first; **Random** (the new default) shuffles the field; **Manual**
  lets the host assign each player's slot from the lobby player list (a dropdown per player,
  visible to the host while the lobby is open; picking a slot someone else holds swaps the two, so
  a full grid can be freely rearranged; everyone else sees their assigned slot number next to each
  name). Previously there was no policy at all: slots followed `pairs()` iteration order over the
  participants table (keyed by playerID), i.e. roughly server-connection order by accident and
  formally arbitrary, which is also why "Random" rather than the old behavior is the new default,
  nothing reproducible existed to preserve. Manual assignments are auto-seeded join-ordered so the
  host only has to touch what they want changed, and the countdown falls back to filling free slots
  in join order for anyone left unassignable (defensive only; the lobby always maintains a complete
  assignment). *(client + server, needs deployment)*

## [1.8.49] - 2026-08-29

### Fixed
- **Real bug: a hard game crash (native C++ crash, not a catchable Lua error) could happen right
  after a race ends.** Confirmed from a user-supplied `beamng.log`: the crash landed inside the
  engine's own vehicle-construction code (`finishConstructionGESide`), immediately after another
  player's vehicle had just been destroyed, right as `raceRunner.lua`'s `restoreSavedVehicle()`
  synchronously spawned the player's own pre-race car back in, from inside a network-message
  handler mid-frame. Matches the same "let the engine settle first" issue class already found and
  fixed elsewhere in this file for reset-teleports: triggering another native vehicle spawn while
  the engine is still mid-way through processing a prior vehicle event can crash it outright.
  Deferred the actual spawn by one short async tick so the engine has a chance to finish first,
  same pattern already used for that teleport fix. *(client only)*

## [1.8.48] - 2026-08-29

### Fixed
- **Real bug: nametag rendering could crash with a FATAL LUA ERROR spam right after connecting to
  a server.** `nametags.lua` had four call sites that indexed `beamjoy_players.getSelf()` directly
  (`.playerName`/`.playerID`), assuming it always returns the local player's own record. For a
  short window right after connecting, before the server's own player-list push has landed,
  `getSelf()` legitimately returns nil, while other players' vehicles can already be drawing
  nametags every frame. That produced a repeating "attempt to index a nil value" error at
  `nametags.lua:113` (and the other three call sites), tens of times a second until the player list
  arrived, confirmed in a user-supplied `beamng.log`. Fixed by treating "self not loaded yet" as
  "not self" at each call site instead of indexing nil. *(client only)*

## [1.8.47] - 2026-08-27

### Changed
- **Repo renamed to BeamJoy-Revived** (github.com/foodcache3/BeamJoy-Revived), to distinguish this
  fork from the original BeamJoy Sandbox it started from. Updated the in-game Settings window's
  GitHub link and the README's title/download link to match. Internal naming (`beamjoy`, `BJ`/`BJS`
  throughout the codebase) is unchanged; this is a repo/branding-only update. *(client only, no
  server changes)*

## [1.8.46] - 2026-08-27

### Fixed
- **Real bug: `west_coast_usa_races.json`'s bundled content had a trailing comma before its
  closing bracket, making it invalid JSON.** Confirmed severity, not just a west_coast_usa
  problem: `seedBundledRaces()` loops over every map's bundled file in one pass, and this
  codebase's own JSON parser raises a real Lua error on malformed input rather than returning
  nil/false. Left unguarded, that error propagated all the way up through `services_races.onInit`,
  which calls `seedBundledRaces()` immediately before its own `loadData()` call in the same
  function body ; an uncaught error partway through aborts the rest of that function too, so
  `loadData()` never runs and the current map's actual races silently never load into memory at
  all on that boot, not just west_coast_usa's bundled races going unseeded. Fixed the file itself,
  and hardened `dao/main.lua`'s `get()` with a `pcall` around the JSON parse so any future
  malformed file (bundled or admin-authored) fails to load just that one file, logged clearly,
  instead of taking the rest of that boot's initialization down with it. Every other bundled
  race/hunter arena file (149 races, 6 hunter arenas across 12 maps) was checked against the
  actual save-time validation rules (`sanitizeRace`/`sanitizeArena`) and found structurally clean
  otherwise: no invalid gates/start positions, no hunter arenas below the enable minimums, no
  dangling references to a vehicle preset id that won't exist on a fresh server. *(server only,
  needs deployment)*

## [1.8.45] - 2026-08-27

### Fixed
- **Real bug: the vehicle-next-to-name display added in v1.8.42 never actually showed up anywhere**,
  regardless of solo vs. multiplayer. The Angular templates were updated to display `vehicleModel`,
  but the two client-side functions that actually build the data those screens receive
  (`raceRunner.lua`'s `pushSessionStatus`, feeding the lobby player-list, and `pushRaceInfo`,
  feeding both the Live and Results race info screens, since Results reuses the same payload) each
  hand-pick which participant fields to forward, and neither list included `vehicleModel`, so it
  was silently dropped every time before ever reaching the UI. Found and fixed the identical bug
  in `hunterRunner.lua`'s own equivalent lobby push too. *(client only, no server changes; the
  server side already tracked and sent this correctly)*

## [1.8.44] - 2026-08-27

### Fixed
- **Real bug, same root cause as v1.8.42's height-handle drag fix, one level up: a race gate (or
  a hunter arena point marker) couldn't be clicked to select in the world at all while looking
  steeply upward at it with open sky behind it.** `inputs.lua`'s shared `onBJClick` hook only ever
  fired when its own raycast against real world geometry actually hit something ; looking at open
  sky means that raycast finds nothing, so the hook never fired, and the click-to-select logic in
  `raceEditor.lua`/`pointListEditor.lua` (used by the hunter arena editor's own point-list
  selection) never even ran, let alone with an unusable position. Fixed at both ends: `inputs.lua`
  now fires the hook regardless (`pos`/`distance` simply nil on a miss, which existing hit-dependent
  consumers like the vehicle context menu already handle safely), and gate/point selection no
  longer needs a hit position anyway, since it already does its own ray↔plane / ray↔point math
  against authored world-space positions. The camera-ray math this needs (mouse position -> world
  ray, independent of hitting anything) already existed as a local helper in `raceEditor.lua` for
  the earlier handle-drag fix ; promoted it to `camera.lua` as `camera.mouseRay()` so both editors
  share one implementation. *(client only, no server changes)*

## [1.8.43] - 2026-08-27

### Fixed
- **Real bug: the hunter arena editor's toolbar still didn't stay pinned at the top**, despite
  last round's fix. The CSS added for it targeted the selector `bj-config-hunterarena`, but the
  component is actually registered as `bjConfigHunterArena`, which AngularJS normalizes to the
  custom element `bj-config-hunter-arena` (hyphen between "hunter" and "arena"). The selector
  never matched anything, so none of the pinned/scrolling flex layout rules ever applied. Fixed
  by correcting the selector. *(client only, no server changes)*
- **Real bug: last round's gate height increase (to 30, hard cap 60) only updated the Config
  window's slider.** The in-viewport 3D drag handle used to resize a gate directly in the race
  editor is a separate system (`raceEditor.lua`) with its own hardcoded cap, still at 15 while the
  width handles right next to it were already at 30. Raised to match. *(client only, no server
  changes)*

### Changed
- **Starting a race from the Activities tab now hides every other race in the list** (and the
  open-sessions list) while its start options panel is open, showing only the race being
  configured until Cancel is pressed, instead of leaving the options panel buried inline in a
  long scrolling list of unrelated races. *(client only, no server changes)*

## [1.8.42] - 2026-08-26

### Fixed
- **Real bug, per direct report: a branching, loopable race could be lap-counted by crossing the
  start/finish line, backing up, and crossing it again, with zero real progress in between.** The
  loop-closing bypass added for step-1 gates (making them unconditionally reachable so a race
  doesn't need an explicit backward parents-link) accepted every step-1 crossing regardless of the
  participant's actual position, so two crossings back-to-back both passed it, and the
  already-crossed flag from the first one made the second register as a genuine completed lap.
  Fixed by also requiring `currentGate ~= step` for the bypass: false only immediately after a
  step-1 crossing with nothing else crossed since, which now correctly falls through to the
  normal parents-check and gets rejected as a no-op instead. A real lap (at least one other gate
  crossed since) is unaffected. *(server only, needs deployment)*
- **Hunter/prey spawn-on-roof fix applied to races too.** `setVehiclePositionRotation`'s default
  `cling=true` re-snaps to the nearest surface below via a ray starting 10 units above the target,
  which can land a vehicle on top of a covering structure (an awning, a tunnel ceiling, a roof)
  instead of the actually-authored position if one happens to sit underneath. `hunterRunner.lua`
  already passes `cling=false` at its own spawn-teleport call sites for exactly this reason ;
  `raceRunner.lua`'s three own teleport call sites (grid start, and both last-checkpoint respawn
  paths) never did. All three now do. *(client only, no server changes)*

### Added
- **Hunter arena editor's translate/rotate/snap-to-ground toolbar now stays pinned at the top
  while scrolling**, matching the race editor's own already-established layout. Split out of
  `bjPointListEditor` into a new standalone `bjPointListEditorToolbar` component (both stay in
  sync purely via the same `$rootScope` broadcasts they already used, no direct coupling), since
  the toolbar and the point-list rows needed to live in separate pinned/scrolling regions.
- **A player's currently-selected vehicle now shows next to their name** in the race lobby, the
  Hunter lobby, and both race info screens (Live and Results). The data (`participant.vehicleModel`)
  was already tracked server-side and already reaching the client, just never actually displayed
  anywhere until now.
- **Maximum gate height increased** from 15 (hard cap 30) to 30 (hard cap 60), matching gate
  width's own existing scale.

### Changed
- **"Multiplayer" is now the topmost option** in both the race editor's own defaults section and
  the in-game start-options panel, per direct request: the single most consequential option in
  either screen (solo/private vs a real lobby others can join).
- **Scroll-wheel-to-adjust removed from sliders entirely**, per direct request: scrolling a
  settings page whose cursor happened to pass over a slider silently changed its value along the
  way. Sliders are now purely drag/click/type.
- Version bumped to 1.8.42 (buildversion 2298) on both client and server, `UI_BUILD` kept in sync.

## [1.8.41] - 2026-08-26

### Added
- **Bundled default race/hunter arena seeding now logs what it actually did, per direct request
  ("how can I be sure they'll be applied").** `seedBundledRaces`/`seedBundledHunterArena` (see
  1.8.33) ran completely silently before, the only way to confirm a bundled race/arena actually
  landed was to dig through `BeamJoyData/db/activities/` or the ledger file by hand. Each one now
  logs a clear line to the server console the moment it actually happens: a successful seed, a
  skip because a race/arena by that name already exists on that map, or a validation failure
  (already logged as an error before this, kept as-is). Nothing to see yet since no content is
  bundled, this just makes the next real addition to `bundledContent/activities/` immediately
  confirmable in the console on the boot after you add it and restart. *(server only, needs
  deployment)*

### Changed
- Version bumped to 1.8.41 (buildversion 2297) on both client and server, `UI_BUILD` kept in sync.

## [1.8.40] - 2026-08-26

### Fixed
- **Removed a stray leftover debug `console.log` in `player-line/app.js`** that printed every
  player's name and resolved current-vehicle-owner on every update, cluttering the CEF console
  for every player. Found while investigating a live report (missing teleport options, broken
  spectate-by-name, orange nametag, all for the same player): its output was the evidence that
  actually pinned down the real bug, that player's `currentVehicle` field was never syncing from
  their own client, staying `null` across two full reconnects and multiple vehicle spawns. The
  underlying sync issue itself is still under investigation (needs a log from that player's own
  client to trace further, this client only observes it over the network), this entry is just the
  debug-code cleanup. *(client only, no server changes)*

### Changed
- Version bumped to 1.8.40 (buildversion 2296) on both client and server, `UI_BUILD` kept in sync.

## [1.8.39] - 2026-08-26

### Changed
- **Big Map is now blocked at the real source during a race/Hunter lock, not just its camera.**
  The previous approach only ever blocked the "bigMap" camera NAME via `camera.lua`'s reactive
  poll (one frame late at best, and native code changes the camera directly, a path that wrapper
  never sees at all, so it could only clean up after big map had already started opening). Found
  a much cleaner native hook by reading the installed game's own `freeroam/bigMapMode.lua`:
  `enterBigMap` is the true common funnel every real entry path goes through (the default keybind,
  the quick-access menu's map icon, which calls it directly and bypasses the keybind's own separate
  check entirely, career code), and it already refuses outright if
  `gameplay_missions_missionManager.getCurrentTaskdataTypeOrNil()` returns anything truthy, the
  same check a vanilla mission/scenario already relies on to block big map for itself. That
  function has exactly one caller in the entire game, so `bigmap.lua` now wraps it (same
  wrap/rollback pattern already used there for 3 other native functions) to also return truthy
  while `raceRunner.lua`/`hunterRunner.lua` report a race/hunt lock, covering every entry path at
  once with zero side effects elsewhere. The existing camera-level block stays in place too, as a
  second, independent layer. *(client only, no server changes)*
- Version bumped to 1.8.39 (buildversion 2295) on both client and server, `UI_BUILD` kept in sync.

## [1.8.38] - 2026-08-26

### Added
- **Camera auto-centers when control is handed back after a race/Hunter countdown.** Camera
  control returns to the player a few seconds before the actual start (`CAMERA_RELEASE_SECONDS`),
  and free-looking an orbit camera around during that window used to leave it wherever it was
  rotated once the vehicle actually unfroze, instead of facing forward. New `camera.resetCamera()`
  wrapper (`core_camera.resetCamera(0)`, confirmed against the installed game's own
  `core/cameraModes/orbit.lua`: its `reset()` snaps rotation back to `defaultRotation`, directly
  behind the vehicle) is now called right after both `raceRunner.lua`'s and `hunterRunner.lua`'s
  own `restorePreviousCamera()` restores the player's camera. Safe regardless of which camera mode
  actually ends up active, `core_camera.resetCamera` just delegates to whatever that mode's own
  `reset()` does (or no-ops if it doesn't define one). *(client only, no server changes)*

### Changed
- Version bumped to 1.8.38 (buildversion 2294) on both client and server, `UI_BUILD` kept in sync.

## [1.8.37] - 2026-08-26

### Fixed
- **Real bug, per direct follow-up report with the actual source data attached: the 1.8.36 fix
  didn't resolve it, gates still came in rotated at strange angles, even on a genuinely
  non-branching race.** The real root cause was upstream of the loop-rewiring fixed in 1.8.36:
  `convertLegacyRaceGates` always ignored BJI's own waypoint `rot` for gates outright, deriving a
  direction from the route's own topology instead (a straight chord to this gate's own next
  waypoint). Checked against the reported race's real exported data: BJI's waypoints are
  frequently 60-300m apart on a circuit that curves between them, so a straight chord routinely
  points nowhere near the actual local road heading at the gate itself, by as much as ~90 degrees
  off on that same real race. `rot` (via `quatToFlatDir`, the same helper this file's own
  `convertLegacyStartPositions` and Hunter's own spawn import already trust for the identical
  purpose) is now used directly whenever present ; the old topology-derived heuristic is kept only
  as a fallback for a gate genuinely missing usable rot data. A previously-imported race isn't
  automatically fixed (Legacy Import is non-destructive/additive, and a same-named re-import is
  skipped as a duplicate, not overwritten), delete the affected race first, then re-run Legacy
  Import to get a freshly, correctly-oriented copy. *(server only, needs deployment)*

### Changed
- Version bumped to 1.8.37 (buildversion 2293) on both client and server, `UI_BUILD` kept in sync.

## [1.8.36] - 2026-08-26

### Fixed
- **Real bug, per direct report with a screenshot: the Legacy Import (BJI) race importer's gates
  sometimes came in rotated at strange, skewed angles**, specifically for a loopable race with
  multiple parallel start/finish lanes (e.g. a dual-lane grid, each lane ending at its own
  physically-separate finish checkpoint). The loop-closing rewrite (`convertLegacyRaceGates`,
  which promotes the terminal gate(s) to the new genesis/step-1 so the start/finish line always
  sits at gate 1) used to connect EVERY genesis gate to EVERY terminal, a full bipartite
  cross-product, whenever more than one of either existed, instead of only its own lane's actual
  terminal. `deriveLegacyGateDirections` then averaged each terminal's direction across ALL
  genesis gates as children, including ones never actually reachable from it, pulling a lane's own
  start/finish gate diagonally toward a completely unrelated lane's next checkpoint instead of
  pointing straight down its own lane, exactly the skewed/kite-shaped gates in the report. Fixed by
  only connecting a genesis gate to the terminal(s) actually reachable from it, computed via a
  forward BFS over the original (pre-rewire) parent chain before any parents get rewritten. A
  single-lane loop (the common case) is unaffected either way, since there's only ever one genesis
  and one terminal to connect regardless. *(server only, needs deployment ; re-running Legacy
  Import again picks up the fix for any race still affected, since import is non-destructive and
  additive)*

### Changed
- Version bumped to 1.8.36 (buildversion 2292) on both client and server, `UI_BUILD` kept in sync.

## [1.8.35] - 2026-08-26

### Added
- **"Limit visible gates" now works for branching races too, not just linear ones.** Previously
  forced off outright the moment a race had `branchingEnabled` on: the old computation
  (`visibleGateSet`) was a plain "index + i" walk, which has no defined meaning once a route can
  fork (which branch's "next N" do you even walk?), so the server zeroed the setting and the UI
  hid the toggle entirely for a branching race. `raceMarkers.lua` now has a real branching-aware
  equivalent, `visibleGateSetBranching`: instead of a linear index, it walks the race's actual
  `parents` graph breadth-first, `visibleGateCount` levels deep, unioning every level (built on a
  new shared `branchingStep` helper, mirroring `raceGrid.lua`'s own real crossing-validation rule
  exactly, including the loopable "step 1 is always reachable" exception). Sitting right at a fork
  now shows every alternate fanning out from it, resolving the old ambiguity by showing all
  reachable branches instead of guessing one. The toggle is back in both the race editor's default
  settings and the in-game start-options panel for a branching race. `sectorCount`/`manualSectors`
  remain forced off for branching (that limitation is unrelated and unchanged, index/distance-based
  sector splitting is still genuinely ambiguous once a route forks). *(client and server, server
  needs deployment)*

### Changed
- Version bumped to 1.8.35 (buildversion 2291) on both client and server, `UI_BUILD` kept in sync.

## [1.8.34] - 2026-08-26

### Removed
- **Race "Mandatory stop" (the `stand` gate flag and `stand` respawn strategy) removed entirely.**
  This was always a stub: both `raceRunner.lua` and `raceGrid.lua` carried their own explicit
  "NOT YET IMPLEMENTED" note for it, the data model, editor toggle, and save validation existed,
  but nothing at the actual gate-crossing/respawn level ever enforced a real stop, a stand gate
  behaved exactly like any other checkpoint. Removed rather than finished, per direct request:
  `BJRaceGate.stand`, `RESPAWN_STRATEGIES.STAND`, the editor's per-gate "Mandatory stop" toggle and
  the respawn strategy option, the "(stand)" gate label, the legacy BJI importer's now-pointless
  `stand` field mapping, and the 3 related locale keys across all 13 client locales are all gone.
  `sanitizeRace` now also actively scrubs any stray `stand` flag off a gate the next time its race
  is saved through the editor. A race saved with `respawnStrategy: "stand"` before this update
  falls back to `lastcheckpoint` the next time it's re-saved (sanitizeRace's own existing
  unrecognized-strategy fallback); since the strategy was never actually implemented at runtime,
  this changes nothing about how such a race actually played, only what gets written to disk on
  its next save. *(client and server, server needs deployment)*

### Changed
- Version bumped to 1.8.34 (buildversion 2290) on both client and server, `UI_BUILD` kept in sync.

## [1.8.33] - 2026-08-26

### Added
- **Bundled default races and hunter arenas, seeded automatically, no admin action required.**
  New `Server/BeamJoyServer/bundledContent/activities/` folder ships as part of the mod package
  (empty for now, plumbing only, see its own README.md for the file-naming/schema convention for
  future rounds). On every boot, `dao/bundled.lua` mirrors that folder into a brand-new
  `BeamJoyData/db/bundled/` (always fully overwritten from the package, never admin-edited),
  deliberately kept separate from `BeamJoyData/db/activities/` so shipping or updating bundled
  content can never interfere with an admin's own existing races/arenas. `services/races.lua` and
  `services/hunter.lua` each auto-import anything bundled that hasn't been seeded into a given
  map's live data yet, tracked persistently in a small ledger so a given bundled item is only ever
  considered once, ever: an admin renaming, editing, or deleting their own copy of a seeded race
  or arena afterward is never overwritten or reintroduced on a later restart, and a later mod
  update that adds new bundled content is picked up automatically on the next boot with no
  migration step. Races seed per-map, per-name (a name collision with an existing race is skipped,
  not overwritten); hunter arenas seed only for a map that has genuinely never had one saved at
  all, since a map only ever has one arena. *(server only, needs deployment)*

### Changed
- Version bumped to 1.8.33 (buildversion 2289) on both client and server, `UI_BUILD` kept in sync.

## [1.8.32] - 2026-08-26

### Fixed
- **Race paint picker's swatch list could go stale after a "pool" mode vehicle switch.** 1.8.31
  restricted the in-lobby paint picker to "single" vehicle-restriction races only, over a real
  concern: "pool" mode legitimately lets a racer switch between pool entries via the native
  selector before readying up (`onBJRequestCanSpawnVehicle` authorizes any model/config that's a
  member of the pool), but `currentPaintOptions()`/`pushPaintOptions()` only ever ran once, when
  the picker's own Angular component first mounted, so switching vehicles left it showing swatches
  for whatever model the player used to have. Not dangerous (`setPaint`'s own key lookup is always
  against the CURRENTLY spawned vehicle's real paint list, so a stale key just silently missed
  instead of mis-painting anything), just broken/confusing UX. Fixed at the source instead of
  leaving pool paint disabled: `raceRunner.lua`'s `onBJVehicleInstantiated` now re-pushes fresh
  paint options whenever the player's own local vehicle changes during GRID, so the swatch list
  stays honest across any mid-lobby vehicle change. *(client only, no server changes)*

### Changed
- **Race paint picker re-enabled for "pool" mode races**, now that the stale-swatch-list issue
  above is actually fixed rather than worked around by disabling it. Both the picker's own `ng-if`
  and `raceRunner.lua`'s `setPaint` handler are back to allowing any non-"free" vehicle restriction
  (GRID state still required, unchanged from 1.8.31).
- Version bumped to 1.8.32 (buildversion 2288) on both client and server, `UI_BUILD` kept in sync.

## [1.8.31] - 2026-08-26

### Fixed
- **Promote/demote buttons in the player list never reflected a player's actual current rank.**
  `services/players.lua`'s `demote`/`promote` updated and saved `target.group` correctly but never
  broadcast the change to any client, unlike every sibling moderation action (`toggleFreeze`,
  `toggleEngine`, `setGroup`), which all call `M.sendCacheUpdate()`. Every connected client kept
  showing the player's OLD group forever, so the moderation panel's computed next/previous labels
  (via `getNext`/`getPrevious`) always looked "stuck" on the very first promotion/demotion available
  from whatever rank the UI had last actually seen, exactly matching the report. Both functions now
  call `M.sendCacheUpdate()` after saving, same as every other moderation action. *(server only,
  needs deployment)*
- **The player who started a race could only Retire, never Leave.** The Leave button in
  `races/app.html` was hidden outright with `ng-if="!$ctrl.status.isStarter"`, forcing the starter
  into either Cancel (GRID only, or solo, and ends the session for everyone) or Retire (RACE only,
  stays a tracked DNF participant) with no way to just leave and hand the race off. The server's own
  `raceLeave` already reassigns `session.starterID` to another participant when the starter leaves
  (`session.starterID = session.participants:keys()[1]`) and correctly tears the session down if
  they were the last one in it, this was purely a client UI restriction with no matching server
  requirement. Hunter's own Leave button already had no such restriction. Removed the gate: the
  starter now sees Leave same as any other participant. *(client only, no server changes)*
- **Ghost mode could silently fail to apply to a just-spawned vehicle if it hadn't finished syncing
  to the local client yet.** `updateVehicleGhost`'s handler looked up the target vehicle by
  `remoteVID` in `M.vehicles` and, if not found yet (a real, race-prone window: `registerVehicle`
  polls `MPVehicleGE.getVehicles()` and can take a few frames to pick up a fresh spawn), silently
  dropped the ghost state with nothing to ever retry it once the vehicle actually appeared. Added
  `M.pendingGhostStates`, keyed by `remoteVID`: a miss now records the intended state instead of
  discarding it, and `registerVehicle` consumes and applies it the moment that vehicle actually
  finishes registering. *(client only, no server changes)*
- **A player who readied up could edit their vehicle's parts or tuning afterward with the race
  still treating them as ready.** BeamMP's `onVehicleEdited` fires for any real config/tuning change
  but never touched a player's ready state in either race or Hunter lobbies. Added
  `unreadyOnVehicleChange(playerID)` to both `raceGrid.lua` and `hunterGrid.lua` (mirrors each
  other exactly): looks up the player's current GRID/LOBBY session, and if they're ready, un-readies
  them and pushes the session update. Wired in from `services/vehicles.lua`'s `onVehicleEdited`.
  *(server only, needs deployment)*

### Changed
- **Belated documentation for a revision already shipped under 1.8.29/1.8.30's own buildversions,
  never previously written up:** the welcome/intro panel's custom-image support turned out to
  actually need a real `http(s)://` URL replaced with a root-relative local path instead (e.g.
  `/myWelcomeStuff/image.jpg`), delivered to clients via the server's own `Resources/Client/`
  folder, the same mechanism that already delivers BJ.zip itself. A genuine live `http(s)://` URL
  is not reachable here: BeamNG's engine only allows cross-origin loads for a small, hardcoded set
  of domains (confirmed by reading strings out of the game's own binary), so it would have silently
  rendered a blank white panel instead of the intended image. The Intro Panel editor also gained a
  folder-browse assist (`BJRequestIntroPanelImagesInFolder` / `listIntroPanelImagesInFolder`): point
  it at a folder and pick a file from a list instead of typing the exact path by hand. Also, Legacy
  Import race names longer than sanitizeRace's 40-character max are now truncated on import instead
  of unconditionally failing sanitization, real legacy BJRally/BJI race names routinely exceed it.
- **The in-lobby race paint picker is now GRID-only and "single" vehicle-restriction only.**
  Previously shown for any non-free vehicle restriction (including "pool") and regardless of race
  state, meaning it stayed visible (and functional, `setPaint` had no state/mode check of its own)
  straight through COUNTDOWN and into a live RACE. "Pool" races are excluded for now since per-entry
  paint tracking across a pool reroll/respawn isn't implemented yet, only "single" is. Both the
  panel's own `ng-if` and `raceRunner.lua`'s `setPaint` handler now enforce
  `state === 'GRID'` and `mode === 'single'` as a second, independent layer, not just the panel's
  visibility. *(client only, no server changes)*
- Version bumped to 1.8.31 (buildversion 2287) on both client and server, `UI_BUILD` kept in sync.

## [1.8.30] - 2026-08-25

### Fixed
- **Real bug, per direct follow-up report: a mod-rank account with only `EditRaces` or
  `EditHunterArenas` could still open Config > Core and reach the Legacy Import accordion, when
  only `SetCore` (owner rank) should ever be able to open this tab at all.** The previous round
  (1.8.28) correctly gated the identity-fields form itself behind `SetCore`, but the Core tab's own
  visibility was still deliberately widened to `["SetCore", "EditHunterArenas", "EditRaces"]` from
  an earlier round, specifically so a mod-rank importer-only account could still reach the tab for
  Legacy Import. Per direct request, that widening is reverted: the Core tab's own `permissions`
  list is back to `["SetCore"]` only. A non-owner account with `EditRaces`/`EditHunterArenas` no
  longer sees the Core tab in the Config window at all, Legacy Import included, matching the same
  "SetCore only" boundary the identity-fields form was already given. A true `SetCore`/owner-rank
  account still sees every Legacy Import row it's entitled to via this codebase's own rank-
  inheritance rule (an owner rank almost always satisfies every lower-ranked permission
  automatically). *(client only, no server changes)*

### Changed
- Version bumped to 1.8.30 (buildversion 2286) on both client and server, `UI_BUILD` kept in sync.

## [1.8.29] - 2026-08-25

### Added
- **Welcome/intro panel now supports a custom external image URL, not just the fixed list of
  bundled BeamNG tutorial images.** Previously raised as a planned item: `uiHelpers.lua`'s
  `openPanel(title, content, image)` hard-rejected anything not in its own `PANEL_IMAGES`
  whitelist, and the image URL was always built from a hardcoded `/gameplay/tutorials/pages/
  {image}/image.jpg` template with no path for an external URL at all. `openPanel` now detects a
  real `http(s)://` URL and uses it directly as the panel's `background-image`, CEF's own renderer
  handles a real external URL the same as any other image, this was never a hard engine
  limitation, only `openPanel`'s own whitelist check. The Config > General > Intro Panel editor
  gained a toggle button next to the image picker to switch between the existing built-in-image
  dropdown and a plain text field for a custom URL, with the live preview image switching sources
  to match. No server-side change was needed: `services/config.lua`'s `IntroPanel` field already
  stores `image` as an opaque string with no whitelist validation of its own, the restriction was
  entirely client-side. New locale keys (`useCustomUrl`, `useBuiltIn`, `customUrl.tooltip`) added
  across all 13 client locales. *(client only, no server changes)*

### Changed
- Version bumped to 1.8.29 (buildversion 2285) on both client and server, `UI_BUILD` kept in sync.

## [1.8.28] - 2026-08-25

### Fixed
- **Real bug, per direct report: an account with only `EditRaces` or `EditHunterArenas` (a
  mod-rank permission) could open Config > Core and see the full server identity-fields form
  (Name, Description, Max Players, Private, Debug, Information Packet, with a real if
  ultimately-rejected Save button), when only `SetCore` (owner rank) should ever be able to.**
  The server already correctly withholds this data server-side (`services/core.lua`'s
  `onBJRequestCache` only ever includes `caches.core` for a `SetCore` holder), but the client-side
  identity-fields form itself rendered unconditionally the moment the Core tab mounted at all.
  Since the tab's own visibility was deliberately widened in an earlier round to
  `["SetCore", "EditHunterArenas", "EditRaces"]` (so each mode's own Legacy Import row stays
  reachable for a mod-rank holder who isn't also owner-rank), a `EditRaces`/`EditHunterArenas`
  account could reach the tab and see the identity-fields form fully rendered, even though any
  Save attempt would have been rejected server-side and the requested data would never actually
  arrive (a `nil` `BJSendCoreData` payload for a non-`SetCore` requester). Fixed by gating the
  identity-fields form itself (`core/app.html`'s whole `<table>`) on a new `$ctrl.canSetCore`
  check, computed the same way `canImportHunter`/`canImportRaces` already are, and skipping the
  `BJRequestCoreData` request entirely in `$onInit` unless `canSetCore` is true. A non-`SetCore`
  holder now only ever sees the Formatting Hints reference and their own permitted Legacy Import
  rows; the identity-fields form is invisible to them entirely, not just non-functional.
  *(client only, no server changes)*

### Changed
- Version bumped to 1.8.28 (buildversion 2284) on both client and server, `UI_BUILD` kept in sync.

## [1.8.27] - 2026-08-25

### Added
- **New staff moderation action: "Launch"**, a discrete-impulse punishment that catapults a
  target vehicle into the air (upward velocity plus a random horizontal direction), alongside the
  existing "Explode" action. Mirrors the existing `explode`/`explodeVehicle` architecture exactly:
  the server (`services_permissions.isStaff` gated) resolves the target vehicle by its
  cross-client-stable vid and broadcasts a `launchVehicle` event to every connected client, but
  only the vehicle's OWNING client actually applies the velocity (`mpVeh.isLocal` check) via
  `applyClusterVelocityScaleAdd` (BeamNG's own native per-vehicle-cluster velocity primitive) with
  a random launch angle each time. This discrete, one-shot design is what makes it feasible at
  all: BeamMP vehicle physics is authoritative only on the owning client, so a continuous,
  per-frame interaction (like a server-side node grabber) isn't achievable the same way, but a
  single relayed impulse is, since it becomes real physics on the vehicle's own authoritative
  simulation the moment it's applied there. Exposed via both the player-list vehicle-line action
  row and the in-world right-click vehicle context menu, staff-only in both places. New
  `beamjoy.window.main.playerlist.actions.launch` locale key added across all 13 client locales
  (translated, not machine-literal) and a new hand-drawn `launch.svg` icon (an upward arrow,
  matching the existing icon set's style/viewBox rather than guessing at a memorized icon-font
  glyph). *(client and server, server needs deployment)*

### Changed
- Version bumped to 1.8.27 (buildversion 2283) on both client and server, `UI_BUILD` kept in sync.

## [1.8.26] - 2026-08-25

### Added
- **Full locale expansion: every non-English client and server translation brought to 100% key
  parity with `en-US.json`.** All 12 non-English client locales (`de_DE`, `es_419`, `es_ES`,
  `fr_FR`, `ja_JP`, `ko_KR`, `pl_PL`, `pt_BR`, `pt_PT`, `ru_RU`, `zh_Hans`, `zh_Hant`) were missing
  the same 403 keys (this session's race/Hunter/config additions) and carried 2 stale orphaned
  keys (`allowMods`/`allowMods.tooltip`, superseded by an earlier rename in the English source).
  All 7 non-English server locales (`de_DE`, `es_419`, `es_ES`, `fr_FR`, `pl_PL`, `pt_BR`, `pt_PT`)
  were missing the same 94 keys. Every missing key was given a real, natively-translated value
  (not machine-literal), matching each locale's existing tone and register, with regional dialect
  differentiation where relevant (`es_419` Latin American vs. `es_ES` Peninsular Spanish,
  `pt_BR` vs. `pt_PT`), and preserving every `{placeholder}` token and `\n` escape exactly. Server
  locales keep this codebase's existing ASCII-only convention (diacritics stripped); client locales
  use full native diacritics as before. Verified via a full key-set diff (0 missing, 0 extra
  everywhere) and a JSON-validity sweep across all 21 locale files. *(both client and server, server
  locales need deployment)*

### Changed
- Version bumped to 1.8.26 (buildversion 2282) on both client and server, `UI_BUILD` kept in sync
  per the project's own versioning convention.

## [1.8.25] - 2026-08-23

### Fixed
- **Race reset-penalty lock hardened: the ghost reason is now reasserted every frame, same as the
  freeze already was**, per direct request to make sure it genuinely holds for the whole duration.
  `vehicles.lua`'s own generic `onVehicleResetted` hook unconditionally un-freezes any already-frozen
  vehicle the instant a native reset event fires, with no awareness of this lock. Since
  `applyResetPenalty` sets its freeze pre-emptively (from `onBJRequestCurrentVehicleReset`, which
  fires before the actual reset event dispatches), that generic hook could briefly see the fresh
  freeze as pre-existing and clear it within the same tick, before the next frame's reassertion
  caught it back. The ghost reason itself was never touched by that hook, so it already persisted
  correctly through the shared ghost-reason registry; reasserting it every frame regardless is a
  cheap, purely defensive tightening. *(client only, no server changes)*

## [1.8.24] - 2026-08-23

### Fixed
- **versionCheck banner's own advice was wrong**, per direct correction: "fully reinstall the mod"
  doesn't clear BeamNG's cache at all. Reinstalling only replaces the mod's own files on disk, with
  no effect on the separate CEF cache state actually causing the staleness, so it was never a real
  alternative. Removed. Also dropped the "UI" qualifier from "clear your UI cache," since BeamNG's
  own in-game terminology (Help menu) just calls it "Clear cache." Message is now: "Close BeamNG
  completely, clear your cache, then relaunch." *(client only, no server changes)*

## [1.8.23] - 2026-08-23

### Changed
- **Reverted the "Clear Cache & Reload" button. Confirmed, via live testing, that no in-session
  fix for this actually exists.** Two separate attempts (1.8.19's `reloadUI()` round-trip, 1.8.22's
  query-string cache-busted navigation) were both live-tested and failed: the player bumped the
  server's build after the UI had already cached the old one, clicked the button, and the banner
  still correctly reported "out of date" both times. BeamNG's own native UI has no working live
  cache-clear to model this on either: its "Clear cache" tool (Help menu) just sets a
  `folderCleanupRequested` flag and labels itself "(requires a restart)," with the actual cleanup
  only running on the next launch. Both prior attempts only ever affected ordinary browser HTTP
  caching, and BeamNG serves its UI through a custom `local://` CEF scheme, not real HTTP, so
  neither had anything to actually bust.
- The banner no longer offers a button that can't work. Its message is now honest about what
  actually fixes this: close BeamNG completely, clear the cache, then relaunch. Only "Close"
  (dismiss) remains as an action. *(client only, no server changes)*

## [1.8.22] - 2026-08-23

### Fixed
- **"Clear Cache & Reload" (versionCheck) visibly reloaded the UI but never actually cleared the
  staleness.** The 1.8.21 diagnostics confirmed the click did reach Lua and did call the native
  `reloadUI()` engine global successfully, ruling out every theory from that round. Traced
  `reloadUI()` itself by reading the installed game's own `ui/entrypoints/main/main.js`: it's a
  thin wrapper around a plain `window.location.reload()`, an ordinary reload, not a
  cache-bypassing one. Modern Chromium/CEF ignores the legacy "force reload" argument entirely, so
  this reloaded the Angular app in place without ever forcing a fresh fetch of the cached
  JS/ES-module content: the page visibly reloads, but the same stale bundle (and the same
  mismatch) comes right back.
- **Real fix**: `clearCacheAndReload()` now cache-busts the navigation URL directly, in the mod's
  own JS, no Lua round-trip at all. It appends a changing query parameter and does a real
  `window.location.href` navigation, which Chromium can't serve from either the HTTP cache or the
  JS module cache (both keyed by exact URL). The now-dead-end Lua-side
  `BJRequestUIReload`/`requestUIReload` handler and the 1.8.21 diagnostics were removed.
- **Known bootstrapping limitation, flagged honestly**: anyone already stuck on a stale UI from
  before this fix has the old, broken button cached and needs one manual cache clear (or a full
  game restart) to pick up this fix at all. Every mismatch after that will be fixable with the
  button alone. *(client only, no server changes)*

## [1.8.21] - 2026-08-23 (diagnostic only)

### Diagnostics
- **"Clear Cache & Reload" button (versionCheck) reported as doing nothing, with no console
  output at all.** LogError's own output only shows in the game's own in-game Lua console, which
  may not have been what was being watched, so nothing here was live-confirmed yet. Shipped a
  visible, no-setup-required diagnostic instead of guessing again: a `console.log` right when the
  button is clicked (browser/CEF devtools), and an in-game `toast.warn` right when
  `communications/ui.lua`'s `requestUIReload` handler is actually reached, reporting whether
  `reloadUI` resolves to a real function at all. Both are temporary and will be removed once the
  actual break point is confirmed. *(client only, no server changes)*

## [1.8.20] - 2026-08-23

### Added
- **New race option: "Reset penalty"**, matching Hunter's own crash-reset penalty design (minus
  the camera lock, per direct request: races just freeze and briefly ghost the vehicle, no forced
  external view). When enabled (default off), a racer's vehicle freezes and ghosts for a
  configurable number of seconds every time they reset or recover during an active attempt, no
  exception for a plain in-place Recover, matching Hunter's own "any reset counts" philosophy. An
  earlier design that added time directly to the total race clock was scrapped in favor of this
  once it became clear the freeze itself is the penalty: being unable to move for N seconds already
  costs real race time on its own. Threaded through the exact same host-configurable-default
  pattern as `dnfEnabled`/`dnfTimeout`: `BJRaceDefaults.resetPenaltyEnabled`/`resetPenaltySeconds`
  (`services/races.lua`), `raceGrid.lua`'s `buildSettings` override resolution, a toggle+slider in
  both the race editor and the per-start options panel (hidden entirely under "norespawn", where
  resets are already fully blocked outright). Purely client-enforced (`raceRunner.lua`) with zero
  server round-trip, same as Hunter's own version. Reuses the existing shared countdown overlay
  (`windows/raceCountdown`) for the freeze timer display, adding a new "penalty" mode alongside its
  existing countdown/finished/dnf ones. **Server file changed, needs deployment**:
  `Server/BeamJoyServer/services/{races.lua,raceGrid.lua}`.

### Added
- **The stale-UI-cache banner (`windows/versionCheck`) can now actually fix itself, not just tell
  the player to do it manually.** Previously the mismatch banner's only action was a "Close"
  dismiss button, and its message just told the player to try clearing the cache or reinstalling
  the mod by hand. Added a "Clear Cache & Reload" button that calls a new `communications/ui.lua`
  handler (`BJRequestUIReload` -> `requestUIReload`), which invokes BeamNG's own native
  `reloadUI()` global, confirmed via the game's own installed `mcp/tools/system.lua` to hard-reload
  the UI ignoring cache. *(client only, no server changes; superseded in 1.8.22-1.8.23, see above)*

## [1.8.18] - 2026-08-23

### Fixed
- **Hunter's fugitive-reveal nametag never rendered at all for a hunter with nametags globally
  disabled.** `nametags.lua`'s entire "draw all" block (including the revealed fugitive's own tag)
  was wrapped in `if not M.state.hideNameTags then`, a purely cosmetic personal preference
  unrelated to Hunter. A hunter who'd turned nametags off for normal freeroam would never see the
  fugitive's tag even after a real reveal trigger fired, silently breaking the reveal mechanic for
  them specifically. Fixed narrowly, not by forcing nametags on for everyone: new
  `beamjoy_hunterRunner.isRevealedFugitiveVehicle` lets `nametags.lua` force-draw just the
  currently-revealed fugitive's tag when `hideNameTags` is on, while every other vehicle's nametag
  still respects the viewer's own preference. *(client only, no server changes)*

## [1.8.17] - 2026-08-23

### Fixed
- **`/map`/`bj map`'s own "Current map is X" confirmation printed/sent immediately after
  triggering a switch, before the actual mods-reload (Windows) or restart (Linux) had happened,**
  misleadingly claiming the switch was already complete while it was still mid-flight (a real
  captured log showed the confirmation appearing before the "reloading server mods" warning and
  the actual `reloadmods` completion). `switchMap` gained an optional `onComplete` callback,
  invoked once the switch has genuinely finished. `bj map <name>`'s console confirmation now uses
  it, so it only prints once the switch is actually done. `/map <name>`'s chat confirmation
  deliberately does not use it: the sender gets kicked along with everyone else as part of the same
  switch, so a confirmation sent after the fact would never reach them. It's sent immediately
  instead, reworded to "Switching to X..." rather than "Current map is X." *(server only, no
  client changes)*

### Added
- **`MaxPlayers` is now forced to 0 for the entire duration of a map switch** (kick countdown plus
  mods-reload-or-restart), not just during `refreshModsIfChanged`'s own internal scan. Previously
  nothing stopped a new player from connecting mid-countdown or in the gap before Windows'
  `reloadmods` actually ran, potentially serving them an inconsistent mix of old/new mod archives.
  Restored to its real original value automatically once the switch completes, including on the
  Linux restart path, where it's restored before the delayed `exit()` rather than after, since
  leaving it at 0 across a process exit would persist into the config BeamMP-Server reads back on
  restart and permanently lock the server at 0 players.

## [1.8.16] - 2026-08-23

### Fixed
- **`reloadmods` map-switch fix from 1.8.12/1.8.13 crashed a Linux-hosted server.** The
  `reloadmods`-via-console-injection technique (`FS.SendConsoleCommand`) only ever had a Windows
  implementation (`AttachConsole`/`WriteConsoleInput`, real Win32 APIs), and ran unconditionally on
  any modded-map switch regardless of host OS. A Linux server hoster hit `FS.SendConsoleCommand is
  Windows-only` instead of ever actually reloading its mods. `switchMap`'s modded-switch branch now
  checks `FS.isWindows()` first: Windows still uses the no-restart `reloadmods` path exactly as
  before; anything else falls back to the original, cross-platform behavior from before 1.8.12,
  `exit()` after a 3s warning, relying on the host's own process supervisor (systemd, pm2, the
  hoster's control panel, etc.) to restart BeamMP-Server, which then picks up the already-swapped
  mod archive on its own. *(server only, no client changes)*

## [1.8.15] - 2026-08-23

### Fixed
- **The actual root cause of "the fugitive could reset/recover while a hunter was right next to
  them."** The reset-lock distance check (and the reveal-proximity check, which shares the same
  computation) compared the local player's position against `v.position`, a cached field on each
  tracked vehicle. That field is only ever refreshed by `beamjoy_vehicles.getVehicle(vid)` being
  called without `light=true`, which for another player's vehicle only ever happens in
  `nametags.lua`'s own "draw all" loop (skipped entirely once nametags are disabled) plus its
  Alt-gated hover-reveal. On a client with nametags turned off, a hunter's tracked position never
  updated past wherever they were at registration, so the fugitive's own reset-lock/reveal checks
  were silently comparing against a frozen, stale position. Fixed by computing each candidate
  hunter's position fresh (`beamjoy_vehicles.getVehiclePositionRotation`) instead of trusting the
  cached field, removing an accidental coupling between the cosmetic nametag system and Hunter's
  core proximity mechanics. This was the only place in the codebase relying on that cached field
  for another vehicle's live world position. *(client only, no server changes)*

## [1.8.14] - 2026-08-22

### Fixed
- **Hunter: sometimes the countdown ends without releasing your car.** The HUNT-start
  freeze-and-release logic captured `getCurrentOwn()` once and skipped scheduling the release
  entirely if that returned nil, a real possibility for a vehicle that had only just spawned
  (still mid-registration at that exact instant). `onBJVehicleInstantiated` had already frozen it
  moments earlier during COUNTDOWN, so with the release never scheduled, the vehicle stayed
  frozen for the rest of the hunt. The release is now always scheduled regardless of whether a
  vehicle exists at that exact instant; the delayed callback already re-fetches the current
  vehicle fresh when it actually fires.
- **Hunter: hunters saw their own HUD claim "YOU ARE EXPOSED"** whenever the fugitive got
  revealed, not just the fugitive themselves. `huntedRevealed` was pushed to every participant
  unconditionally, unlike its sibling `huntedResetLocked` right next to it, which was already
  correctly scoped to the fugitive's own client only. Fixed to match.
- **Hunter: a spawn point placed under an object (a gas station awning, a tunnel ceiling) spawned
  the vehicle on top of it instead.** Both hunter spawn-teleport call sites left `cling` at its
  default (`true`), which re-snaps the position to the nearest surface below a point 10 units above
  the target: fine for a point sitting in the open, but wrong for one deliberately placed under a
  covering structure, where that structure's own underside is what the ray hits first. The arena
  editor already places these positions correctly; spawn time no longer re-clings them.
- **Verified, not a bug**: the Hunter reveal-proximity distance setting is genuinely meters, with
  no unit mismatch or scaling applied anywhere in the chain.
- **Verified, not a bug**: `huntedResetDistanceThreshold` resolution and the reset-lock distance
  check are both completely independent of `winCondition` ("waypoints" vs "timed"). No
  timed-mode-specific difference found in this logic. *(client only, no server changes)*

## [1.8.13] - 2026-08-22

### Fixed
- **A real gap from 1.8.12's own change, caught immediately**: switching to/from a modded map no
  longer restarts the process, but a restart used to be what re-triggered `onInit`'s own mods-
  changed scan (`scanNewMods`) as a side effect. Any other new mod content sitting in
  `Client/`/`Maps/`, unrelated to the specific map being switched to, would now never get
  discovered until a genuine manual server restart. `switchMap` now re-runs that same scan
  directly (`scanNewMods`, extracted alongside its own cache-comparison gating into a shared
  `refreshModsIfChanged`) as part of the same modded-switch branch, restoring the original
  cadence without needing an actual restart. `scanNewMods` itself now takes an optional
  `onRebootNeeded` callback so a caller that's already about to reload mods for its own reason
  (like this one) can suppress its default "schedule `exit()` in 3s" behavior instead of both
  independently trying to handle the same situation. **Needs server deployment.**

## [1.8.12] - 2026-08-22

### Changed
- **Switching to/from a modded map no longer restarts the server**, confirmed with a BeamMP dev
  and live-tested end to end. Previously, `switchMap` called `exit()` whenever either side of a
  map switch was modded, since BeamMP-Server only serves `Client/`'s contents at process startup,
  and the only way to make a newly-added/removed mod archive available was a full restart. BeamMP's
  own `reloadmods` console command re-serves the current folder contents to newly-connecting
  players without a restart, but has no Lua-callable equivalent. New `FS.SendConsoleCommand(cmd)`
  (`utils/FS.lua`) works around that: a short-lived PowerShell process (via the same
  `runPowerShell` helper already used for mod extraction) attaches to its own parent process's
  console (the running `BeamMP-Server.exe`, found via WMI, no PID needs passing in) and injects
  the command as real key-event records via the Win32 `AttachConsole`/`WriteConsoleInput` APIs,
  then exits: a single short-lived process, no persistent/hidden background daemon. Requires
  `BeamMP-Server.exe` to have a real attached console (launched normally, not with its own stdin/
  stdout redirected to pipes/files).
- `switchMap`'s own player-kick countdown is unchanged (still warns and clears everyone before the
  map actually changes). Only what happens after that changed: `reloadmods` instead of `exit()`
  when either map is modded.
- **Real correctness fix found while making this change**: the `onMapChangedWithReboot` hook fired
  for a modded switch had zero listeners anywhere in the codebase. `activityConfig.lua`/
  `races.lua`/`hunter.lua`'s own `onMapChanged` listeners (which reload their per-map data) never
  actually ran for a modded map switch, only for a non-modded one. Harmless before, since the
  process died via `exit()` immediately after anyway, but would have been a real gap now that it
  doesn't. Fixed by always firing `onMapChanged` regardless of modded status.
- `scanNewMods`'s own startup-time reboot path (a different code path, for a newly-discovered
  map found during the mod scan at server boot) is deliberately left unchanged for now. The
  timing there (very early in server startup, before the console's own input loop may be fully
  ready) hasn't been verified safe for `FS.SendConsoleCommand` the way the runtime `switchMap`
  case has been. **Needs server deployment.**

## [1.8.11] - 2026-08-22

### Changed
- **The 1.8.9 nametag hover-reveal throttle replaced with a real fix**, per direct feedback that
  a throttle alone just spreads the same expensive native `cameraMouseRayCast()` cost out over
  time rather than removing it, showing up as intermittent stutter instead of steady lag. The
  hover-reveal (letting a hovered vehicle's nametag show even while nametags are globally hidden)
  is a minor cosmetic nicety, not gameplay-critical, so it's now opt-in: the raycast only runs at
  all while **Alt** is held (unbound by default in BeamNG's own `keyboard.json`, confirmed before
  choosing it), so idle/normal play never pays this cost at all. Still throttled to at most once
  every 150ms while Alt is actually held, so sweeping the camera across a crowd of vehicles with
  Alt down doesn't reintroduce a steady per-frame cost either. *(client only, no server changes)*

## [1.8.10] - 2026-08-22

### Fixed
- **A real regression from 1.8.7, confirmed via a live disconnect capture**: session mods no
  longer got cleaned up properly on disconnect (files remained where BeamMP's own multiplayer
  Resources cache lives, instead of being removed/moved the way they normally are). Root cause:
  1.8.7 added an `M.state` (`AllowClientMods`) guard to `deleteMod`, based on the wrong assumption
  that it's purely a player-initiated action like its sibling wrappers
  (`activateModId`/`deactivateModId`). It isn't: `mods.lua` overrides
  `extensions.core_modmanager.deleteMod` at the Lua level, and BeamMP's own native
  `cleanUpSessionMods()` (the disconnect-cleanup routine) calls back into that same overridden
  function to actually remove each session mod. Once 1.8.8 permanently forced `AllowClientMods`
  off, that guard silently blocked every call to `deleteMod`, including BeamMP's own internal
  cleanup calls, not just a player's own manual "delete mod" action. Fixed by reverting the guard
  on `deleteMod` specifically (it now only checks `isServerMod`, same as before 1.8.7). Every other
  wrapper in this file stays correctly gated on `M.state`, since none of the others are called
  internally by BeamMP's own cleanup the way this one is. *(client only, no server changes)*

## [1.8.9] - 2026-08-22

### Fixed
- **The actual, confirmed root cause of the reported race/proximity lag** (the mod-scan fixes in
  1.8.6-1.8.8 were real bugs but turned out to be connect-time costs, not this). Found from a live
  per-extension engine profile showing `extensions.beamjoy_nametags.onUpdate` costing 5.5-13.3ms in
  a single frame, while every other extension (native or BJS, ~90 of them) sat at 0.0002-0.07ms.
  `nametags.lua`'s "mouse hover nametag" feature (letting a hovered vehicle's tag show even while
  nametags are globally hidden) called the native `cameraMouseRayCast()` every single frame,
  unconditionally, not gated by the `hideNameTags` setting at all unlike the rest of this file.
  That native raycast is expensive against a vehicle's actual mesh, worse for more complex/modded
  vehicles, and only produces a hit when the camera is pointed at a vehicle within its range,
  matching every reported symptom exactly. Fixed by throttling the raycast to run at most every
  150ms instead of every frame, redrawing the last resolved target in between so there's no visible
  flicker. As a side effect, this also cuts how often the surrounding
  disableCollision()/enableCollision() toggle on the local vehicle fires, which was separately
  flagged as a suspect in the unrelated "unicycle randomly gets removed" investigation earlier in
  this project's history. *(client only, no server changes)*

## [1.8.8] - 2026-08-22

### Changed
- **`AllowClientMods` (letting players use their own personal vehicle mods in multiplayer) is now
  permanently disabled**, per direct request: the re-scan mechanism it enables (`mods.lua`'s
  `onModActivated`/`onModDeactivated` -> a forced full jbeam re-parse of every installed vehicle
  mod) was found, from a real client log, to cause a severe multi-minute stall right after
  connecting whenever several distinct vehicle mods activated close together (the common case with
  multiple players each using a different custom vehicle). See 1.8.6/1.8.7's own entries for the
  full diagnosis and partial mitigations. Rather than continue optimizing a feature that's this
  expensive to support, it's shelved outright: `AllowClientMods` now defaults to `false` and
  `sanitizeConfigValue` rejects any attempt to change it (server-side, so this can't be re-enabled
  via the UI, chat, or console), and its toggle has been removed from Config > General entirely,
  since it no longer does anything. `mods.lua`'s own wrapping logic is untouched and simply stays
  permanently dormant as a result. Server-mod enforcement (forcing required server mods to stay
  active) is
  unaffected, since that was already unconditional and never depended on this setting. **Needs
  server deployment** (`services/config.lua`).

## [1.8.7] - 2026-08-22

### Fixed
- **`deleteMod` bypassed the `AllowClientMods` gate**, unlike every sibling mod-manager wrapper
  (`deactivateModId`/`deactivateAllMods`/`activateModId`/`activateAllMods` all check `M.state`
  first). Deleting (not just deactivating) a non-server vehicle mod through the vanilla mod manager
  UI could still schedule the same forced `onBJVehicleModChanged` re-scan even with client mods
  disabled server-wide. Fixed by adding the same `if not M.state then return stopProcess() end`
  guard `deleteAllMods` already has. *(client only, no server changes)*

## [1.8.6] - 2026-08-22

### Added
- **A UI cache/version mismatch warning.** GE-Lua always reads `version`/`buildversion` fresh off
  disk every session, but the Angular UI runs inside CEF (a real embedded browser) and can keep
  serving a stale, browser-cached bundle after a mod update if the player never clears their cache,
  with no built-in way for a player to know that's what's happening. A new
  `windows/versionCheck` component compares Lua's real, freshly-reported build number against a
  `UI_BUILD` constant baked directly into the UI's own JS source (kept in sync with the client
  `buildversion` at every release) ; on a mismatch, it shows a persistent, dismissible banner
  across the top of the screen telling the player their UI looks out of date. Reuses the existing
  one-time `BJVersion` push (previously only consumed by the Settings tab's About section) for the
  Lua-side number, and adds a matching `BJVersionRequest` handler so this new component gets a
  reliable value regardless of when it happens to mount, instead of racing a broadcast it could
  otherwise miss entirely. *(client only, no server changes)*

### Fixed
- **A real GPU/performance bug in the race gate/marker rendering**, reported as lag/stutter when
  racers are close to each other: `onBJRaceMarkersRefresh` fired on every session update, and the
  server pushes one on every participant's gate crossing, not just the local player's own. Nothing
  drawn in the live-session render branch actually depends on any OTHER participant's progress
  (their crossings never change this player's own next-gate highlight, visible-gate window, or a
  pure spectator's always-fully-visible gate set), so most of those refreshes were rebuilding the
  full gate layout from scratch (a `shape.reset()` plus every gate's quad/arrow/text/path geometry)
  for no visual change at all, worse the more nearby participants are actively crossing gates.
  Fixed by computing a lightweight signature of exactly what the live-session render actually
  depends on (session id/state, the local player's own last-crossed/current gate, finished/dnf) and
  skipping the rebuild entirely when it's unchanged since the last call. *(client only, no server
  changes)*
- **A real GPU/CPU stall found from a live server log**, contributing to the same race lag/stutter
  reports: any time BeamMP activates or deactivates a vehicle mod locally (this happens once per
  distinct vehicle mod as it gets streamed in for each connected player, so it's common for several
  to fire close together, e.g. everyone in a race using a different custom vehicle), `mods.lua`
  scheduled a full forced re-parse of every installed vehicle mod's jbeam files
  (`onBJVehicleModChanged`) 200ms later. None of those scheduling calls passed a dedupe key, so
  several mod-change events landing close together queued that same expensive full re-scan once
  *per event* instead of once for the whole burst. The captured log showed exactly this: a run of
  duplicate-part and malformed-JSON errors from broken vehicle mods (`DK_TUNDRA`, `Kinetik`) large
  enough to flood the console. Fixed by giving all three scheduling call sites the same debounce key
  (`async.lua`'s `delayTask` already supports canceling-and-replacing a pending call by key, just
  wasn't being used here), collapsing a burst of mod-change events into a single re-scan instead of
  one per mod. Note: the two mods named above are genuinely malformed (a real duplicate-part
  conflict and an invalid JSON comment). This fix reduces how often they get re-parsed; it doesn't
  fix the mod files themselves, which isn't something this mod's own code can do. *(client only, no
  server changes)*

## [1.8.4] - 2026-08-21

### Fixed
- **1.8.3's own fix broke server startup entirely:** `onInit: utils/FS.lua:72: attempt to index
  a nil value (global 'utils_sha')`, thrown the instant the server started, before the mod scan
  ever ran. Root cause: the new PowerShell-based `FS.RemoveDirectory` reached for
  `utils_sha.bin_to_base64` to encode its script, but `FS.RemoveDirectory` is also called from
  `checkWritePermissions()` at the very start of `BeamJoyServer.lua`'s own `onInit`,
  *before* `loadExtensions()` runs, which is what populates `utils_sha` in `_G` in the first
  place. `utils/FS.lua` is deliberately `require()`'d at the very top of the file specifically so
  it's usable standalone this early ; depending on a module that only exists after the dependency
  system finishes loading broke that. Fixed by giving `FS.lua` its own tiny, self-contained base64
  encoder instead of reusing `utils_sha`'s, removing the dependency entirely. *(server:
  `utils/FS.lua`, needs deployment)*

## [1.8.3] - 2026-08-21

### Fixed
- **A third variant of the mod-scan Unicode crash, this time cascading across multiple unrelated
  mods in the same scan:** a live capture showed four otherwise-plain-named mods all failing
  back to back with the same `No mapping for the Unicode character exists in the target
  multi-byte code page` error, right after each other, immediately following "Starting new mods
  scan process". Root cause: `services/maps.lua`'s mod scan reuses one shared scratch folder
  (`tmp/`) to analyze every mod archive in turn, pre-cleaning it via `FS.RemoveDirectory` before
  each one. That pre-clean still went through BeamMP-Server's own native `FS.ListFiles`/
  `FS.Remove` bindings, which, like `Expand-Archive`, can themselves throw this exact error when
  touching a genuinely Unicode-named leftover file (from whatever mod was extracted into that same
  scratch folder previously). Once that happens, the leftover never actually gets removed, so every
  later mod's own scan attempt trips over the same poisoned scratch folder before it even reaches
  its own extraction, explaining why several unrelated, plain-named mods all failed in a row.
  1.8.1's fix (routing `os.execute`'s own command line through `-EncodedCommand`) and 1.8.2's fix
  (dropping `Expand-Archive` for .NET's `ZipFile` API) were both real, necessary fixes for their
  own distinct failure points, but neither one touched this pre-clean step. Fixed by rewriting
  `FS.RemoveDirectory` itself to go through PowerShell's `Remove-Item -Recurse -Force` (via the
  same `-EncodedCommand` transport, Unicode-safe end to end) instead of the native bindings, on
  Windows, closing off the whole class of "a native FS call chokes on a Unicode-named file" bug
  at its source rather than patching each call site that happens to trip over it. Linux is
  unaffected: the native recursive-delete path is kept there, since it isn't subject to this
  ANSI-codepage limitation to begin with. *(server: `utils/FS.lua`, needs deployment)*

## [1.8.2] - 2026-08-21

### Fixed
- **A different, second bug in the same mod-scan area, surfaced by live testing after 1.8.1**:
  extracting some custom mods (confirmed against a wheel mod with non-ASCII characters in its
  internal file names) still failed, this time inside `Expand-Archive` itself:
  `Cannot find path '...' because it does not exist` repeated for every affected file, thrown from
  the cmdlet's own post-extraction cleanup pass (`Microsoft.PowerShell.Archive.psm1`). This is a
  known flakiness in Windows PowerShell 5.1's built-in `Expand-Archive`: for archives with certain
  non-ASCII entry names, the cmdlet's internal record of "which paths did I just write" can drift
  from what's actually on disk, so its own cleanup `Remove-Item` pass throws trying to delete paths
  that were never really there. 1.8.1's fix (routing the command through `-EncodedCommand` so the
  path text never has to survive an ANSI-codepage conversion) was necessary and is still correct:
  it's what let PowerShell actually start running instead of failing immediately, but it doesn't
  touch this separate bug living inside `Expand-Archive` itself. Fixed by dropping `Expand-Archive`
  entirely and extracting directly via .NET's `System.IO.Compression.ZipFile.ExtractToDirectory`,
  which does the raw extraction without that extra cleanup/bookkeeping layer, and whose normal
  Unicode-safe file I/O isn't affected by the OS's active ANSI codepage either way. Linux is
  unaffected: this only touches the Windows extraction branch. *(server: `utils/FS.lua`, needs
  deployment)*

## [1.8.1] - 2026-08-21

### Fixed
- **Loading a certain custom map could crash the whole server-side mod scan** with `No mapping
  for the Unicode character exists in the target multi-byte code page`. The mod-archive extractor
  ran PowerShell by interpolating the archive/destination paths directly into the `os.execute`
  command line, which Windows converts through the system's active ANSI codepage; a map whose zip
  filename (or extracted level folder name) contained a Unicode character outside that codepage
  made the conversion itself throw, taking down `services_maps.onInit` entirely, not just for that
  one map, but blocking the whole mod scan (and therefore every map) until the server was restarted
  without it. Fixed by handing PowerShell a base64-encoded, UTF-16-encoded script via
  `-EncodedCommand` instead of literal text on the command line, so the outer command line is pure
  ASCII regardless of what the paths themselves contain. Also hardened the mod scan itself so a
  future problem with one archive can't repeat this: each mod is now analyzed inside its own
  `pcall`, logging and skipping just that one archive instead of aborting the scan, and the scan as
  a whole is `pcall`'d too so a failure elsewhere can't leave `MaxPlayers` stuck at 0 or block the
  rest of `onInit` (map RX handlers, current-map fallback, chat commands) from ever registering.
  Linux is unaffected either way: the new encoding path only runs on Windows; the Linux `unzip`
  branch is untouched. *(server: `utils/FS.lua`, `services/maps.lua`, needs deployment)*

## [1.8.0] - 2026-08-21

### Added
- **A "How to install legacy races" help button** in the Config > Core "Legacy Import" section,
  opening a plain info popup that explains what the feature does and walks through installing old
  BeamJoy Free data step by step. The same steps are now also documented in the project README.

### Fixed
- **The legacy race importer's author fix from the previous release didn't actually take effect:**
  a single leftover line, predating that fix, unconditionally stamped every imported race's
  author back to `"console"` immediately after conversion, silently overwriting the correct value.
  Removed. *(server: `services/races.lua`, needs deployment)*
- **The previous release's fix for unreadable white-on-white dropdown options didn't actually work:**
  it targeted the wrong attribute (`aria-selected`, Angular Material's real attribute for this is
  the boolean `selected`) and, even corrected, would still have lost outright: the game's own
  Material theme generates this highlight via a rule carrying a theme class plus two pseudo-classes,
  which beats a plain rule on specificity regardless of stylesheet order. Confirmed by reading the
  actual theme template baked into the game's own `angular-material.js`. Fixed with the real
  attribute and an explicit override, which is the correct tool here given the exact theme class
  name is only known at runtime.
- **A branching race's gate could silently lose its Start/Finish status the moment a second real
  parent was added alongside "Start"** (even with "Start" still sitting right there in the list),
  and replacing "Start" entirely with a link from the route's own last gate (the natural way to
  author a visible closing segment) left nothing at all recognized as the loop's anchor, producing
  a race that looped forever without ever counting a lap. Fixed so a gate keeps its Start/Finish
  status any time "Start" is present anywhere in its own parents, regardless of what else is also
  listed alongside it. *(server: `services/races.lua`, needs deployment)*
- **Removing a parent from a branching race's gate could silently duplicate a different one instead**
  (e.g. removing "Start" from `[Start, Gate 6]` could echo back as `[Gate 6, Gate 6]`), which then
  threw a hard Angular error the instant that duplicate reached the "reachable from" chip list,
  the real explanation for a separately-reported "Start disappeared from the parent list" symptom,
  since the thrown error left that list's rendering stuck on stale content instead of reflecting
  its real, current data. Root cause: the race editor applied every gate edit through a generic
  recursive merge instead of replacing the whole list at once, so a shorter new list only
  overwrote the front of the old, longer one and left its own stale tail value in place. Fixed at
  the source, plus a defensive de-duplication pass on save/load so any race already saved with a
  duplicate from this bug gets cleaned up automatically. *(server: `services/races.lua`, needs
  deployment)*
- **A race's countdown-to-green-light and Hunter's own equivalent hunt-start release could
  un-ghost two vehicles that were still genuinely inside each other**, once their shared timeout
  ran out. A starting grid is deliberately packed tight by design, so genuine overlap at the exact
  moment everyone releases together is the expected case there, not a rare edge case, making this
  a real collision-explosion risk specific to these tight-grid releases (the same underlying
  fallback is much safer everywhere else in the ghosting system, since a single freshly-spawned
  vehicle is rarely placed in genuine contact with another one to begin with). Fixed so a timed-out
  release can only ever skip past an overly generous *extra* safety margin, never through the two
  vehicles' own real physical overlap, everywhere this pattern is used, race and Hunter alike.

## [1.7.0] - 2026-08-21

### Added
- **Races: the legacy BeamJoy Free importer now credits the original race's own author**, instead
  of leaving every imported race unattributed (which silently made it staff-only to edit or
  delete, with no record of who actually built it). The author's name is also shown in the import
  preview dialog next to each race. *(server: `services/races.lua`, needs deployment)*

### Fixed
- **A long list in any confirm dialog (both the Hunter and Races legacy importer previews included)
  could grow taller than the screen with no way to scroll and see the rest of it:** the shared
  confirm dialog now caps its height and scrolls its message internally instead.
- **Branching-path races imported from legacy BeamJoy Free data had their start/finish line on the
  wrong gate, with no visible connection back to it:** BJI's own race format always places its
  "finish" waypoint (and any alternate ending, like a pit stop) physically right back at the real
  start grid, but graphically at the *end* of its own waypoint chain ; the importer was taking that
  literally, leaving this fork's actual loop-closing gate deep in the middle of the route instead
  of at the real start/finish line. Confirmed by measuring two real imported races ("Sawmill Long",
  "Gas Station Loop") against their own recorded grid positions. Fixed by having the importer swap
  which end of the route is treated as the anchor, and physically reordering the gate list so the
  real start/finish line is gate 1 (matching how a race built directly in this fork's own editor
  is always laid out), instead of only being correct in the invisible, derived step number.
  *(server: `services/races.lua`, needs deployment)*
- **A branching, loopable race's real closing segment (the drive from its last gate back to the
  start/finish line) was never drawn**, in the editor or in a live race, even though it's still a
  real, driven part of the route. Only the plain, non-branching case ever got this treatment
  before. Now drawn for any branching, loopable race, not just the two reported above.
- **Manually editing a branching race's gate connections could silently mislabel an unrelated gate
  as the Start/Finish line.** Found while investigating the report above: a gate with two parents
  (a genuinely supported, correct setup, e.g. two parallel finish alternates both leading back
  into the same next gate) could, after a further edit elsewhere, form a real loop back through
  itself. The engine's own fallback for that case used to default to the gate's own position in the
  list, which for gate 1 happens to collide with a genuine "this is the start/finish" value, so an
  unrelated gate would silently take over that role, with no warning that anything had gone wrong
  (matching a separately-reported symptom where the "reachable from" list looked wrong even though
  the drawn path was correct: both were downstream of the same bad value). Fixed so this fallback
  can never be mistaken for a real start/finish gate. *(server: `services/races.lua`, needs
  deployment)*
- **The first option in any dropdown could render as unreadable white text on a white background:**
  whichever option a dropdown opens on with nothing selected yet (always the first one, e.g. a
  race gate's "reachable from" picker before a choice is made) was picking up the browser's own
  default focus highlight with no color override, anywhere in the app, not just this one dropdown.

## [1.6.0] - 2026-08-21

### Added
- **Hunter: timed mode**, an alternative win condition alongside the original waypoint route:
  hunters have a configurable number of minutes to catch the fugitive, who otherwise wins by
  survival once the clock runs out. No route/waypoints exist at all in this mode; the HUD shows a
  live countdown instead of waypoint progress. Configurable per-arena default and per-start
  override, same as every other Hunter setting. *(server: `services/hunter.lua`,
  `services/hunterGrid.lua`, needs deployment)*
- **Hunter: session settings shown in the lobby**, not just before starting: vehicle pool
  restrictions, respawn strategy/penalty, reset-lock distance, and reveal distance are now visible
  in a collapsible section of the lobby/countdown/hunt status panel.
- **Races: branching paths**, a new opt-in per-race toggle. Gates can have more than one valid
  "next" gate (parallel alternates, forks that rejoin later, shortcuts) instead of one fixed
  sequential order. Authored via a flat "Reachable from" parent/child picker on each gate. No
  graph/tree view yet, by design. A gate's position in the route ("step") is fully derived from
  these links automatically, never manually set, so it can't drift out of sync with what's
  actually connected. Sectors and the "limit visible gates" display option are automatically
  disabled for a branching race, since both are ambiguous once a route can genuinely fork.
  *(server: `services/races.lua`, `services/raceGrid.lua`, needs deployment)*
- **Races: importer for legacy BeamJoy Free races**, in the same "Legacy Import" section (Core
  config tab) as the existing Hunter arena importer. Non-destructive: every convertible race is
  added as a brand-new race with a fresh id, never overwriting anything already in the list. A
  name collision with an existing race is skipped and reported instead. Converts BJI's own
  parents-by-name waypoint graph into this fork's gate/branching model, sizes gates from the
  source checkpoint radius, and derives gate facing from the route's own shape rather than
  trusting BJI's captured rotation (a proximity checkpoint has no meaningful facing to begin with).
  *(server: `services/races.lua`, `services/hunter.lua`, needs deployment)*

### Fixed
- **A slider configured with any step other than 0.1 (e.g. the Hunter reset-lock distance, meant
  to move in 10m increments) actually settled on arbitrary ~1m values:** the shared slider
  component rounded every drag to the nearest 0.1 unconditionally, ignoring its own configured
  `step` entirely. This affected every stepped slider app-wide, not just Hunter's.
- Hunter's fugitive reset-lock toast (shown when a hunter gets too close to reset/recover) replaced
  with a persistent HUD indicator. A one-off toast was easy to miss for a state that can hold for
  a while.
- **Branching-race "Reachable from" dropdown showed no selectable options at all:** its options
  were built by calling a function directly from the template instead of binding to a precomputed
  property, the pattern every other working dropdown in this codebase actually uses.
- **The remove button on a "Reachable from" chip didn't remove anything:** a nested list inside
  the per-gate parent list shadowed the outer gate index AngularJS was actually needing, so the
  wrong gate object (or none at all) got mutated on every click.
- **A branching race's progress could get permanently stuck one lap in, showing no further gate
  progress on any path:** closing the loop (re-crossing the route's own starting gate to complete
  a lap) used to require the exact same explicit "reachable from" link as any other gate, an
  easy-to-forget backward link that silently froze all further progress once missed. A loopable
  race's own starting gate is now always a valid crossing regardless of that link.
  *(server: `services/raceGrid.lua`, needs deployment)*
- **A branching race's gate counter could show a much higher total than the route actually has:**
  a gate's position in the route ("step") used to be an independently hand-set field, which a
  branch alternate created after its siblings had no way to default correctly on its own; now fully
  derived from the actual "reachable from" links instead of trusted from manual input.
  *(server: `services/races.lua`, needs deployment)*
- A branching race's in-world path line connected gates by their raw array order regardless of
  actual topology. Now draws the real "reachable from" links instead.
- A branching race's Results screen still showed a sector-time column (and a meaningless
  "Theoretical" time equal to the whole lap) even though sectors are supposed to be disabled
  entirely for that mode.

## [1.5.0] - 2026-08-17

### Added
- **Vehicle Pool Presets**: a new dedicated Config tab to create, name, and manage reusable pools
  of vehicles (captured once), then selectable from any race's Pool vehicle restriction (in the
  race editor) or picked fresh at start time, instead of authoring a pool separately per race.
  Built generically enough to be reused by future non-race gamemodes too. A shortcut "edit preset"
  button appears next to a race's pool restriction in the Activities menu for anyone with the new
  permission below. *(server: new `services/vehiclePresets.lua`, `dao/vehiclePresets.lua`, needs
  deployment)*
- New `EditVehiclePresets` permission (default rank `mod`), gating the new Config tab.
- **Streamlined in-lobby paint picker** for single-config and Pool vehicle-restricted races: the
  full native paint list, across all 3 paint slots, applied live with one click. No need to open
  BeamNG's own tuning menu.
- **"Allow tuning" option** (race editor + start options, default **on**) for single-config, Pool,
  and Race-defined vehicle restrictions. When turned off, tuning variables (tire pressure,
  gearing, anti-roll bars, differential, ...) are locked to the captured setup alongside parts, for
  a genuine "spec car, spec tune" mode. Paint is always free regardless of this setting.
  *(server: `services/races.lua`, `services/raceGrid.lua`, `services/vehiclePresets.lua`, needs
  deployment)*

### Changed
- **Pool vehicle restriction now matches by the vehicle's actual captured parts**, not by which
  saved config file it was loaded from, resolving the "Known unresolved" issue noted in 1.4.0
  below. Repainting or adjusting tuning after picking a pool vehicle no longer invalidates it
  (unless "Allow tuning" is off, in which case only tuning changes count against it, while an actual
  parts swap still always does, in both Single Config and Pool modes).

### Fixed
- Vehicle-restriction tuning comparison used exact floating-point equality on values that cross a
  JSON round-trip on their way to the check, which could reject a perfectly matching car (with
  "Allow tuning" off) for no reason at all. Now compares with a small tolerance instead.
- Vehicle preset dropdowns (race editor's Pool picker, start-options' Pool picker) rendered no
  options at all (the only native HTML `<select>` in the whole UI, which doesn't work in BeamNG's
  off-screen-rendered UI); switched to the app's own dropdown component like everywhere else.

### Known unresolved
- Paint still can't be independently locked the way parts and (now) tuning can: it's always free
  regardless of any restriction setting. A future pass may add its own toggle for it, following the
  same pattern "Allow tuning" just established.

## [1.4.0] - 2026-08-16

### Added
- **Race leaderboards**: per-race personal-best/record tracking with a dedicated leaderboard
  button (small bulleted-list icon) next to each race in the browse list. Shows the top 100 times,
  with the viewing player's own rank/time pinned separately below if they're outside it, and the
  vehicle/config actually used for each time (showing "(custom)" if it doesn't match a saved
  config). A new-PB/new-record popup shows on finish. Retiring or DNF'ing still submits whatever
  best lap was already completed, instead of only a full finish counting. Saving an edited race
  now wipes its existing leaderboard, with a confirmation warning naming the record count (skipped
  if there are none). *(server: `services/races.lua`, `services/raceGrid.lua`, needs deployment)*
- **Vehicle restrictions** for races, chosen per race in the editor: **Free** (default), **Single
  Config** (every participant is force-spawned into one exact captured vehicle, including a fully
  custom/never-saved setup, not limited to a saved `.pc`), and **Pool** (a curated list of
  saved-config vehicles a joining participant picks from via the native vehicle selector,
  pre-filtered to just the pool). At start time, whoever starts a race independently chooses Free
  / a fresh Single Config captured from their own current vehicle right at that moment / the
  race's own authored restriction ("Race-defined", offered only when the race actually has one). A
  restriction-violating attempt is excluded from the leaderboard. A missing vehicle mod or an
  unshareable personal saved config is caught and explained rather than silently stranding a
  player carless. *(server: `services/races.lua`, `services/raceGrid.lua`, needs deployment)*
- "Disable gravity changes" anticheat option (race editor + start options, default on): actively
  re-asserts the server's expected gravity every frame during a race, since gravity has no native
  BeamNG keybind to block outright the way other anticheat options can.
- Starting a race with any anticheat or vehicle-restriction option disabled now shows a
  confirmation warning that the attempt won't count on the leaderboard.
- A debug console command to seed a race's leaderboard with fake entries around a given time, for
  testing formatting/pagination.

### Changed
- Slow-motion and pausing are no longer a per-race toggle: always blocked and actively reasserted
  for every race (matching the other anticheat options, but with no opt-out, since neither was
  ever a legitimate racing input to begin with).
- Race editor's "Reverse" button now keeps a loopable race's start/finish line in the same
  physical spot, only flipping the direction of travel around the loop. It used to relocate the
  start/finish line to wherever the old last gate happened to be.
- Race results/leaderboard panel background is now slightly transparent instead of fully opaque.
- Race editor's Vehicle Restrictions section moved to the top of the settings list, with its own
  divider.

### Fixed
- **The vehicle selector's own search/type filters had stopped working entirely:** a global
  spawn-permission wrapper was replacing the native filtering function outright instead of
  layering on top of it, so no filter criteria (only spawn permission) was ever actually checked.
- Traffic vehicles were incorrectly exempted from the solo-race ghost visual reversal (rendered
  solid instead of translucent): the check used to key off a flag that's also true for local
  traffic, not just the racer's own vehicle.
- Staff/owner could bypass the slow-motion/pause anticheat block via the Environment settings
  panel, which reaches the game's simulation-speed API directly. The previous block only covered
  the keybind path.
- A race saved before the vehicle-restriction feature existed (or simply never re-saved since)
  could trigger a spurious "anticheat options disabled" warning on every start regardless of the
  real toggle states. Legacy races are now backfilled to a real "no restriction" value on load.
  *(server: `services/races.lua`, needs deployment)*
- A long vehicle-restriction note in the Activities race list, or a long tooltip anywhere in the
  UI, could widen the whole window instead of wrapping.
- Race info panel: a low-gate-count/high-sector-count race only ever recorded times for the first
  couple of sectors; the best lap wasn't highlighted like it already was in the Live tab; the date
  column stretched to fill the panel.
- Race info panel now waits ~3s before auto-opening on finish, so it doesn't visually collide with
  the finish popup.
- Leaderboard's vehicle column was always blank; the leaderboard and start buttons were visually
  mismatched in size (start button switched to a plain icon).

### Known unresolved
- Vehicle Pool restriction mode currently rejects *any* live edit to a matching vehicle (paint,
  tuning variables, or actual parts alike) as a mismatch, since it keys off the vehicle's own
  "loaded from an exact file" state, which BeamNG clears on any live edit regardless of what
  actually changed. Deliberately left as-is for now: a future pass is planned to allow
  customizing exactly which kinds of changes (parts / tuning / paint) are permitted per
  restriction, most likely by switching Pool's match logic onto the same parts/vars/paints
  comparison Single Config mode already has.

## [1.3.2] - 2026-08-15

### Added
- **Reverse** button in the race editor: reverses gate order and flips each gate to face the new
  direction of travel. Start positions are left untouched: where the grid should sit for a
  reversed direction is a track-specific call, so it's flagged for the author to double check
  rather than guessed at automatically.
- Race editor ground-snapping now has a switchable height source, cycled with the existing
  snap-to-ground button: off (red) → terrain height (green) → raycast (blue). Terrain height reads
  the map's real heightmap directly, so it can no longer snap a gate into tree/foliage collision,
  but some maps (Gridmap) have a visible ground that isn't real terrain at all, so raycast (the old
  behavior) is kept available for those.
- An **About** section in the Settings tab showing the installed version/build and a link to the
  GitHub repository.

### Fixed
- **Traffic never actually spawned** once the amount or max-per-player sliders were touched:
  their typed values were sent to the server as strings, and the traffic balancer's own comparison
  against them threw a runtime error every time, silently leaving every player's traffic
  allocation at 0 regardless of what the settings said. *(needs deployment: `services/traffic.lua`)*
- **Phantom `chatBroadcast` events kept firing** on their configured interval even after deleting
  the last broadcast message. Enabling the feature was never re-checked against whether there was
  anything left to actually say. *(needs deployment: `services/broadcast.lua`)*
- **DNF'd/finished participants' vehicles still weren't coming back**, even after the 1.3.0 fix:
  that earlier fix (defaulting `vars`/`paints` to `{}`) was a real, worthwhile bugfix but never
  actually the cause of the crash. Found via a debug-injected fake participant (simulating a second
  player without needing one) that the restore's spawn config used `format = 4` (the game's own
  *multi-vehicle* config wrapper, which expects a `vehicles` array the restore never provided)
  instead of `format = 2`, a real single-vehicle config. Every restore attempt was crashing the
  game's own spawn code on this, unconditionally. *(needs deployment: `services/raceGrid.lua`)*

## [1.3.0] - 2026-08-14

### Added
- **Race system** (the largest addition): full grid-based racing, solo hotlapping and
  head-to-head, with join/leave/ready/cancel/retire, gate-crossing detection, lap tracking, a
  leaderboard, DNF handling, configurable respawn strategies, and an in-world 3D gate/start editor
  with translate/rotate gizmos and edge-resize handles. Race authorship tracking (non-staff players
  can only edit/delete races they created). Configurable per-race defaults: laps, respawn strategy,
  joinable/multiplayer toggle, phase timers (grid timeout, ready timeout, countdown), DNF handling,
  and auto-spectate-on-finish. Finished/DNF popup feedback, vehicle restoration after a race ends,
  and a "Retire and spectate" option alongside "Leave". *(new server files
  `services/races.lua`, `services/raceGrid.lua`; needs deployment)*
- **Map voting**: `/votemap <name>` starts a vote (any connected player), `/votemap`/`/votemap join`
  toggles your own vote, `/votemap cancel` stops it (creator or staff). Passes at a majority
  threshold (min. 2 votes) within 30s, with a live status panel showing the target map, vote
  count, and countdown. A lone connected player switches instantly with no vote needed. *(new
  server file `services/mapVote.lua`, needs deployment)*
- **Vote-kick**: `/votekick <player>` starts a vote (staff excluded, they already have direct
  `/kick`), `/votekick`/`/votekick join` toggles your own vote (staff and the target can't vote),
  `/votekick cancel` stops it (creator or staff only). Passes at a majority of eligible voters
  within 30s, with a live status panel showing the target, vote count, and countdown. *(new server
  file `services/kickVote.lua`, needs deployment)*
- **Chat commands** ported from BeamJoy Free plus new additions: `/kick`, `/mute`, `/unmute`,
  `/ban`, `/tempban`, `/unban`, `/setgroup`, `/freeze`, `/engine`, `/tpfrom`, `/tp`, `/map`,
  `/race ready|leave|cancel|retire`. `/help` lists only commands the caller has permission for.
  *(server: `chatCommands.lua`, `players.lua`, `maps.lua`, `raceGrid.lua`, needs deployment)*
- **Teleportation**: "Teleport To" (self-directed, rate-limited via a configurable
  `Freeroam.TeleportDelay`, blocked mid-race, staff-exempt) and "Teleport From" (mod-permission
  server-relayed summon, no position data crosses the server) as two new player-list action
  buttons, plus `/tp`/`/tpfrom` chat command equivalents. *(server: `players.lua`, `config.lua`,
  needs deployment)*
- Draggable/resizable main and config windows, with position/size persisted per window.
- A reusable confirmation-modal component (`cmps/confirm`), used for a "discard unsaved changes?"
  guard when closing the config window or switching tabs with an unsaved race edit open, and for
  the race editor's "Save As New" name prompt.
- Race list now shows grid-slot count and distance under each race name.
- Typed values above a slider's normal maximum are now accepted (up to a hard cap) for gate
  width/height, laps (500), and all four race timer settings (600), not just draggable within the
  visible range.
- **Manual sector boundaries**: races can now flag specific gates as sector boundaries directly,
  instead of always relying on an automatic even-by-distance split. Falls back to the automatic
  split if nothing is flagged. Sector labels in both the editor and live race now show the actual
  sector number.
- **Gate nametag and visible-gate-count race options**: toggle floating "Gate N" labels on/off
  during a race, and optionally limit rendering to only the next N (1-5) upcoming gates for long or
  dense tracks. The lobby (grid) phase always shows every gate regardless, so players can see the
  full layout before starting. Defaults to nametags off, limited to 2 gates.
- Current sector is now shown in the race HUD, below the current gate.
- Live lobby countdown feedback ("Starting in Ns" once everyone's ready, "Lobby closes in Ns"
  otherwise) in the Activities tab's status panel. Previously only the COUNTDOWN phase had this.
- New `EditSafeZones` permission, gating both the SafeZones and General config tabs from players
  who don't hold it (previously always visible to anyone who could open Config at all). *(server:
  `services/permissions.lua`, `services/activityConfig.lua`, needs deployment)*
- An "Edit" button next to the Racing category on the Activities tab opens the race editor
  directly for any `EditRaces` holder, not just staff digging through the Config window's own tab
  list.
- "Ghost backmarkers" race option: once a leader gains a full lap of real gate-progress on a
  trailing racer, that racer ghosts (against everyone, since BeamNG has no selective collision)
  until they catch back up.
- "Disable collisions" race option: ghosts every participant for the entire race, not just the
  grid phase, regardless of solo/multiplayer participant count.
- Race names are now capped at 40 characters, enforced both in the editor's name field and the
  "Save as New" prompt.
- Configurable respawn-ghost protection: an explicit enable toggle (replacing an earlier
  slide-to-max "disabled" sentinel that could trip config validation) plus a configurable timeout
  (default 10s) and an extra buffer distance vehicles must clear before un-ghosting. A trailer
  attached to the local vehicle now bypasses this distance/contact check entirely, so towing
  something can't leave a vehicle stuck ghosted indefinitely. *(server: `services/config.lua`,
  needs deployment)*
- BeamJoy-Main's default on-screen position moved lower (~60% down the screen).

### Fixed
- **Unicycle/walking character was never visible**, in free cam or otherwise. Root cause:
  `camera.lua` was deleting the player's own unicycle the instant free cam engaged (the one
  camera mode the base game ever renders the walking character in at all).
- **Chat messages never appeared** after typing and sending, even though sending itself worked:
  this mod's own incoming-message handler had been stubbed to a no-op during an earlier BeamNG
  0.39 compatibility pass and never reconnected to anything. Now reuses BeamMP's own native
  `addMessage()`.
- **Non-staff players with a config-tab permission (e.g. edit-races) couldn't open the config
  window at all:** three separate places were blanket-checking staff status instead of the
  actual granted permission.
- **UI could silently go stale after a Lua→UI push:** the central event handler never wrapped
  work in an Angular digest, so a bound value could update internally but not actually re-render
  until some unrelated click or timer happened to trigger the next digest. Explained several
  separately-reported "this button does nothing" symptoms at once.
- **Race editor rotate gizmo would flip 180° instantly** on any rotation, even though the native
  gizmo widget itself rendered correctly the whole time. It was reading rotation from the gizmo's
  live transform every frame during the drag, which is unreliable mid-drag; now reads it once, at
  drag-end.
- **Drag-to-reorder gates in the race editor was broken three separate ways**: native HTML5 drag
  was swallowing the mouseup a custom drag tracker needed; the visual drop-zone padding was on the
  wrong (non-interactive) element; and a reordered index was being sent as a concatenated string
  instead of a number, corrupting the value server-side received.
- A generic `table.removeAll` helper was referenced but never actually defined anywhere in the
  codebase. It threw an error on every call.
- **"Finished screen disappears almost instantly":** every delayed popup-hide in the race runner
  was passing seconds where milliseconds were expected, firing near-instantly regardless of the
  intended duration.
- **Race grid timer/countdown values could be silently overridden or discarded** server-side:
  the countdown clamp didn't match the client's own allowed range.
- Menu/list scrolling felt sluggish. It was accelerating an element that never actually had anything
  to scroll; now finds the real scrolling ancestor.
- Players could ready up in a race with no vehicle spawned.
- Rapid clicks on a gate width/height number box's spin arrows only applied every other click.
- Slider drag-and-type editing had several rounds of regressions (values snapping, live update
  breaking); settled on a mode-toggle design (slider vs. typed entry, never both live at once)
  that resolved the whole bug class.
- The race editor's pinned header/toolbar could visually overlap the scrolling gate/start list;
  rebuilt as a real flex layout instead of a sticky overlay.
- Closing the config window via the ImGui menu (rather than the in-window close button) bypassed
  the discard-unsaved-changes prompt entirely.
- `MaxCars` server setting was silently forced to 200 on every server start regardless of the
  admin's actual configured value. *(server: `services/core.lua`, needs deployment)*
- `nametags.lua` was toggling collision on the player's current vehicle every single frame just
  to keep it out of the nametag hover raycast.
- A vehicle-model permission check (`onBJRequestCanSpawnVehicle`) had a Lua operator-precedence
  bug that silently disabled rejection of unlisted models.
- **DNF'd/finished players' vehicles never came back once the race ended:** confirmed from a live
  console capture (not just static tracing) that `core_vehicles.spawnNewVehicle` was crashing
  inside the game's own native spawn code (`bad argument #1 to 'ipairs'`) whenever the saved
  vehicle's `vars`/`paints` were `nil`, which is the normal case for a vehicle with no runtime
  tuning or custom paint (i.e. most vehicles, not an edge case). Both now default to empty tables.
- The very last participant to finish/DNF a race (whose own action completes the whole session)
  no longer has their own vehicle needlessly deleted for auto-spectate, since there's nobody left to
  spectate, and it would've just been restored again moments later anyway.
- **Real multiplayer race-start collision risk**: every participant transitioning from ghosted to
  solid together at the green light had a narrow window where two nearby cars could both perceive
  each other as "still ghosted, safe to ignore" and un-ghost simultaneously while overlapping,
  materializing solid inside each other.
- Camera would flicker every frame if the player tried to change camera during a race countdown.
  The forced-camera logic was cycling the camera ring one step at a time instead of jumping
  straight to the locked camera.
- The laps option was missing from the start-options panel for every race, even loopable ones.
  The trimmed race-list payload sent to the UI never actually included the `loopable` field.
- Ghost-timeout slider showed raw `{{...}}` template text instead of rendering: an invalid
  `{{}}`-interpolated value on a one-way expression binding (`<?`) threw a syntax error that
  aborted the rest of that component's compilation.
- **Toggling the global "Respawn ghost timeout" or "Collisions mode" setting visually reverted
  itself right after saving:** the broadcast that pushes config data to the UI never actually
  included the `Freeroam`/`Voting` sections at all, so any unrelated config save anywhere on the
  server reset those two accordions back to their hardcoded UI defaults.
- A player DNF'ing as the very last active racer didn't reliably end the session for everyone,
  including spectators. Several call sites weren't re-checking session completion after DNF/Leave.
- Race-info panel column misalignment, finally traced to a global stylesheet rule with higher CSS
  specificity than the panel's own table styles, silently overriding two earlier fix attempts.
- Sliders app-wide weren't resizing with their container: a custom element defaults to
  `display: inline`, so `width: 100%` had never actually applied to any `bj-slider` anywhere.
- Self-teleporting (both this mod's own "Teleport To" and BeamNG's native "drop vehicle at
  camera" action, bound to F7 by default) was still possible during a race's COUNTDOWN freeze, and
  an earlier partial fix incorrectly exempted staff/owner accounts from the block.
- BeamJoy-Main's default position change had no effect for anyone: a duplicated, never-updated
  hardcoded position table was what actually drove the rendered default, not the app's own
  manifest.
- Respawn-ghost distance's own un-ghost safety check retried forever with no bound, defeating a
  configured timeout entirely if a vehicle happened to be parked somewhere crowded; separately,
  disabling the timeout altogether left vehicles ghosted forever even when standing completely
  alone, since the code never actually attempted to clear the ghost in that mode at all.
- BeamNG's native vehicle recovery/rewind was still usable during a race's COUNTDOWN freeze.
- **Grid-session timer settings genuinely weren't taking effect** (previously listed below as
  unresolved). Root cause found: the joinable/multiplayer flag was resolved with a plain `OR`
  that couldn't represent an explicit "off" override, so unchecking Multiplayer for one attempt
  was silently ignored whenever the race's own saved default had it on, leaving the grid timers
  "active" for a session that should have been solo.
- "1/4 joined" and "Waiting for players" text no longer shown for solo (non-joinable) races.
- The spectate HUD timer only updated when the spectated racer crossed a checkpoint, instead of
  ticking smoothly every frame like the active-racer HUD already did.
- The ahead/behind gap indicator on the race HUD went blank for the entire stretch between a
  racer crossing the start/finish line and actually completing a full lap ahead, instead of
  showing a continuous value.
- The race name character-limit counter in the editor rendered off-screen regardless of window
  width.
- Dragging a gate's width/height handle over uneven terrain now only ground-snaps once, at
  mouse-release, instead of risking a mid-drag jump.
- Chat message color pickers removed from the settings menu: non-functional since chat moved to
  native BeamMP message rendering, which only supports its own fixed color codes.

### Known unresolved
- The race editor's height-resize handle is unusable when the camera is pointed at open sky with
  nothing behind the handle. Four fix attempts so far, none successful; paused pending better
  diagnostic evidence.
- "Ghost backmarkers" doesn't appear to actually ghost a lapped racer in testing. The entire
  server/client chain reads correct in isolation and no bug has been found yet; needs a console
  capture from a repro where a real lap gap should have triggered it.
