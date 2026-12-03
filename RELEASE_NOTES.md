# BeamJoy Sandbox, release notes

- **Version:** 2.2.0
- **Builds:** server **2507**, client **2799**
- **Previous public release:** 2.1.1

2.1.0 and 2.1.1 were one large body of new features: race phases, new start types, pits. 2.2.0 is
mostly fixes, nearly all of them reported from live servers. The three biggest are a lost lap, a
lost car and six seconds of startup. The new features are smaller: several hunter and infected
arenas per map, a searchable race list, a ghost button, and a way to keep a race's times when you
edit it.

---

## Updating

This release changes **both the server and the client**, and does not work half-updated. Eight
entries below have a server half and a client half designed together. Against an old build on the
other side: races keep sending splits the new server no longer repeats, wait ten seconds for an
answer that now comes at once, count a checkpoint crossed before the green light as nothing, the
new "Save, keep times" button quietly doesn't keep them, ghosting a car does nothing, and Hunter
and Infected look unavailable on every map.

The one exception is the plugin API's `showIf`. If either side is old, every option is drawn as
before.

### Automatic, from in game

BeamJoy checks GitHub for a new version every 6 hours and tells the server's owners in game.

1. An owner types **`/bjupdate`** in chat, or **`bj update`** in the console. `/bjupdate check`
   only looks, without installing.
2. **Restart the BeamMP server** when it reports the install finished.

It replaces `Resources/Server/BeamJoyServer`, `Resources/Server/BeamJoyServerHooks` and
`Resources/Client/BJ.zip`, moving the old ones to `BeamJoyData/update/backup-...`. If any can't be
moved, everything goes back as it was. **`BeamJoyData` (races, players, settings, leaderboards) is
never touched.**

- Players install nothing. Their game downloads the server's `BJ.zip` on their next join. They
  should clear their cache first, and each needs to **restart BeamNG once** for this release's
  client strings.
- Updates come from GitHub releases. `bj update channel development` follows the development branch
  instead; `bj update channel` says which is in use.
- Needs `curl` (built into Windows 10 1803 and later), plus `unzip` and `zip` on Linux. A missing
  tool is reported to whoever asked, with how to install it.

### Manual

1. **Server:** replace `Resources/Server/BeamJoyServer` and `Resources/Server/BeamJoyServerHooks`,
   and put the new `BJ.zip` in `Resources/Client`. That is the copy players download, so a stale
   one leaves the whole server on the old client.
2. **Restart the BeamMP server.**
3. **Singleplayer or client testing:** `BJ.zip` into your own BeamNG mods folder.
4. **Restart BeamNG once.**

### What happens to your data

- **Hunter and infected arenas become a list**, since a map can now hold several. A map's existing
  arena reads back as its first, named **"Main arena"**, and the file is rewritten the first time
  anything on that map is saved. Nothing to migrate by hand. A deleted arena doesn't reappear, and
  a legacy BeamJoy Free import still brings in BJI's one arena per map under that name, so
  re-importing replaces it instead of stacking copies.
- **Recorded times are kept.** Nothing here clears a leaderboard.
- A race, hunt, infected game or derby running when the server restarts does not survive it, as
  always.

---

## Highlights

- **A gate you drove through can no longer go uncounted.** It cost a live 25-lap racer seven laps,
  with nothing in any log.
- **A car the mod hands you no longer counts against your vehicle cap twice**, which could leave a
  player in free cam with no car for a whole round.
- **Vehicle presets built on BeamNG 0.39 work on 0.40**, and shared builds can be updated with new
  **Spawn** and **Update** buttons.
- **Several hunter and several infected arenas per map**, each with its own name and defaults, as
  derbies already had.
- **Editing a race no longer always throws its times away.** "Save, keep times" sits beside "Save,
  clear times".
- **Staff and plugins can ghost a player's car**, from the player list or a right-click on the car.
- **The race editor's list has a search box, a filter and a sort.**
- **Checkpoint and countdown sounds** from the game's own time trials, off by default.
- **Busy races stay on the server's fast path all race.** Three payloads that grew with the race
  are gone, and a crossing is confirmed to one racer instead of broadcast to all.
