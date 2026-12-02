# BeamJoy Sandbox — release notes

- **Version:** 2.2.0
- **Builds:** server **2507**, client **2794**
- **Previous public release:** 2.1.1

2.1.0 and 2.1.1 were one large body of new features — race phases, new start types, pits. 2.2.0 is
the round that followed it: almost every entry below started as something a player reported from a
live server, and the three largest are a lost lap, a lost car and a lost six seconds of startup.
The new features are smaller and mostly where you were already looking — several hunter and
infected arenas per map, a race list you can search, a ghost button in the player list, and a way
to keep a race's recorded times when you edit it.

---

## Updating

This release changes **both the server and the client**, and this time it genuinely does not work
half-updated. Eight of the entries below have a server half and a client half that were designed
together; against the old build on the other side, a race will keep being sent splits the new
server no longer repeats, will wait ten seconds for an answer the new server now gives it at once,
a checkpoint crossed before the green light will be reported and thrown away, the editor's new
"Save, keep times" button will quietly not keep them, ghosting a player's car will do nothing at
all, and Hunter and Infected will look unavailable on every map.

The one exception is the plugin API's `showIf`: whichever side is old, every option is simply drawn
the way it was before.

### Automatic, from in game

BeamJoy checks this project's GitHub for a new version by itself, every 6 hours, and tells the
server's owners in game when it finds one.

1. An owner types **`/bjupdate`** in chat, or **`bj update`** in the server console. `/bjupdate
   check` only looks for a version without installing it.
2. **Restart the BeamMP server** once it reports the install finished.

It replaces `Resources/Server/BeamJoyServer`, `Resources/Server/BeamJoyServerHooks` and
`Resources/Client/BJ.zip`, moving the previous ones to `BeamJoyData/update/backup-...`; if any of
them can't be moved, everything goes back as it was. **`BeamJoyData` — races, players, settings and
leaderboards — is never touched.**

- Players install nothing themselves: their game downloads the server's `BJ.zip` the next time they
  join. They should clear their cache before rejoining, and each needs to **restart BeamNG once**
  for this release's client strings, which are read at load.
- Updates come from GitHub releases by default. `bj update channel development` follows the
  development branch instead, and `bj update channel` says which is in use.
- It needs `curl`, built into Windows 10 1803 and later, and on Linux `unzip` and `zip`. A missing
  tool is reported to whoever asked for the update, with how to install it.

### Manual

1. **Server:** replace `Resources/Server/BeamJoyServer` and `Resources/Server/BeamJoyServerHooks`,
   and put the new `BJ.zip` in `Resources/Client`. That is the copy players download in multiplayer,
   so a stale one there leaves the whole server on the old client.
2. **Restart the BeamMP server.**
3. **Singleplayer, or testing a client build:** `BJ.zip` into your own BeamNG mods folder.
4. **Restart BeamNG once.**

### What happens to your data

- **Hunter and infected arenas are rewritten as a list**, since a map can now hold several. The
  single arena a map had reads back as that map's first one, named **"Main arena"**, and the file is
  rewritten the first time anything on that map is saved. Nothing has to be migrated by hand, an
  arena an admin deleted doesn't reappear, and a legacy BeamJoy Free import still brings in the one
  arena BJI has per map under that same name, so re-importing replaces it rather than stacking
  copies.
- **Recorded times are kept** as they were. Nothing in this release clears a leaderboard.
- A race, hunt, infected game or derby already running when the server restarts does not survive
  it, as always.

---

## Highlights

- **A gate you drove through can no longer go uncounted.** The one that cost a live 25-lap racer
  seven laps, with nothing in any log to explain it.
- **A car the mod hands you no longer counts against your vehicle cap twice**, which could leave a
  player in free cam with no car at all for a whole round.
- **Vehicle presets built on BeamNG 0.39 work on 0.40**, and shared builds can be brought up to
  date with **Spawn** and **Update** buttons.
- **Several hunter and several infected arenas per map**, each with its own name and defaults, as
  derbies already had.
- **Editing a race no longer always throws its recorded times away:** "Save, keep times" beside
  "Save, clear times".
- **Staff — and plugins — can ghost a player's car**, from the player list or a right-click on the
  car itself.
- **The race editor's list of races has a search box, a filter and a sort.**
- **The checkpoint and countdown sounds from the game's own time trials**, off by default.
- **Busy races stay on the server's fast path from start to finish.** Three separate payloads that
  grew for as long as a race ran are gone, and a crossing is confirmed to one racer rather than
  broadcast to all of them.
