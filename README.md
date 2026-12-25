# Dawnsong

A bird logic puzzle for iPhone and iPad. Place one bird in each row, column and colored tree, with no two touching. Solve the board and the flock sings it back.

- Native SwiftUI, iOS 17 and later. No third-party code, no ads, no tracking.
- 360 campaign boards in eight habitats, about three years of daily puzzles, and endless mode.
- Every board has exactly one answer that logic alone can reach. CI checks all of them.

**To put it on the App Store, follow [LAUNCH.md](LAUNCH.md).**

## Where things are

| Path | What it holds |
| --- | --- |
| `Dawnsong/Core` | Puzzle solver, generator and game rules. Plain Swift, also runs on Linux |
| `Dawnsong/App` | App state, purchases, sound, reminders, demo scenes for screenshots |
| `Dawnsong/UI` | Screens |
| `Dawnsong/Resources` | Boards and audio |
| `Tools/levelgen` | Makes and verifies boards |
| `Tools/art`, `Tools/audio` | Scripts that draw the birds and icon and synthesize the sounds |
| `Tools/ci`, `Tools/store` | Takes simulator screenshots and frames them for the App Store |
| `fastlane/metadata`, `fastlane/screenshots` | Store listing |
| `docs` | Website with the support page and privacy policy |

## Commands

```sh
swift test                                                        # engine and game rules
swift run -c release levelgen verify Dawnsong/Resources/Levels/*.txt
open Dawnsong.xcodeproj                                           # needs Xcode 26
node Tools/store/frame.js <raw screenshots> fastlane/screenshots/en-US
```

Each push to `main` runs the tests on Linux, then builds and tests the app on a Mac. Logs and screenshots land on the `ci-results` branch.

The App Store build is made by the **Release** workflow, which only runs when started by hand and never submits the app for review.
