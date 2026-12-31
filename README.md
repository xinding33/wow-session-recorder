<img src="assets/icon.png" width="96" height="96" alt="">

# WoW Session Recorder

A lightweight macOS menu bar app that records retail World of Warcraft and turns your
combat log into a reviewable library: every boss pull, Mythic+ key, arena match and death,
each one click away.

Created in [T3 Code](https://t3.codes).

## How it works

- **Capture.** While WoW is running, [ScreenCaptureKit](https://developer.apple.com/documentation/screencapturekit)
  records only the WoW window (no notifications or other apps) plus game audio. Video is
  encoded as HEVC on Apple Silicon's media engine into one-minute segment files.
- **Labelling.** The app follows `_retail_/Logs/WoWCombatLog-*.txt` and turns events into
  activities:
  - `CHALLENGE_MODE_START/END` → a Mythic+ run, with boss pulls, kills and wipes as markers
  - Entering a delve → one delve run until you leave, with the boss as a marker
  - `ENCOUNTER_START/END` → a raid or dungeon boss pull (kill or wipe)
  - `ARENA_MATCH_START/END` → an arena match (win or loss)
  - `UNIT_DIED` → death markers for you and your group (Feign Death is ignored)
  - your interrupts and dispels, your major cooldowns, Bloodlust and battle resses → markers
- **Details.** Each activity also records your character and spec, the group's specs, pull
  numbers per boss per night, the boss's lowest health on wipes, and for keys the level,
  affixes and whether it was timed (+1/+2/+3) or depleted. It also remembers where in the
  combat log the activity lives, for features that re-read it later.
- **Trimming.** Footage is recorded continuously and matched to events by timestamp, so the
  combat log's write delay never costs you the start of a pull. Footage outside any activity
  is deleted after 24 hours (configurable); activities are kept for 30 days, favorites forever.
- **Playback.** Segments are stitched into a single seamless timeline on the fly, with
  markers on the scrub bar, a marker list, 0.25×–2× speed, frame stepping and passthrough
  MP4 export.
- **Review.** Click a death to see a death recap: every hit and heal in the 10 seconds before
  it, with a health graph, read back from the combat log (so it needs that log file to still
  be in `_retail_/Logs`). It follows the video, highlighting the hit on screen; click a line
  or the graph to see that moment. The Deaths tab lists every death in a run with its killing
  blow, for comparing them side by side. Set start and end points to
  export part of a recording or keep it as a clip, show or hide marker types, and write notes
  on any activity.
- **Library.** Search titles, places and notes, and filter by boss or dungeon, result
  (kill, wipe, timed, depleted, completed, abandoned), key level, date and character. Each
  row has a thumbnail from its footage. Select several activities (⌘- or ⇧-click, ⌘A) to
  favorite or delete them together.
- **Warcraft Logs.** Right-click activities and choose **Upload to Warcraft Logs…** to copy
  just their part of the combat log into `_retail_/Logs/Split-<title>-<time>.txt`, so one key
  or pull can be uploaded without the rest of the night. The app then opens the
  [Archon app](https://github.com/RPGLogs/Uploaders-archon-lite/releases/latest) (Warcraft
  Logs' uploader; the full app or Archon App Lite) to upload that file, with the guild, region
  and visibility last chosen in Archon. Archon only takes a file when it opens, so if it's
  already running the app offers to restart it, or to show the file in Finder for choosing in
  Archon instead. Archon waits to start the upload until you're signed in to it and its Logs
  folder is set (Logging → Live Log, your `_retail_/Logs` folder); the first upload says so. Archon also archives combat logs a few days
  old into `Logs/warcraftlogsarchive` unless that's turned off in it; uploads and death recaps
  still find them there. Split files aren't deleted automatically.

## Install

Requires macOS 15 or later on Apple silicon. Releases are signed with a Developer ID and
notarized by Apple.

```sh
brew install --cask xinding33/tap/wow-session-recorder
```

Or download `WoW-Session-Recorder-x.y.z.dmg` from the
[latest release](https://github.com/xinding33/wow-session-recorder/releases/latest), open it
and drag the app to Applications. Then see [first launch](#build-and-run) below.

### Updating

WoW Session Recorder updates itself: once a day it checks for a new
[release](https://github.com/xinding33/wow-session-recorder/releases), checks that it's signed
by the same developer, replaces itself and restarts. It only does this while WoW isn't running
and the library is closed, so an update never costs you footage; if it opens with WoW, it
updates as it quits. To turn that off, switch off **Install updates automatically** in
Settings → Updates, and use **Check for Updates…** there instead.
`brew upgrade` also works: it quits the app, so open it again afterwards.

Version 0.1.0 can't update itself, so move on from it with `brew upgrade` or a fresh download.

Updating from a build made before 0.1.0 (which used the bundle ID
`io.github.wowsessionrecorder.SessionRecorder`) keeps your settings, footage and library, but
macOS asks for Screen Recording permission once more. If you had chosen **At login**, remove
the old entry from System Settings → General → Login Items if it's listed twice.

## Build and run

Building needs Xcode 16 or later.

```sh
scripts/build.sh --install          # builds Release, copies to /Applications
open /Applications/WoW\ Session\ Recorder.app
```

Or open `SessionRecorder.xcodeproj` in Xcode and run the **SessionRecorder** scheme.

On first launch:

1. **Grant Screen Recording permission** when macOS asks (System Settings → Privacy &
   Security → Screen & System Audio Recording), then relaunch the app.
2. **Install the helper addon** from Settings → World of Warcraft (see below), or type
   `/combatlog` in game each session.

> macOS remembers permissions by the app's code signature. Run `scripts/make-signing-cert.sh`
> once to add a local signing certificate to your keychain; every build is then signed the same
> way and keeps its permissions. Without it, builds are signed ad hoc and macOS asks again
> after every rebuild. `SIGN_IDENTITY="Apple Development" scripts/build.sh` uses an Apple
> developer certificate instead.

Builds you make yourself can't install releases from the menu, since they aren't signed by the
same developer; pull and build again to update.

Builds are Apple silicon only and take their version from the latest `v*` tag.

### Releases

Pushing a `v*` tag (e.g. `git tag v0.2.0 && git push origin v0.2.0`) runs
`.github/workflows/release.yml`, which tests, builds, signs with the hardened runtime,
notarizes and staples `WoW-Session-Recorder-x.y.z.dmg`, publishes it to a GitHub Release
along with `WoW-Session-Recorder-x.y.z.zip` (the same app, which installed copies update
themselves from), and updates the cask in
[xinding33/homebrew-tap](https://github.com/xinding33/homebrew-tap). It
needs these secrets in a `release` environment restricted to `v*` tags: `DEVELOPER_ID_P12` and
`DEVELOPER_ID_P12_PASSWORD` (the base64-encoded Developer ID Application certificate and its
password), `NOTARY_KEY`, `NOTARY_KEY_ID` and `NOTARY_ISSUER_ID` (a base64-encoded App Store
Connect API key), and `TAP_DEPLOY_KEY` (a deploy key with write access to the tap).

To make the same disk image and zip locally, run `scripts/release.sh` (or
`RELEASE_VERSION=x.y.z scripts/release.sh`). It needs a "Developer ID Application" certificate
in your keychain and saved notarization credentials; the top of the script says how to set up
both.

## The helper addon

WoW turns combat logging off at every logout, and without the log there's nothing to label.
`addon/SessionRecorderHelper` is a tiny addon that:

- turns combat logging on when you enter a dungeon, raid, delve, arena or battleground, and
  back off when you leave (only if it turned it on itself)
- enables Advanced Combat Logging if it's off
- saves Mythic+ timers, affix names and spec names from the game (the combat log only has
  IDs), so keys show timed/depleted
- saves which of your class and spec spells have a cooldown of a minute or more, with their
  names and spellbook tab, so the app can mark when you use them. Settings → Cooldowns lists
  them by class and spec: those of 2 minutes or more show by default, and you can turn any
  spell on or off, including in earlier recordings

WoW writes this data on logout or `/reload`, so timed/depleted results and cooldown markers
appear after your first logout or `/reload` with the addon installed. Cooldowns are learned
per character, so log in on each character once.

The app can install it for you with one click. In game, `/srh` shows its status;
`/srh always` and `/srh off` change its mode.

## Only recording in instances

Settings → Recording → **Record: Only in instances** records only in dungeons, raids and
delves, including Mythic+. Recording starts when you zone in and keeps going for 2 minutes
after you leave; a key in progress keeps recording even if you step outside. WoW can hold
combat log lines back for a minute or more, so recording starts as soon as a new log file
appears (the helper addon starts one when you zone in) rather than waiting for its contents. This skips
town, queues and character select, roughly 6 GB per hour of footage that would otherwise
be deleted.

- It reads your location from the combat log, so it needs the helper addon (or
  `/combatlog`). If the addon is missing or turned off in WoW's addon list, it falls back
  to recording everything and says so.
- If the log goes quiet for 5 minutes, it assumes you've left the instance even if WoW never
  wrote the zone change.
- Battlegrounds and other PvP aren't detected.
- In the open world, ⌃⌥B starts a 1-minute recording from the moment you press it (there's
  no earlier footage to save), and ⌃⌥C records until you press it again.

## Opening with WoW

Settings → World of Warcraft → **Open WoW Session Recorder** has three choices:

- **When WoW launches.** Nothing runs while you're not playing. A launchd agent
  (`~/Library/LaunchAgents/io.github.xinding33.wow-session-recorder.open-with-wow.plist`) watches files
  WoW rewrites at startup in `_retail_/Logs` and opens the recorder. The recorder quits
  itself when WoW quits, unless the library window is open.
- **At login.** Stays in the menu bar.
- **Manually.**

**Also open with WoW** opens any other apps you play with in the
background when WoW starts. If you choose, it quits them 30 seconds after WoW quits,
giving them time to sync.

## Tailscale

Settings → World of Warcraft → **Turn Tailscale off while WoW is running** gives WoW a direct
route to its servers. It's off until you turn it on, and needs the standalone Tailscale app from
[tailscale.com](https://tailscale.com/download/mac), logged in.

- Tailscale goes off when WoW opens and back on 10 seconds after it quits, so a quick restart
  doesn't make it flap. The menu says what it's doing.
- It only undoes what it did. If Tailscale was already off, it stays off, and if you turn it back
  on mid-game, it's left alone until WoW quits.
- Turning it back on is a bare `tailscale up`, which keeps your exit node, routes and DNS
  settings. Quitting the recorder, or turning the setting off, turns Tailscale back on straight
  away.
- Before turning Tailscale off, the recorder notes that it did in
  `~/Library/Application Support/WoW Session Recorder/tailscale-session.json`. After a crash,
  logout or restart it turns Tailscale back on at launch if WoW isn't running.

If you also use [Detour](https://github.com/xinding33/detour), take World of Warcraft out of its
list so only one of them looks after Tailscale for WoW.

## Using it

| Action | How |
| --- | --- |
| Bookmark a moment | **⌃⌥B**. Adds a marker to the current activity, or saves a 40-second clip if nothing is in progress |
| Start or stop a manual clip | **⌃⌥C** |
| Pause recording | Menu bar → Pause Recording |
| Review | Menu bar → Open Library… |
| Upload to Warcraft Logs | Library → right-click activities → Upload to Warcraft Logs… |
| Update | Settings → Updates → Check for Updates… |

In the player, the keys follow YouTube's and work wherever focus is in the window, except
while typing. **?** or the keyboard button lists them:

| Key | Action |
| --- | --- |
| **Space** or **K** | Play or pause |
| **J** / **L** | Back or forward 10 seconds |
| **←** / **→** | Back or forward 5 seconds (**⇧** for 1 second) |
| **,** / **.** | Previous or next frame |
| **<** / **>** | Slower or faster |
| **0**–**9**, **Home** / **End** | Jump to 0%–90%, the start or the end |
| **F** / **M** | Full screen / mute |
| **[** / **]** | Previous or next marker |
| **{** / **}** | Previous or next death, with its recap |
| **I** / **O** | Start or end the selection here |
| **Esc** or **X** | Clear the selection |
| **⌘S** / **⌘E** | Save the selection as a clip / export |

With a selection, **Export → Export Selection…** saves just that part as an MP4 without
re-encoding, and the scissors button keeps it in the library under Clips, so its footage
outlives the rest. The filter button above the marker list shows or hides marker types
(interrupts, dispels, cooldowns and so on); the choice is remembered. Which cooldowns show is
picked per spell in Settings → Cooldowns. The **Notes** tab saves
as you type; a note icon marks activities with notes in the library.

Footage lives in `~/Movies/WoW Session Recorder` by default and can be moved in Settings.
Thumbnails are cached next to it in `Thumbnails/` (about 20 KB each). They're made the first
time a row is shown, and only while the recorder is the frontmost app, so nothing is decoded
while you play. Each one decodes a single keyframe (around 15 ms). A thumbnail is deleted
with its activity, and kept if the activity's footage is cleaned up first.
Expect roughly 6–9 GB per hour at 1440p60 before trimming.

## Project layout

```
Packages/RecorderCore/     Pure Swift logic, unit-tested with `swift test`
  CombatLogParser.swift      log line and timestamp parsing
  ActivityTracker.swift      events → activities state machine
  DeathRecap.swift           death recaps, read back from log files on demand
  CombatLogSplit.swift       copying activities out of the log for Warcraft Logs
  Segments.swift             segment naming, index, sessions
  PlaybackTimeline.swift     wall-clock ↔ playback time across segment gaps
  Retention.swift            what to delete and when
  ActivityFilter.swift       library search, filters and the choices they offer
  Thumbnails.swift           which frame a thumbnail shows, and its cache files
  Update.swift               finding, checking and installing a newer release
  TailscalePolicy.swift      when to turn Tailscale off and back on, and what to leave alone
  TailscaleCoordinator.swift saving that promise, retries and quitting around the policy
SessionRecorder/           The app
  Capture/                   ScreenCaptureKit stream and HEVC segment writer
  CombatLog/                 log file tailer
  System/                    WoW detection, global hotkeys, addon installer, Tailscale
  Views/                     menu bar, library, player, settings
addon/SessionRecorderHelper/ The WoW addon (bundled into the app at build time)
scripts/make-icon.swift      Draws the app icon; rerun after editing it
scripts/make-signing-cert.sh Creates the local signing certificate, once per Mac
scripts/release.sh           Builds a signed, notarized disk image for releases
scripts/update-cask.sh       Writes the Homebrew cask for a release
```

Run the core tests with:

```sh
cd Packages/RecorderCore && swift test
# Optionally smoke-test against a real log:
COMBAT_LOG_PATH=/path/to/WoWCombatLog-....txt swift test --filter parsesRealLog
```

## Troubleshooting

The app logs to the unified log. In zsh, `log` is a shell built-in, so use the full path:

```sh
/usr/bin/log stream --predicate 'subsystem == "SessionRecorder"' --level info
```

Each finished segment logs how many frames WoW delivered and how many the encoder dropped.
Drops should be 0. A low frame rate with no drops means WoW itself was rendering slowly
(e.g. its background frame cap while unfocused).

## Known limitations

- Footage from the last minute isn't playable until its segment finishes.
- If the app starts mid-key, that key isn't detected, because the log is read from the end
  on launch.
- Microphone and voice chat aren't recorded.
- Hotkeys are fixed.

## AI disclosure

WoW Session Recorder's implementation, tests, and documentation were developed with AI assistance.