- **Six seconds off startup:** the bundled races are parsed once a boot instead of three times.

---

## Races

### Keeping a race's times

Saving an edited race always threw its recorded times away, on both boards, and the only say you
had in it was not saving. The reasoning still stands — gates and layout can change under a saved
race — but it isn't always true, and renaming a race or nudging one prop cost it every lap anyone
had ever set on it.

The confirmation now asks as two answers rather than one: where there is actually something to
lose it offers **"Save, keep times"** beside **"Save, clear times"**, with Cancel where it always
was. Both go ahead with the save, so neither belongs behind Cancel; the clearing one is the red one,
and is what every save did before. It also says what the choice turns on — keeping them only means
anything if the course itself hasn't moved. A race with no times to lose asks nothing new.

### The checkpoint and countdown sounds

Off by default, under **Settings › Races**. On, the countdown ticks — one sound per light of a
lights start, or per number of a plain one — the green light gets the game's own "go", and each
checkpoint you cross yourself gives the ping the game's own time trials use. A passive run's
checkpoints sound the same way; it has no countdown of its own to sound, since it starts by being
driven through.

The ping plays where your car went through the gate rather than where the server agrees it did a
round trip later, so it lands with the car. Your own crossings only: a field of thirty-two would
otherwise be a field of thirty-two pings.

### The race browser

The race editor's list of races was one flat list in whatever order the server held them — fine for
the eight races a fresh map has, no use at all by the fortieth. It now has the same toolbar the
race picker in the main window already has, deliberately, since the two lists of races a player
meets shouldn't behave differently:

- a **search box** matching a name or whoever made it,
- a **filter** for your own races, grid or passive, loopable, the ones that also run from freeroam,
  the ones with a pit lane, with props, or with times already set on them,
- a **sort** by name, newest or oldest.

Searching finds nothing where there is nothing, rather than looking like the races went missing.

### Race fixes

- **A gate you drove through could go uncounted, costing you the whole lap, with nothing in any log
  to explain it.** From a live report of a 25-lap race: *"a gate would not register every 2 laps,
  and the gate that failed would move back one gate each time so it would slowly move around the
  lap"*. That player finished 7 laps down.

  On a normal race the game watches one gate at a time, and it used to take which one purely from
  the server's echo of your last crossing. Detecting a crossing needs the previous frame's distance
  to the gate's plane, so a gate that only becomes the watched one *after* you are past it can never
  be detected on that lap — nothing is sent, the server never hears of it, and nothing is logged
  anywhere, because as far as the mod is concerned the crossing never happened. The server then
  refuses every later gate until you come back round to the one that went missing, which costs a
  full lap and doesn't move the lap counter. From the car it looks like one gate not working, and
  because the next loss lands elsewhere it looks like the broken gate is walking backwards around
  the track.

  In that player's own log the echo normally came back in **115 ms**, and under half a second 98 %
  of the time — but in 3 reports out of 445 it took 5 to 13 seconds, and in every one of those where
  the car was still moving, the next gate was lost. The game already knows which gate it reported,
  so it no longer waits to be told: it moves to the next gate the moment it sends one, and the
  server's reply still has the final word. Transit time can now be as bad as it likes without
  costing anyone a lap. The server's refusal of an out-of-order gate was itself completely silent,
  and is now logged with who, which gate, which was expected and when.

- **A checkpoint crossed before the green light counted for nothing, and cost the jumper the rest
  of the lap.** A lights start hands your car back as the first light comes on, which is what makes
  jumping the start possible at all — but checkpoint detection only began when the race formally
  started, so a jumper's first checkpoint was never reported and every crossing after it was refused
  until they came back round to it. The checkpoints are armed from the first light now. A crossing
  before the green is credited at zero on the clock, so nobody buys time by going early, and that
  first lap is left out of best lap and best sectors the way a lap the pit lane touched already is.
  A crossing reported before the green is also proof of a jump start in its own right now, so the
  penalty no longer rests on the jumper's own game remembering to report it.

- **A crossing the server refuses is said out loud.** Every refusal used to return in silence, so
  "refused", "still on its way" and "lost" were the same thing on the wire, and the game's only
  recourse was to hold the gate it had guessed for a full ten seconds. Told outright it realigns in
  one round trip — 115 ms, measured. The silent refusal on a **branching** race is written to the
  server log too.