- **Six seconds off startup.** Bundled races are parsed once a boot instead of three times.

---

## Races

### Keeping a race's times

Saving an edited race always threw its recorded times away, and your only say was not to save. The
reasoning holds (gates and layout can change) but not always: renaming a race or nudging one prop
cost it every lap anyone had set.

The confirmation now offers two answers where there is something to lose: **"Save, keep times"**
beside **"Save, clear times"**, with Cancel where it was. Both save, so neither hides behind
Cancel. Clearing is the red one, and is what every save did before. A race with no times asks
nothing new.

### Checkpoint and countdown sounds

Off by default, under **Settings › Races**. On, the countdown ticks once per light or per number,
the green light gets the game's own "go", and each checkpoint you cross gives the ping from the
game's time trials. Passive runs sound their checkpoints the same way, with no countdown, since
they start by being driven through.

The ping plays where your car crossed rather than where the server later agrees it did, so it lands
with the car. Your own crossings only: a field of thirty-two would otherwise be thirty-two pings.

### The race browser

The editor's race list was one flat list in server order. Fine for eight races, useless by the
fortieth. It now has the same toolbar as the race picker in the main window:

- a **search box** for a name or author,
- a **filter** for your own races, grid or passive, loopable, freeroam-capable, with a pit lane,
  with props, or with times set,
- a **sort** by name, newest or oldest.

Searching shows "no matches" rather than looking like the races vanished.

### Race fixes

- **A gate you drove through could go uncounted, costing the whole lap, with nothing logged.** From
  a live 25-lap race: *"a gate would not register every 2 laps, and the gate that failed would move
  back one gate each time"*. That player finished 7 laps down.

  The game watches one gate at a time and used to take which one from the server's echo of your last
  crossing. Detecting a crossing needs the previous frame's distance to the gate plane, so a gate
  that becomes the watched one only *after* you pass it can never be detected that lap. Nothing is
  sent, the server never hears of it, nothing is logged. The server then refuses every later gate
  until you come round again, costing a full lap.

  In that player's log the echo normally took **115 ms**, and under half a second 98 % of the time,
  but 3 of 445 took 5 to 13 seconds, and every one of those where the car was still moving lost the
  next gate. The game already knows which gate it reported, so it no longer waits: it moves on the
  moment it sends, and the server's reply still has the final word. Transit time can now be as bad
  as it likes. The server's refusal of an out-of-order gate is also logged now, with who, which
  gate, which was expected and when.

- **A checkpoint crossed before the green light counted for nothing and cost the jumper the rest of
  the lap.** A lights start hands your car back on the first light, which is what makes jumping
  possible, but checkpoint detection began only at the formal start. The checkpoints are armed from
  the first light now. A crossing before the green is credited at zero, so nobody gains time by
  going early, and that lap is left out of best lap and best sectors, like a lap that touched the
  pit lane. Such a crossing is also proof of a jump start in itself, so the penalty no longer rests
  on the jumper's own game reporting it.

- **A refused crossing is now said out loud.** Refusals returned in silence, so "refused", "still
  on its way" and "lost" looked identical, and the game could only hold its guessed gate for ten
  seconds. Told outright it realigns in one round trip, 115 ms measured. A silent refusal on a
  **branching** race is written to the server log too.

- **Required pit stops are a phase's own rule.** The stop count was the event's, so practice and
  qualifying asked for the same stops as the race. Phases have always been able to set their own, so
  the event no longer asks for any: a phase left on "as the event" requires none, and the start
  menu's Required stops only appears for a race without phases. The penalty per missing stop stays
  the event's.

- **Your own pit box outline is out of the way by the time you reach it.** The upright outline picks
  your box out of the row, but stood straight across your view as you nosed in. It is now full
  height from about 14 m out, shrinks as you approach, and is gone by about 5 m, leaving the striped
  floor in your colour. Other boxes and the editor's are unchanged.

---

