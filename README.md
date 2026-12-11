# virtuoso
Virtuoso App

## Load a LittleA scene

The iOS app starts with the bundled `App/Game/game.lab`. Tap **Open .lab**
to choose another `.lab` bundle from Files or iCloud Drive without rebuilding
the app. Imported scenes use their own authored frame rate and do not need a
companion `game.json`. Bundles must be valid LittleA bundles up to 64 MiB.

Opening the picker pauses playback; cancelling resumes a scene that was
playing. Loading errors appear in the app, and **Open .lab** stays available
so you can choose another file. Imported scenes are used for the current
session only; relaunching the app loads the bundled game again.
