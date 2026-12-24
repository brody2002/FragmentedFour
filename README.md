# Fragment 4

A word game for iPhone. Build words from 20 reusable tiles and find five hidden four-tile targets. The 25 original campaign boards are free. Fragment 4 Daily adds one shared puzzle each day.

<p>
  <img src="Docs/Home.png" width="23%" alt="Pip holding the original four blue letter tiles">
  <img src="Docs/Hint.png" width="23%" alt="Dark board showing a hint for CR followed by OSS">
  <img src="Docs/Pinned.png" width="23%" alt="SKATEBOARD pinned after a shuffle and SKATE scored with two of its tiles">
  <img src="Docs/Levels.png" width="23%" alt="Light level selector with five levels per pack">
</p>

## Play

Tap one to four tiles in order, then submit. Tap a selected tile to remove it. Each sequence scores once. One, two, three and four tiles earn 1, 2, 4 and 8 points respectively. Reach 15 to open the next board or stay and work toward 100. Completing the five targets awards an extra 40 points once.

Each fragment lands on a rising note. A final chime marks the completed word. **SK + ATE** gets two notes and a finish. **SK + ATE + BO + ARD** gets four and a finish. Tap the word count to review your finds and points.

**Pin solved words** is on by default. Four-tile targets line up at the bottom in the order you found them. Shuffle keeps those rows together and preserves your selection. You can still reuse every tile. Tap the pin to shuffle the whole board.

**Hint** shows the first two pieces of an unsolved target. One dot comes first and two dots come second. The options menu lets you restart the current puzzle without relocking later levels.

| Score | Rank |
| ---: | --- |
| 0 | Spark |
| 5 | Tempo |
| 15 | Flow |
| 30 | Blaze |
| 50 | Electric |
| 80 | Stellar |
| 100 | Supernova |

The raised blue tiles on Home come from the first Fragment 4 icon. The original blues (`#0099FF` and `#003CE2`) highlight playable actions and selections. Pip pairs navy and white with cobalt accents. The score colors progress from slate through blue to white in dark mode and deepen to navy in light mode. Launch, Home and the puzzle share one background that follows the device appearance, light gray in light mode and charcoal in dark mode. The app supports Dynamic Type and Reduce Motion. VoiceOver announces hints and results. Settings controls sound effects. There is no background music.

## Build and test

Version 2.0.0, build 200. Open `FragmentedFour.xcodeproj` in Xcode 27.2 or a compatible version and select the shared **FragmentedFour** scheme. Deployment starts at iOS 26. Swift Package Manager resolves Swinject 2.10.0. SwiftUI handles navigation.

```sh
Tools/check.sh
```

Use SwiftLint 0.63.0 or a compatible release. The check script runs strict linting and the test suites. Set `DESTINATION` to override the iPhone 17 simulator or `SWIFTLINT` to specify a lint executable. Simulator tests cover campaign data, a year of daily boards, scoring, membership, local StoreKit purchases, save merging, reinstall behavior with a simulated cloud store, and interactive play. Run StoreKit tests serially because they share a test storefront.

## Project layout

- **Domain** holds board generation primitives, scoring, rank thresholds and progress merge rules. It has no views or storage clients.
- **Features** uses observable view models for app state and individual rounds. Views receive dependencies through initializers.
- **Services** owns puzzle loading, Apple services, persistence and audio. The composition root retains a Swinject assembler and uses container scope for shared services. Tests pass overrides last in a fresh graph.
- **Design** holds colors and reusable SwiftUI controls. Regenerate Pip and the audio cues with `swift Tools/MakeMascot.swift` and `python3 Tools/chimes.py` from this directory.

### Daily boards

The seed is the UTC day since the Unix epoch. A fixed integer generator and shuffle produce the same board on either OS. The generator intersects the curated targets in `daily.txt` with `dictionary.txt`, chooses cuts of two or three letters and rejects repeated tiles. It looks for ten additional two-tile words so players can reach 100. A bounded fallback uses a validated campaign layout. The full dictionary validates guesses. Keep the seed algorithm and word lists stable across releases or version the daily puzzle IDs.

### Saves and privacy

**Version 2 starts over.** It removes the old SwiftData game store and its sidecars once without loading the old schema. Existing v1 levels, pack currency and scores do not transfer. The new campaign uses separate versioned saves.

Guests play locally. Sign in with Apple lets the game associate a profile with an app-specific identifier. iCloud key-value storage syncs the signed-in profile, including the campaign and up to 30 played daily boards. Restoring after reinstall requires a completed sync and the same Apple and iCloud accounts. Guest progress merges on sign-in. Resetting a board preserves unlocks. Settings can erase the current profile’s game progress.

See [privacy and data](Docs/Privacy.md) and the [release checklist](Docs/Release.md). [Open an issue](https://github.com/brody2002/FragmentedFour/issues/new) for support or feedback. Issues are public, so leave out personal and payment information.