## Hunter and Infected

**A map can hold several hunter and several infected arenas, as it already could derbies.** Both
modes were one arena per map, unnamed, so building a second meant overwriting the first.

- Each arena has its own name and saved defaults, and the editor gets the derby editor's arena bar:
  a picker, **+** for a new one, and a delete with a confirm.
- Starting a hunt or round asks which arena when a map has more than one, and that arena's defaults
  fill the start form. A map with one arena behaves exactly as before.
- The open-lobbies list says which arena a lobby is on, and a lobby whose arena was disabled or
  deleted is no longer offered.
- A running game is unaffected. It has always worked from its own snapshot, and several hunts can
  still run on one map at once.

Deliberately not copied from derby: no world marker and no Big Map pin. A derby arena is a place you
drive to; a hunt covers a whole map.

File migration is automatic, see **What happens to your data**.

---

## Vehicles and presets

- **Vehicle presets built before a game update work again.** Reported directly: pools made on
  BeamNG 0.39 "aren't compatible anymore". A preset refused the very car it had handed out. The game
  is what changes the car: loading a configuration replaces any part that no longer fits its slot,
  drops a slot that no longer exists, and fills a new slot with its default. 0.40 did all three to
  the racing seats alone, besides narrowing the marker-light slots.

  A preset entry is now compared against **what this game builds from it**, through the game's own
  loader. That covers the next game update too, with no list of renamed parts to maintain. Mods are
  covered the same way: a mod you don't have resolves to the same stand-in on both sides, so your
  car still counts. A preset captured on the current game still matches outright, at the same cost
  as before. A race's required vehicle, the derby, hunter and infected pools and Infected's forced
  vehicle all used the same gate, so all are fixed.

- **Shared builds can be brought up to date.** The fix above copes with a build that spawns as
  something slightly different, but the build itself still describes the old car. A build in a
  vehicle preset has two new buttons beside "Retake photo": **Spawn**, which puts you in that build,
  and **Update**, which replaces its parts, tuning, paint and photo with the car you're in, keeping
  its name, id and place in every preset using it. Update asks first, since it changes what everyone
  spawns. It runs the same checks a new build does, so a car using parts from a mod the server
  doesn't send is still refused.

- **A vehicle the mod hands you no longer counts against your cap twice.** Reported from an Infected
  round drawing random vehicles: one player got a car while the player who started the round sat in
  free cam with none, every time. Every handout deletes your car and spawns the replacement in the
  same instant, and the cap was read from the server's copy of your vehicles, which only catches up
  a round trip later. The deleted car was still counted, so anyone at their cap had the replacement
  refused. It hit by group rather than role, which is why one player could be fine and another not.
  Two misleading toasts went with it: a refused handout in Hunter and Infected claimed your side's
  vehicles "aren't installed on your game". Each now says the car couldn't be spawned.

- **Your own trailer could stay see-through and unable to collide for the session, the moment you
  hitched it.** A car is ghosted briefly after it spawns or resets, and a vehicle with something on
  the hitch skips the "is anything close?" check, since a trailer overlaps what it tows. That
  exemption asked the game for attached trailers, and the game's walk only descends through the
  *active* half of a hitch, so it found the trailer from the truck and nothing from the trailer. The
  truck was exempt, the trailer never was, and with the truck in front of it the clear could never
  succeed. It now reads the game's own coupled-vehicle adjacency, written from both ends. A second
  fault in the same place, where a forced clear was replaced by an unforced one on the next tick, is
  fixed with it.

- **A ghosted car could turn solid while it was still inside another car.** Reported at a race
  start, and every time on a grid with two slots deliberately stacked: the ghosts dropped under a
  second after the green light with the cars superimposed. The check that holds a ghost until the
  way is clear ignored any car nearby that was itself ghosted, on the grounds that two ghosts
  cannot collide. They cannot, but both cars lift at the same moment, so each treating the other
  as harmless is how both end up solid. It now measures every car nearby whatever its state, and
  it measures better: half a car length from each centre calls two cars in neighbouring grid slots
  overlapping when they are a clear five metres apart, so what that first pass flags now goes to
  the game's own bounding-box overlap, the test it uses to decide a crash happened. This covers
  every kind of ghost, not only a race one: respawn protection, safe zones, pit lanes, a staff
  ghost and the arena games. A car on a hitch is still exempt, as above.