- **Required pit stops are a phase's own rule.** The number of stops was the event's, so an event in
  phases asked for the same stops in practice and qualifying as in the race. Each phase has always
  been able to set its own, so the event stops asking for any of its own: a phase left on "as the
  event" requires none, and the start menu's Required stops only appears for a race run without
  phases. The penalty per missing stop stays the event's.

- **Your own pit box's outline is out of the way by the time you reach it.** The upright outline is
  what picks your box out of the row as you come down the lane, but it was still standing there as
  you nosed in, straight across the view out of the car. It now stands at full height from about
  14 m out, shrinks into the ground as you come up to it, and is gone from about 5 m in — roughly
  where your nose reaches the box — leaving the striped floor in your own colour to show you where
  to stop. The other boxes in the row and the race editor's are unchanged.

---

## Hunter and Infected

**A map can hold several hunter and several infected arenas, as it already could derbies.** Both
modes were one arena per map, with no name and nothing to choose between: a map had the hunt its
admin had built, and building a second one meant overwriting the first.

- Each arena carries its own name and its own saved defaults, and the editor has the same arena bar
  the derby editor has — a picker, **+** for a new one, and a delete with a confirm.
- Starting a hunt or a round asks which arena when the map has more than one, and that arena's
  defaults fill in the start form. A map with a single arena looks and behaves exactly as it did.
- The open-lobbies list says which arena each lobby is on, and a lobby whose arena has since been
  disabled or deleted is no longer offered.
- A running game is unaffected: it has always worked from its own snapshot of the arena it started
  on, and several hunts can still run on one map at once.

Deliberately not copied from derby: a hunter or infected arena gets no world marker and no Big Map
pin. A derby arena is a place you can drive to; a hunt covers a whole map, so there is no one spot
to pin it to.

See **What happens to your data** above for the file migration, which is automatic.

---

## Vehicles and presets

- **Vehicle presets built before a game update work again.** Reported directly: pools made on
  BeamNG 0.39 "aren't compatible anymore". A preset refused the very car it had just handed out. The
  game is what changes the car — while loading a configuration it replaces any part that no longer
  fits its slot, drops a slot that no longer exists, and fills a new slot with its default — and
  0.40 did all three to the racing seats alone, besides narrowing the marker-light slots.

  A preset entry is now compared against **what this game builds from it**, resolved through the
  game's own loader. That holds for the next game update too, with no list of renamed parts to keep.
  Mods are covered the same way: a mod you don't have resolves to the same stand-in on your game as
  in the comparison, so your car still counts. A preset captured on the current game still matches
  outright at exactly the cost it did before. A race's own required vehicle, the derby, hunter and
  infected pools and Infected's forced vehicle all went through the same gate, so all of them are
  fixed.

- **Shared builds can be brought up to date.** The fix above copes with a build that spawns as
  something slightly different from what it stored, but the build itself still describes the car it
  used to be. A build in a vehicle preset has two new buttons beside "Retake photo": **Spawn**,
  which puts you in that build, and **Update**, which replaces the build's parts, tuning, paint and
  photo with the car you're in, keeping its name, its id and its place in every preset that uses it.
  Update asks first, since it changes what every player's game spawns for that build. It goes
  through the same checks a new build does, so a car using parts from a mod this server doesn't send
  is still refused.

- **A vehicle the mod hands you no longer counts against your vehicle cap twice over.** Reported
  from an Infected round drawing random vehicles from a preset: one player got their car while the
  player who had started the round was left in free cam with no car at all, every time. Every
  handout the mod does deletes the car you have and spawns its replacement in the same instant, and
  the cap was read from the server's copy of your vehicles, which only catches up a round trip
  later — so the car that had just been deleted was still counted, and anyone already at their cap
  had the replacement refused outright. It hit by group rather than by role, which is why one
  player in a round could be fine while another wasn't. Two misleading toasts went with it: a
  refused handout in Hunter and Infected said your side's vehicles "aren't installed on your game",
  which is what sent the one report of this the wrong way round. Each now says the car couldn't be
  spawned.

- **Your own trailer could stay see-through and unable to collide for the rest of the session, the
  moment you hitched it up.** A car is ghosted for a few seconds after it spawns or resets, and a
  vehicle with something on the hitch skips the "is anything close?" check entirely, because a
  trailer overlaps whatever it is towing or towed by. That exemption asked the game for the trailers
  attached to this vehicle, and the game's walk only descends through the *active* half of a
  hitch — so it found the trailer from the truck and nothing whatsoever from the trailer. The truck
  was exempt; the thing it was towing never was, and with the truck right in front of it the clear
  could never succeed. It now reads the game's own coupled-vehicle adjacency, written from both ends
  of a hitch. A second fault in the same place, where a forced clear was replaced by an unforced one
  on the next tick and the car went back to waiting for good, is fixed with it.

