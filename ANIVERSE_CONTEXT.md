# AniVerse — Project Context & Engineering Summary

> Reuse this file in future sessions to resume development with full context.

## 1. Overview & Repository
- **App Name:** AniVerse (Android label in `android/app/src/main/AndroidManifest.xml`, root title in `lib/main.dart`)
- **Workspace Path:** `c:\Users\MUKUNTH S.K\Downloads\gdg itech\PLAN\animestream-master`
- **Source UI:** Copied from `PLAN/MY OLD UI/aniverse-flutter-main/lib/{models,services,screens}` → `lib/aniverse/`
- **Base Backend:** `frostnova721/animestream` (`v1.4.8-beta5`, kept 100% intact)
- **GitHub Repo:** https://github.com/26u126-design/aniverse-app (`public`, branch `main`)
- **Latest APK:** `build/app/outputs/flutter-apk/app-debug.apk`
- **Branding / Logo:** Custom neon purple-to-pink play triangle with orbital ring & cyan glow on `#08080F` (`lib/assets/icons/logo.png`, applied across all 35 Android launcher & splash PNGs).
- **Disclaimer:** Added prominently at the top of `README.md` and as a one-time first-launch dialog in `lib/aniverse/aniverse_shell.dart` (`av_disclaimer_accepted_v1`).

## 2. Key Commit History (`main`)
| Commit | Summary |
| --- | --- |
| `747de95` | Initial commit: AniVerse custom UI on Animestream backend, custom logo & Android icons/splash, Gradle wrapper `9.8.2` |
| `15802b3` | Added copyright disclaimer to `README.md` and one-time first-launch dialog in `AniverseShell` |
| `b821a9f` | Fixed scraper, extractor, and provider parsing bugs across 10 files |
| `34c184a` | Fixed AniList GraphQL escaping/`bannerImage`, StreamWish, Kwik, `MainNavProvider`, `InfoProvider`, and HTTP cache decoding |
| `99ba1b1` | Added `TitleMatcher` + unit tests (fixes *Dragon Ball Super: Beerus* playing another show), `anilistId`/`malId` routing fix, global theme, redesigned `HomeScreen`, upgraded `SourceBoxes` |
| `c1670b9` | Added AniList `streamingEpisodes` preview thumbnails/titles, `SeasonsBar`, auto-open to Watch/Episodes, fixed `mobileControls.dart` ms/s precedence bug, added Skip Intro & Skip Ending on mobile & desktop |
| `ae98763` | **AniVerse v2:** `AniVerseTheme` (`Poppins` + `Inter`), `FranchiseResolver` (all seasons/movies/OVAs chronologically), `EpisodeToolbar` (countdown, search, filters, sort), Surprise Me dice button, revamped `BrowseScreen` & `WatchlistScreen` |

## 3. Architecture & Important Files

### Custom AniVerse Layer (`lib/aniverse/`)
- `lib/aniverse/aniverse_shell.dart` — Responsive shell (`NavigationRail` on wide screens, `NavigationBar` + `Drawer` on mobile), first-launch disclaimer dialog, initializes Animestream backend (`MainNavProvider`, `DownloadHistory`, `checkForUpdates`).
- `lib/aniverse/theme/aniverse_theme.dart` — Unified design system: **Poppins** (display/headings) + **Inter** (body/UI/metadata), Obsidian `#07070D`, Surface `#11111D`, Card `#161626`, Violet `#8B5CF6`, Pink `#EC4899`, Cyan `#06B6D4`, Emerald `#10B981`.
- `lib/aniverse/services/animestream_bridge.dart` — Connects AniVerse UI to Animestream:
  - `openAnime()` / `openAnimeInfo()` (defaults to `openToWatch: true`; resolves missing `anilistId` via `Anilist().search()` + `TitleMatcher` instead of blindly passing `malId`).
  - `playDirectStream()` (uses `BetterPlayerWrapper` on Android w/ PiP, `FvpWrapper` on desktop).
  - `enqueueDownload()` (uses `DownloadManager().addDownloadTask`).
  - `fetchSyncedWatchlist()` (reads `DatabaseHandler().getUserAnimeList`).
- `lib/aniverse/screens/`: `home_screen.dart` (spotlight hero carousel, Surprise Me dice button, genre pills, Continue Watching w/ progress bars, carousels), `browse_screen.dart` (cinematic poster grid + rounded filters), `watchlist_screen.dart` (Watch Stats summary strip + poster rows + tracker sync + JSON export), `downloads_screen.dart`, `plugins_screen.dart`, `watch_room_screen.dart`, `archive_screen.dart`, `manga_screen.dart`, `manga_reader_screen.dart`, `schedule_screen.dart`.