---

## Freeroam, staff tools and the car you're in

- **Staff can ghost a player's car.** A **Ghost** button in the player list beside freeze, engine,
  launch, explode and remove, and at the top of the right-click menu on the car itself, above
  Spectate. No collisions, see-through for everyone, until turned off. For a car wedged where it
  ruins someone's run, or a player who needs moving without losing their car.

  A ghost belongs to the game that owns the car, which is why nobody could ghost anyone else before.
  The server records it and the owner's game applies it under its own reason, so it adds to whatever
  else is already ghosting that car (a countdown, a pit lane, a safe zone) instead of fighting it.
  Turning it off never un-ghosts a racer who should stay ghosted, and it survives a reset, a respawn
  and a rejoin.

- **"Always take the driver's seat" is now a setting under Settings › Vehicle, off by default.**
  BeamNG 0.40 lets a player sit in any seat, and walking to a door seats them there deliberately.
  BeamJoy used to override that every slow update in your own car. It is now opt-in, saved on this
  PC, and has never applied to someone else's car.

  The forcing was also broken, and is fixed for anyone who turns it on. Reported as "right hand
  drive cars spawn occupant + driver camera in back left seat". It moved the player with a call that
  refuses every seat switch while the player may not leave their seat, which is the case for the
  whole of every game mode here, so in a race the correction never happened. It then recorded
  success either way, so one failed attempt made the wrong seat permanent. Both fixed, and the
  driver's seat is read from the car's own data, which is what makes a right-hand-drive car's "FR"
  its driver's.

  With the setting off, a passenger claim in your own car is still awkward inside a game mode: a
  passenger takes the driving action maps away, and seat switching is refused while walking away is
  blocked, which every mode does throughout. That is BeamJoy's own trap and wants fixing on its own
  terms. This toggle is the stopgap.

- **A car stuck on everyone else's screen can now be deleted.** Follow-up to a report of a duplicate
  vehicle leaving "a grey sphere as if it were still there on the server" that staff options
  couldn't delete. The sphere is BeamMP's marker for a vehicle it still knows about whose local copy
  is gone. Two things blocked removal: the server only asked the owner's client to delete, and a
  client can only make that stick while it still has the object, so a car no client could see was
  unremovable by design; and the player list's vehicle actions indexed the local copy without
  checking it existed, so delete threw in exactly the case the action exists for. The server now
  calls BeamMP's own removal, which propagates to everyone, and drops its record instead of waiting
  for a notification that may never come.

- **Removing another player's car from the vehicle selector now asks the server.** Reported as a car
  missing from one client's screen but present on everyone else's. BeamMP only tells the server
  about a destroyed vehicle when it is the player's own, so removing someone else's car locally took
  it off one screen and nowhere else. The selector's remove now sends the same request the player
  list's Delete does, and like that action it is staff only.

- **Teleporting to a player lands beside them, not on top of whatever is above them.** The teleport
  left `cling` on, which re-snaps the car to whatever a ray from 10 m up hits first, so a player
  under a bridge, in a tunnel or in a multi-storey put the arriving car on the roof. The destination
  is another car's position, so the ground under it is already right.

- **A crew leader who rejoined came back as an ordinary member of their own crew.** While a leader is
  offline the crew is handed to an online member, and that was permanent. A crew now remembers whose
  it is (whoever made it, or the last member a leader promoted) and hands it back within a second of
  them rejoining, while a stand-in holds it only while they are away. Leaving or being kicked is
  still final.

- **The delivery HUD's Unstuck and Abandon buttons no longer need the Focus control.** They sit
  behind an always-visible **Actions** button like the race HUD's, with the Focus binding shown
  beside it. Before, a player who never bound Focus couldn't reach either during a job.

