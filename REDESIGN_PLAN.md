# Deeper UI Redesign Plan (Spotify-grade)

Goal: move beyond the current re-skin and make Home, Now Playing, Search, and Library look and behave like a Spotify-grade app, while keeping every feature working and all tests passing.

Constraints:
- Do not change protected music-source files (YouTube clients, ProxyManager, search/stream functions). UI and presentation only.
- Keep all existing features, routes, and data flows.
- Keep `flutter analyze` at 0 errors/warnings and `flutter test` green.
- Use only packages already in the project. New user-visible strings go in `lib/localization/app_en.arb`.
- Support Android phones 360-430 dp, desktop/tablet, RTL, text scale 1.3, light/dark/pure-black themes.

## Target visual language (Spotify-grade)

- Surfaces: pure black `#000000` (dark) / `#121212` (cards) / `#181818` (elevated). Light theme stays clean white with grey cards.
- Accent: Spotify green `#1DB954` for primary actions, play button, progress, selected chips.
- Typography: large bold titles (26-32, weight 900), medium section headers (18-20, weight 800), body 14-15, secondary 12-13 grey.
- Shapes: cover art rounded 4-8px; cards 8-12px; chips pill; buttons circular (play) or 24px pill (text).
- Spacing: 16px screen padding, 8-12px between items, 20-24px between sections.
- Motion: 150-250ms ease-out for transitions; no heavy animation.

## Navigation shell (bottom_navigation_page.dart)

Current: 4 tabs (Home, Explore/Search, Library, Settings) with a custom dock and sidebar.
Spotify: 3 tabs (Home, Search, Your Library) plus a persistent mini-player above the bar; Settings lives under profile.

Plan:
1. Reduce phone bottom bar to 3 tabs: Home, Search, Your Library. Move Settings entry into a profile/account menu in Home top bar (already has person icon).
2. Keep the mini-player floating above the bottom bar, full width, 64px, with progress line at top.
3. Desktop: keep sidebar but rename "Your library" section and show pinned/recent playlists; collapse to 72px icons under 1000px.
4. Offline mode: hide Search tab (already done); show offline badge in Home.

Files: `lib/screens/bottom_navigation_page.dart`, `lib/services/router_service.dart` (verify routes).

## Home (lib/screens/home_page.dart)

Current: greeting, filter chips, continue listening, quick picks, playlists, liked songs, offline, recap.
Spotify: large greeting, 2-column quick-action grid of recently played, horizontal shelves ("Made for you", "Recently played", "Your playlists", "Popular artists"), no filter chips at top.

Plan:
1. Top bar: greeting ("Good morning/afternoon/evening") in 28px bold left; profile avatar right (opens settings/account sheet).
2. Quick actions: 2-column grid of up to 6 recently played items (cover left, title right, rounded 6px card, surfaceContainerHigh). Tap plays. (Already started; refine styling.)
3. Section "Made for you": horizontal shelf of 10 recommended songs/playlists as square cards (140x140) with title below.
4. Section "Recently played": horizontal shelf of recent tracks.
5. Section "Your playlists": horizontal shelf of user playlists.
6. Section "Liked Songs" card: full-width gradient card with heart icon, count, "Shuffle" button.
7. Section "Available offline": horizontal shelf (not vertical list) when offline.
8. Section "Your month in music" (time machine): keep as card.
9. Remove top filter chips; move filtering to Library. Keep pull-to-refresh.
10. Artwork gradient background behind top area (subtle, 0.12 opacity) based on current song.

Files: `lib/screens/home_page.dart`, `lib/widgets/tuneify/*`.

## Now Playing (lib/screens/now_playing_page.dart + widgets/now_playing/*)

Current: artwork, controls, bottom actions, lyrics flip card.
Spotify: full-screen artwork (large, centered), title/artist, progress slider with times, big circular green play button with skip left/right (smaller), shuffle/repeat/queue/like/device at bottom, gradient background from artwork, lyrics toggle.

