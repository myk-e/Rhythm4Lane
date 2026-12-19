# Rhythm4Lane — smartphone-friendly cloud build project

This project is intended for a Nintendo 3DS running custom firmware and Homebrew Launcher.

## Build from an Android phone (no Termux)

1. Sign in to GitHub in your phone browser or GitHub app.
2. Create a **new public or private repository** named `Rhythm4Lane` (do not add a README, license, or .gitignore; this ZIP already contains them).
3. Extract this ZIP on your phone using its file manager. If your phone cannot extract ZIPs, use the browser's download/open-with option or a trusted archive manager.
4. In the repository, use **Add file → Upload files** and upload the *contents* of the `3ds_rhythm_project` folder (including the hidden `.github` folder). GitHub's mobile web interface may hide dot-folders; if it does, create `.github/workflows/build.yml` using **Add file → Create new file** and paste the workflow contents from this project.
5. Commit the files to the `main` branch.
6. Open the repository's **Actions** tab, choose **Build Nintendo 3DS homebrew**, then **Run workflow** → **Run workflow**.
7. Open the completed run. Under **Artifacts**, download `Rhythm4Lane-3DSX` and extract the ZIP to get `Rhythm4Lane.3dsx`.
8. Copy `Rhythm4Lane.3dsx` to `SD:/3ds/Rhythm4Lane/` and launch it from Homebrew Launcher.

## Current prototype status / important caveats

- The GitHub Actions workflow is included, but this project has **not yet been successfully compiled**. The first cloud build may reveal source/API errors; if it fails, open the failed run's build log and share the first compiler error for correction.
- The included C program is an early gameplay prototype: four lanes, A/B/X/Y input, touch panels, score/combo, and PCM audio playback attempt.
- The supplied source video is portrait 1920x1080 VP9 in MKV. Its soundtrack has been extracted to `romfs/music.wav`; a representative still is `romfs/background.jpg`.
- Actual moving-video playback is **not implemented**. The still image is also not yet drawn by the current C program.
- The chart is placeholder timing, not synchronized to the song. Do not treat the score as a finished chart result.
- Audio playback and graphics need hardware testing and further fixes. This is a source prototype, not a verified playable release.