---

## Freeroam, staff tools and the car you're in

- **Staff can ghost a player's car.** A **Ghost** button in the player list, in the same row as
  freeze, engine, launch, explode and remove — and at the top of the menu a right-click on the car
  itself opens, above Spectate, which is the quicker way to reach the car you are already looking
  at. No collisions, see-through for everyone, until it's turned off again. For a car wedged where
  it is ruining someone else's run, or a player who needs to be got out of the way without their car
  being taken off them.

  A ghost belongs to the game that owns the car, which is why nobody could ghost anyone else before
  now, so the server records it and the owner's game applies it under a reason of its own. It
  therefore adds to whatever else is already ghosting that car — a countdown, a pit lane, a safe
  zone — instead of fighting it, turning it off never un-ghosts a racer who should stay ghosted, and
  it survives a reset, a respawn and a rejoin.

- **"Always take the driver's seat" is now a setting under Settings › Vehicle, off by default.**
  BeamNG 0.40 lets a player sit in any seat, and walking up to a particular door seats them at
  *that* door deliberately; BeamJoy used to override that every slow update, in your own car,
  whether or not you meant it. It is now something you opt into, saved on this PC, and it has never
  applied to a seat you take in someone else's car.

  The forcing itself was also simply broken, and is fixed for anyone who turns it on — reported from
  a test session as "right hand drive cars spawn occupant + driver camera in back left seat". It
  moved the player with a call that refuses every seat *switch* while the player may not leave their
  seat, which is the case for the whole duration of every game mode here, so in a race the
  correction could never happen at all; and it then recorded success whether or not the seat had
  moved, so one failed attempt made the wrong seat permanent. Both are fixed, and the driver's seat
  is now read straight from the car's own data, which is what makes a right-hand-drive car's "FR"
  its driver's.

  With the setting off, a passenger claim in your own car is still awkward inside a game mode: a
  passenger presence takes the driving action maps away, and seat switching is refused for as long
  as walking away is blocked — which every mode does for its whole duration. That is a trap of
  BeamJoy's own making and wants fixing on its own terms; this toggle is the stopgap until then.

- **A car stuck on everyone else's screen can now actually be deleted.** Follow-up to a report of a
  duplicate vehicle that left "a grey sphere as if it were still there on the server" and that staff
  options could not delete. The sphere is BeamMP's own marker for a vehicle it still knows about
  whose local copy is gone — the game saying, correctly, "still on the server, not here". Two things
  stopped staff removing it: the server only *asked the owner's client* to delete the car, and that
  client can only make a deletion stick while it still has the object, so a car no client could see
  was unremovable by design; and on the client the player list's vehicle actions indexed this game's
  local copy without checking it existed, so delete threw in exactly the one case the action exists
  for. The server now calls BeamMP's own removal, which propagates to everyone with no client's
  cooperation, and drops its own record rather than waiting for a notification that may never come.

- **Removing another player's car from the vehicle selector asks the server instead of deleting it
  here.** Reported as a car that isn't on one client's screen but is on everyone else's. BeamMP only
  tells the server about a vehicle its client destroys when that vehicle is the player's own, so
  removing someone else's car locally took it off that one screen and nowhere else — it went on
  living on the server, in its owner's game and on every other client. The selector's remove now
  sends the same request the player list's Delete action does, and like that action it is offered to
  staff only.

- **Teleporting to a player lands beside them, not on top of whatever is above them.** The teleport
  left `cling` on, which re-snaps the car to whatever a ray from 10 m up hits first: a player under
  a bridge, in a tunnel, under an awning or in a multi-storey put the arriving car on the roof of
  it, which from the button looks like the teleport did nothing. The destination is another car's
  position, so the ground under it is already right.

- **A crew leader who dropped out and rejoined came back as an ordinary member of their own crew.**
  While a leader is offline the crew is handed to an online member so it isn't left without one, and
  that hand-over was permanent. A crew now remembers whose it is — whoever made it, or the last
  member a leader deliberately promoted — and hands it back within a second of them rejoining, while
  a stand-in only holds it for as long as they are away. Leaving or being kicked is still final.

- **The delivery HUD's Unstuck and Abandon buttons are reachable without the Focus control**, behind
  an always-visible **Actions** button like the race HUD's, with the Focus control's own binding
  shown beside it. They appeared only once Focus was pressed, so a player who never bound it had no
  way to reach either of them during a job.