### Core Backend & Fixes (`lib/core/` & `lib/ui/`)
- `lib/core/anime/providers/titleMatcher.dart` — Normalized scoring (`exact`, token F1, season/number mismatch penalty, strong missing-subtitle penalty like `beerus`). Confidence threshold `0.72`.
- `lib/core/database/anilist/franchiseResolver.dart` — Recursive, cycle-safe, cached `PREQUEL`/`SEQUEL` graph traversal returning chronological `FranchiseEntry` lists (Season 1 → Season 2 → Movies/OVAs).
- `lib/core/database/anilist/{anilist.dart, queries.dart, types.dart}` & `lib/core/database/types.dart` — Fetches `streamingEpisodes { title thumbnail }`, escapes GraphQL search quotes/backslashes, fixes `banner` → `bannerImage`, null-guards `description`.
- `lib/ui/models/providers/infoProvider.dart` — Refuses low-confidence auto-matches (`< 0.72`), exposes `matchScore`, `isExactMatch`, `isConfidentMatch`, `matchWarning`, `candidateMatches`, `selectCandidate()`, enriches episodes with AniList `streamingEpisodes`, adds `episodeSearchQuery`, `episodeFilter` (`all`/`unwatched`/`watched`/`dub`/`filler`), `episodesDescending`, and `nextEpisodeCountdown`.
- `lib/ui/models/widgets/infoPageWidgets/{seasonsBar.dart, episodeToolbar.dart, episodeGrid.dart, sourceBoxes.dart, watchSection.dart}` & `lib/ui/pages/info/infoMobile.dart` — Chronological All-Seasons strip, airing countdown, live episode search/filter/sort, 16:9 preview thumbnail + real episode titles, upgraded source match confidence pill & 1-tap candidate chips.
- `lib/ui/models/widgets/player/{mobileControls/mobileControls.dart, desktopControls/desktopControls.dart}` — Fixed `((position ?? 0) / 1000)` precedence bug; added **Skip Intro** & **Skip Ending (→ Next Ep)** buttons on both mobile and desktop.
- **Provider fixes:** `anizone.dart`, `anikoto.dart`, `animegg.dart`, `animeonsen.dart`, `reanime.dart`, `animepahe.dart`, `gojo.dart`, `vidtube.dart`, `streamwish.dart`, `kwik.dart`, `sourceManager.dart`, `runtimeDatas.dart`, `http_client.dart`, `mainNavProvider.dart`.

## 4. Environment & Build Notes
- **Flutter / Dart:** `Flutter 3.50.3` / `Dart 3.14.3`
- **Android NDK:** `28.2.13676358` (`r28c`) installed at `C:\Users\MUKUNTH S.K\AppData\Local\Android\Sdk\ndk\28.2.13676358`
- **Gradle Wrapper:** `gradle-9.8.2-all.zip` (locally cached)
- **Merged UI Dependency:** `shared_preferences: ^2.3.2` (resolved to `2.5.6`)
- **FilePicker API:** Project uses `file_picker` v12 static API (`FilePicker.pickFiles()` returns `List<PlatformFile>`, `FilePicker.getDirectoryPath()`).
- **Windows Developer Mode:** Not enabled (symlink notice on `flutter pub get`; does **not** affect Android APK builds).

## 5. Verification Status
- `flutter analyze --no-pub --no-fatal-infos`: **0 errors, 0 warnings** (only Flutter 3.47+ deprecation info on `package:flutter/material.dart`).
- `flutter test --no-pub`: **14/14 passing** (`cache_storage_test.dart`, `local_tracker_test.dart`, `title_matcher_test.dart`, `franchise_resolver_test.dart`).
- `flutter build apk --debug --no-pub`: **Succeeded** (`build/app/outputs/flutter-apk/app-debug.apk`).

## 6. Known Upstream Provider Notes
- **Live & Working:** AniList GraphQL, AniSkip, Internet Archive, AnimeOnsen (OAuth POST), Anikoto (search→episodes→servers→Megaplay), AnimEgg (`360p/480p/720p/1080p` MP4), ReAnime (`/api/flix/...` sub & dub).
- **Intermittent:** AniZone (search 200 OK; episode requests occasionally time out / DNS fail).
- **Blocked / Dead Upstream:** AnimePahe (`403 Forbidden`, no anti-bot bypass performed), Gojo (`animetsu.live` DNS does not resolve).

## 7. Quick Commands
```powershell
cd "c:\Users\MUKUNTH S.K\Downloads\gdg itech\PLAN\animestream-master"
flutter test --no-pub
flutter analyze --no-pub --no-fatal-infos
flutter build apk --debug --no-pub
```

## 8. Potential Next Ideas
- Add chapter markers / timeline ticks for OP/ED directly on the player seek bar (inspired by `AnymeX/lib/screens/anime/watch/chapters`).
- Add auto-skip OP/ED toggle in Settings (with countdown toast before skipping).
- Optional: hide dead/blocked upstream sources (`AnimePahe`, `Gojo`) behind a settings toggle.
- Optional: re-skin remaining native Animestream screens (`DownloadsPage`, `SettingsPage`, `AnimeLists`) with `AniVerseTheme` cards.