---

## Windows and controls

- **The config window's background can be made solid, or removed.** A number in its title bar beside
  minimise and close. Each click adds 20 %, from the 60 % it starts at to fully solid, then to
  nothing, then round again. Remembered per window, per player, like position and size.

- **A binding for the editors' move / turn handles.** **T** by default, which the game leaves free,
  beside the Shift+J focus one, and rebindable in the game's controls menu. It switches the handles
  on whatever is selected between moving and turning, in every editor: races, props, pit boxes,
  hunter, infected, derby, safe zones and the freeroam editors. It does nothing while nothing is
  selected. Scale stays on its button, since only the safe-zone editor has one.

---

## Performance

Three payloads in a race grew for as long as the race ran. Races were the only mode affected:
Hunter, Derby and Infected track counters only, and Deliveries and Bus rebuild their lists per push.

- **Race updates stopped going out the instant they were ready, partway through every busy race.**
  The server has a fast path for small messages (under 4000 bytes with nothing queued, straight
  out); everything else joins a pacing queue draining on a 100 ms timer. Every racer's per-lap
  sector splits for every lap so far went out in full on every crossing, about 40 % of each racer's
  row, pushing a six-car update past 4000 bytes at around **lap 5** of 25. Two cars don't cross it
  until lap 34, which is why small sessions never showed it. A crossing's update now carries only
  the lap it closed and the game appends it, while full updates still carry everything. A six-car,
  25-lap race now stays on the fast path throughout, and a four-car one until lap 81.

- **A gate crossing gets its own answer instead of the whole field's standings.** One message did two
  jobs: confirming your crossing, and telling everyone where everyone is. So the small urgent one
  went at the large one's size and the large one at the small one's rate, and since both grow with
  car count the pair cost the product of the two. Thirty-two cars crossing twenty-five gates a lap
  is about fourteen crossings a second, each a full standings table to all thirty-two. They are two
  messages now: a crossing is confirmed to the one racer, small and fixed size, and standings go to
  everybody on their own timer, a little over three times a second. Anything bigger than progress (a
  finish, a retirement, a pit pass ending, the session finishing) still sends the whole session
  immediately, so finishing order is never late. HUD positions can be up to a third of a second
  behind in a very close finish, but the result cannot change: it comes from the lap times the server
  recorded, not the standings anyone saw.

- **Lap times and sector bests are no longer resent to every player on every crossing.** Nothing
  drawn live read them: the standings wanted three numbers and the fastest-sector "purple" wanted one
  table, and all four are computed on the server now and sent as plain numbers. The history is what
  the results panel reads, and that is something you open, so full updates carry it, with a
  crossing's update promoted to a full one whenever the history has gone five seconds unsent.
  Another racer's breakdown is never more than five seconds old, your own stays live because your
  confirmation carries it, and the panel keeps its complete table.

- **Startup: bundled races are parsed once a boot instead of three times.** The console logged
  `'onInit' in 'BeamJoyServer' failed to execute in time and was not waited for`, with BeamJoy's
  "Loading" and "loaded" lines about six seconds apart. BeamMP waits five seconds for a plugin's
  `onInit` then carries on, so the server was reported up while BeamJoy was still starting. Three
  passes run over every map each boot, and each re-read and re-parsed the file, so the same ~14 MB
  of bundled race JSON was parsed three times. Over the 14 maps shipped here that was **4.4 s of the
  6 s**. Each map's file is now parsed at most once per boot, held only while those passes run. A
  bundled course update no longer re-parses its map's file either, worth up to 12 more parses on the
  first boot after an update. What gets seeded, renamed, de-duplicated or merged is unchanged.

  Not a regression from 2.1.x; the bundled races have been this size since 2.0.0. A second stage is
  still open: a file a boot finds nothing to do for needn't be parsed at all, which would take a
  steady-state boot to near zero.

---

## Server and admin