Plan:
1. Background: vertical gradient from artwork dominant color to black (use tg.ArtworkGradient with 0.35 opacity, plus a bottom fade). Keep current artwork gradient but increase presence.
2. Artwork: 85% of width, rounded 8px, shadow. Centered. Hero tag stays.
3. Metadata: title 22px bold, artist 15px grey, centered under artwork, with "..." more menu.
4. Progress: thin 4px slider, time labels 11px grey, draggable.
5. Controls row: shuffle (left, small), previous (medium), play (large green circle 72px), next (medium), repeat (right, small). Space evenly.
6. Bottom actions: like, add to playlist, share, queue, lyrics toggle, device. Use icon buttons 24px.
7. Lyrics: keep flip card but style as a bottom sheet overlay with synced highlight in green; add "Lyrics not synced" state (already added key).
8. Queue: swipe up or tap queue icon opens bottom sheet with queue list (already QueueWidget).

Files: `lib/screens/now_playing_page.dart`, `lib/widgets/now_playing/now_playing_artwork.dart`, `now_playing_controls.dart`, `bottom_actions_row.dart`, `synced_lyrics_view.dart`.

## Search (lib/screens/search_page.dart)

Current: search bar, recent searches as chips, filter chips, grouped results.
Spotify: large search bar, empty state with colored category cards (2x grid or 2-col masonry), recent searches, results grouped with top result card.

Plan:
1. Search bar: full-width pill at top, 48px, with clear button; keep loading indicator.
2. Empty state: 2-column grid of category cards (Browse all) with gradient backgrounds and bold titles (Songs, Artists, Albums, Playlists, Radio, Podcasts). Tap runs a search/filter.
3. Recent searches: horizontal chips with "Clear all".
4. Results: keep top result card (larger, with play button), then grouped sections with "See all". Add horizontal shelves for albums/playlists instead of vertical lists where possible.
5. Keep filter chips but restyle as pill row; default "All".

Files: `lib/screens/search_page.dart`, `lib/widgets/custom_search_bar.dart`.

## Library (lib/screens/library_page.dart)

Current: pinned, custom playlists, folders, liked playlists, liked artists, offline playlists, added playlists.
Spotify: top filter chips (Playlists, Artists, Albums, Podcasts), list of items with cover + title + subtitle + trailing menu, "Liked Songs" pinned, sort/filter button, "Create" FAB or top button.

Plan:
1. Top: title "Your Library" + sort button (by recent/name) + filter chips (All/Playlists/Folders/Artists/Albums).
2. Pinned at top: "Liked Songs" (gradient card), "Recently played", "Offline songs" as compact rows.
3. List: single column of rows (cover 48px, title, subtitle, trailing menu). Group by selected filter.
4. Folders: show as rows with folder icon; tap expands.
5. Offline playlists section when offline.
6. Add "Create playlist/folder" as a floating button or top action.
7. Empty state: illustration + "Create your first playlist".

Files: `lib/screens/library_page.dart`, `lib/widgets/playlist_bar.dart`.

## Shared widgets to update

- `lib/widgets/tuneify/tuneify_cover.dart`: add `elevated` shadow option; keep radius.
- `lib/widgets/mini_player.dart`: floating card with rounded 12px, shadow, progress line top.
- `lib/widgets/announcement_box.dart`: restyle as pill banner.
- `lib/widgets/section_header.dart` / `section_title.dart`: unify into one component with "See all".

## Implementation order (each as its own commit/branch)

Phase R1: Navigation shell (3 tabs) + mini-player float.
Phase R2: Home deep redesign.
Phase R3: Now Playing deep redesign.
Phase R4: Search deep redesign.
Phase R5: Library deep redesign.
Phase R6: Polish (shadows, motion, empty states) + full test run.

Each phase: `flutter pub get`, `flutter gen-l10n`, `dart format .`, `flutter analyze`, `flutter test`; fix only caused issues; commit on its own branch.

## Risks

- Removing filter chips from Home affects `_selectedFilter` logic; keep logic but hide UI or move to Library.
- Navigation tab count change affects router indices; update `_getNavigationItems` and shell branch mapping carefully.
- Now Playing artwork gradient color extraction is not available; use fixed green + artwork average not needed.
- Device-only verification: mini-player touch targets, gesture navigation, lyrics sync.

## Out of scope for this plan

- Backend/music-source changes.
- New packages.
- Localization beyond existing keys (add keys only when new user-visible strings appear).