---

## Windows and controls

- **The config window's background can be made solid, or taken away entirely.** A number in its
  title bar beside minimise and close; each click takes it up 20 %, from the 60 % a window starts at
  to fully solid, then to nothing at all and round again. Remembered per window, per player, the
  same way each window already remembers where you put it and how big you made it.

- **A binding for the editors' move / turn handles.** **T** by default — the game leaves plain T
  free — beside the Shift+J focus one, and rebindable in the game's own controls menu like any other.
  It switches the handles on whatever is selected between moving it and turning it, in every editor
  at once: races, props, pit boxes, hunter, infected, derby, safe zones and the freeroam editors.
  It does nothing while nothing is selected, rather than quietly changing a tool you can't see.
  Scale stays on its button, since only the safe-zone editor has one.

---

## Performance

Three payloads in a race grew for as long as the race ran. Races were the only mode where that was
true — Hunter, Derby and Infected track only counters, and Deliveries and Bus build their lists
fresh per push.

- **Race updates stopped being sent the instant they were ready, partway through every busy race.**
  The server has a fast path for small messages — under 4000 bytes with nothing queued ahead, it
  goes straight out — and everything else joins a pacing queue that drains on a 100 ms timer. Every
  racer's per-lap sector splits for every lap so far were going out in full on every gate crossing,
  about 40 % of each racer's row, which pushes a six-car update past the 4000-byte line at around
  **lap 5** of a 25-lap race; two cars don't cross it until lap 34, which is why small sessions
  never showed this. A crossing's update now carries only the lap it just closed and the game adds
  it to the splits it has, while every full update still carries the complete set. A six-car,
  25-lap race now stays on the fast path from start to finish, and a four-car one until lap 81.

- **A gate crossing gets an answer of its own, instead of the whole field's standings.** One message
  was doing two unrelated jobs: confirming *your* crossing to you, and telling everyone where
  everyone is. So the small urgent one went out at the large one's size, the large one at the small
  one's frequency, and because both grow with the number of cars the cost of the pair rose as the
  product of the two — thirty-two cars crossing twenty-five gates a lap is about fourteen crossings
  a second, each one a full standings table sent to all thirty-two of them. They are two messages
  now: a crossing is confirmed to the one racer who made it, small and a fixed size, and where the
  field stands goes to everybody on its own timer, a little over three times a second. Anything
  bigger than progress — a finish, a retirement, a pit pass ending, the session finishing — still
  sends the whole session the instant it happens, so the finishing order is never late and a photo
  finish is called at once. Positions on the HUD can be up to a third of a second behind in the last
  corner of a very close finish; the result itself cannot change, because it is worked out from the
  lap times the server recorded, not from the standings anyone was shown.

- **Lap times and sector bests are no longer resent to every other player on every crossing.**
  Nothing drawn live ever read them: the standings wanted three numbers out of them and the
  fastest-sector "purple" wanted one table for the whole race, and all four are worked out on the
  server now and sent as plain numbers. The history itself is what the results panel reads, and that
  is a thing you open, so it is carried by full updates — with a crossing's update promoted to a
  full one whenever the history has gone five seconds unsent. Another racer's lap breakdown is never
  more than five seconds old, your own stays live because your own crossing confirmation carries it,
  and the panel keeps the complete table it has always had.

- **Startup: the bundled races are parsed once a boot instead of three times over.** The console
  logged `'onInit' in 'BeamJoyServer' failed to execute in time and was not waited for`, with
  BeamJoy's own "Loading" and "loaded" lines about six seconds apart — BeamMP waits five seconds for
  a plugin's `onInit`, then carries on without waiting, so the server was reported up while BeamJoy
  was still starting. Three passes run over every map on every boot, and each one re-read and
  re-parsed the file, so the same ~14 MB of bundled race JSON was parsed three times. Measured
  over the 14 maps shipped here, that was **4.4 s of the 6 s**. Each map's file is now parsed at
  most once per boot, held only while those passes run and dropped straight after. A bundled course
  update no longer re-parses its map's file either: up to 12 more parses on the first boot after an
  update. Nothing about what gets seeded, renamed, de-duplicated or merged changes.

  Not a regression from 2.1.x — the bundled races have been this size since 2.0.0. A second stage is
  still open: a file a boot found nothing to do for doesn't have to be parsed at all, which would
  take a steady-state boot to near zero.

