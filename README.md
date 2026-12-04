# RACING CHALLENGE - Step 1 (Godot 4.3)

One playable level: loops, jumps, ramps, obstacles, 3 opponents, nitro, brake,
loading screen, menu, pause, results, graphics settings, sound and auto-save.
Not yet included: levels 2-20, Quick Race, Garage, car unlocking, paint colours.

## Build the APK online (free, no Godot install)
1. Create a free account at github.com.
2. Create a new PUBLIC repository named racing-challenge (tick "Add a README").
3. Add file > Upload files: upload every file from this folder (not the .github folder). Commit.
4. Add file > Create new file. Name it exactly  .github/workflows/build.yml
   Paste the whole content of build-workflow.txt. Commit.
5. Open the Actions tab and wait for "Build APK" to show a green tick.
6. Open Releases. The APK link there is your download link.

If the build shows a red cross, open it, copy the error lines and send them to Claude.

## Install on your phone
Open the release page in Chrome, tap RacingChallenge.apk, then open it.
Allow "Install unknown apps" for Chrome when asked.

## Build on a computer instead
Install Godot 4.3 (standard), open project.godot, press F5 to play
(arrow keys, Down = brake, Space = nitro). For APK export, follow Godot's
"Exporting for Android" documentation.

## Signing key
test.keystore (password: android) is public if your repository is public.
It is for testing only. Make a private key before a wider public release.
