# BeamJoy Sandbox, release notes

- **Version:** 2.3.0
- **Builds:** server **2513**, client **2801**
- **Previous public release:** 2.2.0

2.3.0 adds a way to install server plugins from the console, the North Cascades map from BeamNG
0.41, and a switch for guest nicknames. It has been checked against BeamNG 0.41 and BeamMP 4.23.2.

---

## Updating

This release changes **both the server and the client**.

### Automatic, from in game

BeamJoy checks this project's GitHub for a new version by itself, every 6 hours, and tells the
server's owners in game when it finds one.

1. An owner types **`/bjupdate`** in chat, or **`bj update`** in the server console.
2. **Restart the BeamMP server** once it reports the install finished.

It replaces `Resources/Server/BeamJoyServer`, `Resources/Server/BeamJoyServerHooks` and
`Resources/Client/BJ.zip`, moving the previous ones to `BeamJoyData/update/backup-...`; if any of
them can't be moved, everything goes back as it was. **`BeamJoyData` (races, players, settings and
leaderboards) is never touched.**

- **Players should clear their cache before rejoining.**
- Updates come from GitHub releases directly by default. `bj update channel development` follows the
  development branch instead, and `bj update channel` says which is in use.
- Auto-install needs `curl`, built into Windows 10 1803 and later, and on Linux `unzip` and `zip`. A missing
  tool is reported to whoever asked for the update, with how to install it.

### Manual

1. **Server:** replace `Resources/Server/BeamJoyServer` and `Resources/Server/BeamJoyServerHooks`,
   and put the new `BJ.zip` in `Resources/Client`. That is the copy players download in multiplayer,
   so a stale one there leaves the whole server on the old client.
2. **Restart the BeamMP server.**
3. **Singleplayer, or testing a client build:** `BJ.zip` into your own BeamNG mods folder.
4. **Restart BeamNG once.** Translations are read at load, and this release changes the file they
   live in.

### What happens to your data

- Nothing to migrate. `config.json` gains one setting, `GuestNicknames`, which starts on, so guests
  keep their nicknames as before.
- Recorded times, races and arenas are unchanged.

---

## Highlights

- **Install server plugins from the console** with `bj plugin list` and `bj plugin install <id>`.
- **North Cascades** can be picked from the map list.
- **Guest nicknames can be turned off** in Configuration > General.
- **BeamNG 0.41 needs nothing from BeamJoy.** Every game file BeamJoy relies on is unchanged from
  0.40.6, and every BeamMP function it calls is still in BeamMP 4.23.2.

---

## Installing plugins

Two new server console commands:

```
bj plugin list              what can be installed, and what is installed already
bj plugin install <id>      installs it, then the server needs a restart
```

- **The list comes from [beamjoy.net/plugins](https://beamjoy.net/plugins/).** It has nine plugins
  today, the seven examples that ship inside BeamJoy among them.
- **The seven examples install with no download at all.** They're copied out of BeamJoy's own
  `api/example/` folder.
- **Anything else comes from its repository's latest GitHub release**, from the first `.zip` on
  it, and only from the repository the list names, over `https://`.
- **A reinstall keeps the old copy** in `BeamJoyData/plugins/backup-<id>-<time>`. If any part of
  the swap fails, nothing changes, and if putting things back fails too, BeamJoy says so and where
  the backup is rather than claiming nothing changed.
- **Refused rather than guessed at:** a zip that isn't one of the shapes below, a folder that would
  land on `BeamJoyServer`, `BeamJoyServerHooks` or `BeamJoyData`, a client zip named `BJ.zip`, and
  any path pointing outside the zip. The reason is printed with what was found instead.
- **Console only.** A server plugin runs with the server's full rights, so installing one isn't
  something a permission can hand out. BeamJoy doesn't review what a plugin does, and being on the
  list is not a recommendation.
- **One background job at a time.** An update says it's busy while a plugin installs, and the
  reverse.

### For plugin authors

To get a plugin on the list, open a pull request against the site with its name, author,
description, category and repository. The release zip can be any of three shapes:

```
Resources/Server/MyPlugin/       a whole server distribution. Everything beside Resources/ is
Resources/Client/myplugin.zip    left alone : docs, tools, a licence, a launcher

Server/MyPlugin/                 BeamJoy's own release layout. Client/<mod>.zip is optional :
Client/myplugin.zip              it goes to Resources/Client, so every player downloads it

MyPlugin/                        or just the plugin's folder, on its own
```

The folder needs at least one `.lua` file directly in it, under any name. It no longer has to be
`main.lua`. The full rules are in
[`BeamJoyServer/api/README.md`](BeamJoyServer/api/README.md#getting-your-plugin-installed).

---

## Maps

- **North Cascades**, the map BeamNG 0.41 added, is in the map list and in map votes. The game
  keeps it in a folder called `snowy_mountain`, so anything that names maps by id (bundled races,
  plugins, `config.json`) has to use that name. It has no races, spots or delivery points yet.

---

## Guest nicknames

- **A Guest nicknames switch** in Configuration > General, on by default.
- **When off:** guests aren't asked for a nickname when they join, `/nickname` and `/nick` reply
  that nicknames are turned off, and the Change nickname button is hidden. Guests play under their
  BeamMP guest name.
- **A nickname already set stays** until that guest leaves, so nobody's name and leaderboard entry
  change part way through a race.

---

## Notes

- **Translations:** this release's new strings are English only, 26 server keys (the plugin
  commands and the nickname message) and 3 client keys (the nickname switch and its login message).
  A missing key falls back to English rather than showing blank.
- **The experimental tyre changes in the pits** are unchanged from 2.2.0: still behind the switch in
  Config > General > Pits, still off unless a server turns it on, and the known beam miscount is
  still open.