- **A group can be set on a player who isn't connected.** `bj whitelist add` already took the name of
  someone who had never been on the server, but `bj group` and `/setgroup` answered "player not
  found" for anyone not connected right then, so promoting someone who had just logged off meant
  waiting for them to return. Both now check the connected players first, exactly as before, then the
  player database, read the same way: the name exactly, else the one name matching in another case,
  else every name containing it, with the same ambiguity list when several could be meant.

  **They must have joined this server at least once.** That is the whole condition, and it is what
  the lookup is built on: it reads the saved players' file names, so a name no account exists for
  isn't found. A group is stored on the account, so a name nobody has played under would be a group
  given to nobody. That is also why a whitelist, being only a list of names, can take one and this
  can't. The not-found line now says so instead of just listing connected players.

  The group hierarchy and the `SetGroup` permission are checked exactly as before, and every other
  chat command stays connected-only: kick, freeze and teleport have nothing to do to an absent
  player. If you'd rather click than type, the Config window's Database tab never needed this; its
  group dropdown has always worked on anyone in the database.

- **A crash while handling a message from a player is no longer swallowed in silence.** Every message
  a game sends (a gate crossing, a pit action, a chat command, a settings change) is dispatched
  inside a protected call, and the error it caught was assigned to a local variable and dropped, with
  nothing logged. A crash in a handler was indistinguishable from the message never arriving: the
  action didn't happen and the console said nothing. Found while chasing the gate report above, which
  is exactly what this blind spot looks like from outside. The event, the sender and the stack are
  now logged as an error, with the stack captured while the failing call is still live. Passing the
  error to that player as a toast is still to do.

---

## Plugin API

- **`showIf`: one of a plugin's options can hide another.** On a race option, a config tab option or
  a whole section: the id of another of the plugin's options and what it has to be, as
  `{option = "gate", isNot = 0}`, or `is` with a value or a list. The start menu can go by an option
  only the race editor draws, which is the point: a rule belonging to something built into a track
  shows up only on the races that have it. Only drawing changes. A hidden option keeps its value, the
  plugin is still given it, and it returns exactly as it was once the condition holds again. A
  section with every option hidden isn't drawn. A condition naming a missing option, or itself, is
  refused at registration rather than quietly never showing.

  **The bundled `BJRallycross` example uses it**, reported because it asked about joker laps on races
  without one. A race whose "Joker gate" is 0 has no joker lane, so its four joker rules are no
  longer shown for it, and the start menu's whole "Joker lap" section goes with them.

- **`players.ghost`**: the same ghosting staff got, for a plugin.

- **`players.distance`**: how far apart two players are, or a list of them in one call, answering
  every pair. In metres, from the server's own copy of where every car is rather than anything a game
  claimed, the same measurement every proximity check in BeamJoy already makes. An answer is omitted
  rather than guessed when the server doesn't know yet, so a plugin can tell "don't know" from "right
  on top of each other".

- Whether an update is a crossing's or the whole session's is a field the server sets now, rather
  than something the game inferred from `settings` being absent.

The reference is [`BeamJoyServer/api/README.md`](BeamJoyServer/api/README.md), and every `BJ.*` call
carries the same detail as a comment above it.

---

## Notes

- **Server-side, needing the server deployed and restarted rather than just the client:** startup,
  the swallowed-crash log, the offline group change, the server half of the stuck-vehicle fix, the
  crew-leader fix, `players.distance`, the Update half of the vehicle preset entry, the
  plugin-options entry, and both halves of the four race entries, the jumped-start entry, the
  recorded-times entry, the staff-ghost entry and the arenas entry. Everything else is client-side,
  so `BJ.zip` goes out with it.
- **Translations:** this release's new strings are English only, 51 client keys and 2 server keys the
  other thirteen languages don't have yet, plus one console message reworded in English alone (the
  group command's "player not found"). A missing key falls back to English rather than showing blank,
  and the reworded one keeps its old wording elsewhere until they catch up.
- **The experimental tyre changes in the pits** are unchanged from 2.1.1: still behind the switch in
  Config › General › Pits, still off unless a server turns it on, and the known beam miscount in one
  test run of three is still open.