---

## Server and admin

- **A group can be set on a player who isn't connected.** `bj whitelist add` already took the name
  of someone who had never been on the server, but `bj group` and `/setgroup` answered "player not
  found" for anyone not connected right then — so promoting someone who had just logged off meant
  waiting for them to come back. Both now look the connected players up first, exactly as before,
  and then the player database, read the same way: the name exactly, else the one name that is it
  in another case, else every name holding it, with the same ambiguity list when more than one
  could be meant.

  **They must have joined this server at least once.** That is the whole condition, and it's what
  the lookup is built on: it reads the saved players' file names, so a name no account was ever
  created for simply isn't found. A group is stored on the account, so a name nobody has ever
  played under would be a group given to nobody — which is also why a whitelist, being a list of
  names and nothing else, can take one and this can't. The console's not-found line says so now
  rather than only listing the connected players.

  The group hierarchy and the `SetGroup` permission are checked exactly as before, and every other
  chat command stays connected-only: kick, freeze and teleport have nothing to do to a player who
  isn't there. If you'd rather click than type, none of this was ever needed in the Config window's
  Database tab — its group dropdown has always worked on anyone in the database, online or not.

- **A crash while handling a message from a player is no longer swallowed in silence.** Every
  message a game sends — a gate crossing, a pit action, a chat command, a settings change — is
  dispatched inside a protected call, and the error that call caught was assigned to a local
  variable and then dropped, with nothing logged anywhere. A crash in any handler was therefore
  indistinguishable from the message never arriving: the action simply did not happen, and the
  console said nothing at all. Found while chasing the gate report above, which is exactly what this
  blind spot looks like from the outside. The event, the player who sent it and the stack it was
  thrown from are now logged as an error, with the stack captured while the failing call is still
  live. Passing the error on to that player as a toast is still to do.

---

## Plugin API

- **`showIf`: one of a plugin's options can hide another.** On a race option, a config tab option or
  a whole section of them: the id of another option of the plugin's own and what that one has to be
  — `{option = "gate", isNot = 0}`, or `is` with a value or a list of them. The start menu can go by
  an option only the race editor draws, which is the point of it: a rule belonging to something
  built into a track then shows up only on the races that have it. Only the drawing changes — a
  hidden option keeps its value, the plugin is still given it, and it comes back exactly as it was
  the moment the condition holds again. A section whose every option is hidden isn't drawn at all. A
  condition naming an option that doesn't exist, or naming itself, is refused when the plugin
  registers rather than quietly never showing.

  **The bundled `BJRallycross` example uses it** (reported: it asked about joker laps on races that
  haven't got one). A race whose "Joker gate" is 0 has no joker lane, and its four joker rules are
  no longer put in front of anyone for it; in the start menu the whole "Joker lap" section goes with
  them.

- **`players.ghost`**: the same ghosting staff got, for a plugin.

- **`players.distance`**: how far apart two players are, or a list of them in one call, answering
  every pair. In metres, from the server's own copy of where every car is rather than from anything
  a game claimed — the same measurement every proximity check in BeamJoy already makes. An answer is
  left out rather than guessed when the server genuinely doesn't know yet, so a plugin can tell
  "don't know" from "right on top of each other".

- Whether an update is a crossing's or the whole session's is a field the server sets now, rather
  than something the game worked out from `settings` happening to be absent.

The reference is [`BeamJoyServer/api/README.md`](BeamJoyServer/api/README.md), and every `BJ.*` call
carries the same detail as a comment above it for your editor to show.

---

## Notes

- **Server-side, needing the server deployed and restarted rather than just the client:** startup,
  the swallowed-crash log, the offline group change, the server half of the stuck-vehicle fix, the
  crew-leader fix, `players.distance`, the Update half of the vehicle preset entry, the
  plugin-options entry, and
  both halves of the four race entries, the jumped-start entry, the recorded-times entry, the
  staff-ghost entry and the arenas entry. Everything else is client-side, so `BJ.zip` goes out with
  it.
- **Translations:** this release's new strings are English only — 51 client keys and 2 server keys
  that the other thirteen languages don't have yet, plus one console message reworded in English
  alone (the group command's "player not found"). A missing key falls back to English rather than
  showing blank, and the reworded one keeps its old wording in the other languages until they
  catch up.
- **The experimental tyre changes in the pits** are unchanged from 2.1.1: still behind the switch in
  Config › General › Pits, still off unless a server turns it on, and the known beam-miscount in one
  test run of three is still open.
