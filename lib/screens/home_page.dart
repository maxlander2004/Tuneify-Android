/*
 *     Copyright (C) 2026 Valeri Gokadze
 *
 *     Musify is free software: you can redistribute it and/or modify
 *     it under the terms of the GNU General Public License as published by
 *     the Free Software Foundation, either version 3 of the License, or
 *     (at your option) any later version.
 *
 *     Musify is distributed in the hope that it will be useful,
 *     but WITHOUT ANY WARRANTY; without even the implied warranty of
 *     MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *     GNU General Public License for more details.
 *
 *     You should have received a copy of the GNU General Public License
 *     along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musify/constants/app_constants.dart';
import 'package:musify/extensions/l10n.dart';
import 'package:musify/main.dart';
import 'package:musify/services/common_services.dart';
import 'package:musify/services/listening_stats_service.dart';
import 'package:musify/services/playlists_manager.dart';
import 'package:musify/services/settings_manager.dart';
import 'package:musify/theme/app_themes.dart';
import 'package:musify/utilities/app_utils.dart';
import 'package:musify/utilities/async_loader.dart';
import 'package:musify/utilities/listening_stats_utils.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:musify/widgets/announcement_box.dart';
import 'package:musify/widgets/listening_recap_card.dart';
import 'package:musify/widgets/song_bar.dart';
import 'package:musify/widgets/tuneify/artwork_gradient.dart' as tg;
import 'package:musify/widgets/mini_player_bottom_space.dart';
import 'package:musify/widgets/tuneify/tuneify_chip_row.dart';
import 'package:musify/widgets/tuneify/tuneify_cover.dart';
import 'package:musify/widgets/tuneify/tuneify_list_row.dart';
import 'package:musify/widgets/tuneify/tuneify_section_header.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Future<List> _suggestedPlaylistsFuture;
  late Future<List> _recommendedSongsFuture;

  int _selectedFilter =
      0; // 0 All,1 Recommended,2 Playlists,3 Downloaded,4 Recent

  @override
  void initState() {
    super.initState();
    _suggestedPlaylistsFuture = getPlaylists(
      playlistsNum: recommendedCubesNumber,
    );
    _recommendedSongsFuture = getRecommendedSongs();
    externalRecommendations.addListener(_refreshRecommendedSongs);
  }

  @override
  void dispose() {
    externalRecommendations.removeListener(_refreshRecommendedSongs);
    super.dispose();
  }

  void _refreshRecommendedSongs() {
    if (!mounted) return;
    setState(() {
      _recommendedSongsFuture = getRecommendedSongs();
    });
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  bool get _showRecommended => _selectedFilter == 0 || _selectedFilter == 1;
  bool get _showPlaylists => _selectedFilter == 0 || _selectedFilter == 2;
  bool get _showDownloaded => _selectedFilter == 0 || _selectedFilter == 3;
  bool get _showRecent => _selectedFilter == 0 || _selectedFilter == 4;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final recentlyPlayed = userRecentlyPlayed.value;
    final hasRecent = recentlyPlayed.isNotEmpty;

    final filterLabels = <String>[
      'All',
      'Recommended',
      'Playlists',
      'Downloaded',
      if (hasRecent) 'Recent',
    ];

    final selectedSet = <int>{
      _selectedFilter.clamp(0, filterLabels.length - 1),
    };

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _recommendedSongsFuture = getRecommendedSongs();
            _suggestedPlaylistsFuture = getPlaylists(
              playlistsNum: recommendedCubesNumber,
            );
          });
        },
        child: tg.ArtworkGradient(
          songId: audioHandler.mediaItem.valueOrNull?.id,
          color: tuneifyGreen,
          opacity: 0.18,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: commonSingleChildScrollViewPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _greeting(),
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: colorScheme.onSurface,
                            letterSpacing: -0.8,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(FluentIcons.person_24_regular),
                        onPressed: () => context.push('/settings'),
                      ),
                    ],
                  ),
                ),
                ValueListenableBuilder<String?>(
                  valueListenable: announcementURL,
                  builder: (_, url, __) {
                    if (url == null) return const SizedBox.shrink();
                    final isSponsorship = isSponsorshipAnnouncementUrl(url);
                    return AnnouncementBox(
                      message: isSponsorship
                          ? context.l10n!.sponsorProject
                          : context.l10n!.newAnnouncement,
                      url: url,
                      icon: isSponsorship
                          ? FluentIcons.heart_24_filled
                          : FluentIcons.megaphone_24_filled,
                      onDismiss: () async {
                        announcementURL.value = null;
                      },
                    );
                  },
                ),
                TuneifyChipRow(
                  labels: filterLabels,
                  selected: selectedSet,
                  onChanged: (s) {
                    if (s.isNotEmpty) {
                      setState(() => _selectedFilter = s.first);
                    }
                  },
                ),
                const SizedBox(height: 8),
                if (offlineMode.value)
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          FluentIcons.cloud_off_24_regular,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "You're offline",
                          style: TextStyle(
                            fontSize: 13,
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (hasRecent) ...[_buildQuickActionsGrid(recentlyPlayed)],
                if (_showRecent && hasRecent) ...[
                  _buildContinueListening(recentlyPlayed.first),
                ],
                if (_showRecommended) ...[
                  _buildQuickPicks(),
                  _buildRecommendedSongsSection(),
                ],
                if (_showPlaylists) ...[
                  _buildYourPlaylistsShelf(),
                  _buildLikedSongsCard(),
                ],
                if (_showDownloaded) ...[_buildOfflineShelf()],
                _buildCurrentMonthRecapSection(),
                const MiniPlayerBottomSpace(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionsGrid(List<dynamic> recent) {
    final items = recent.take(6).toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 3.0,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final s = items[index];
          final song = s is Map
              ? Map<String, dynamic>.from(s)
              : <String, dynamic>{};
          final title = song['title']?.toString() ?? '';
          return Material(
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(6),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                audioHandler.addPlaylistToQueue([song], replace: true);
                audioHandler.playSong(song);
              },
              child: Row(
                children: [
                  TuneifyCover(
                    size: 56,
                    imageUrl:
                        song['highResImage']?.toString() ??
                        song['image']?.toString(),
                    title: title,
                    borderRadius: 0,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildContinueListening(Map song) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TuneifySectionHeader(title: 'Continue listening'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Material(
            color: Theme.of(context).colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                audioHandler.addPlaylistToQueue([song], replace: true);
                audioHandler.playSong(song);
              },
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    TuneifyCover(
                      size: 56,
                      imageUrl:
                          song['highResImage']?.toString() ??
                          song['image']?.toString(),
                      title: song['title']?.toString(),
                      borderRadius: 10,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song['title']?.toString() ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            song['artist']?.toString() ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: () {
                        audioHandler.addPlaylistToQueue([song], replace: true);
                        audioHandler.playSong(song);
                      },
                      child: const Text('Resume'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickPicks() {
    return AsyncLoader<List<dynamic>>(
      future: _recommendedSongsFuture,
      loadingWidget: const Center(child: SizedBox.shrink()),
      builder: (context, data) {
        if (data.isEmpty) return const SizedBox.shrink();
        final pages = <List<dynamic>>[];
        for (var i = 0; i < data.length; i += 4) {
          pages.add(data.sublist(i, (i + 4).clamp(0, data.length)));
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TuneifySectionHeader(title: 'Quick picks'),
            SizedBox(
              height: 4 * 60.0,
              child: PageView.builder(
                itemCount: pages.length,
                itemBuilder: (context, pageIndex) {
                  final pageSongs = pages[pageIndex];
                  return Column(
                    children: pageSongs.map((s) {
                      final song = s is Map
                          ? Map<String, dynamic>.from(s)
                          : <String, dynamic>{};
                      return TuneifyListRow(
                        title: song['title']?.toString() ?? '',
                        subtitle: song['artist']?.toString(),
                        coverUrl:
                            song['highResImage']?.toString() ??
                            song['image']?.toString(),
                        coverTitle: song['title']?.toString(),
                        onTap: () {
                          audioHandler.addPlaylistToQueue([
                            song,
                          ], replace: true);
                          audioHandler.playSong(song);
                        },
                        onLongPress: () {
                          showModalBottomSheet(
                            context: context,
                            builder: (_) => SongBar(song, true),
                          );
                        },
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRecommendedSongsSection() {
    return AsyncLoader<List<dynamic>>(
      future: _recommendedSongsFuture,
      builder: (context, data) {
        if (data.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TuneifySectionHeader(title: context.l10n!.recommendedForYou),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: data.length,
              itemBuilder: (context, index) {
                final song = data[index];
                return TuneifyListRow(
                  title: (song is Map ? song['title'] : null)?.toString() ?? '',
                  subtitle: (song is Map ? song['artist'] : null)?.toString(),
                  coverUrl:
                      (song is Map
                              ? (song['highResImage'] ?? song['image'])
                              : null)
                          ?.toString(),
                  coverTitle: (song is Map ? song['title'] : null)?.toString(),
                  onTap: () {
                    if (song is Map) {
                      audioHandler.addPlaylistToQueue([song], replace: true);
                      audioHandler.playSong(song);
                    }
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildYourPlaylistsShelf() {
    return ValueListenableBuilder<List>(
      valueListenable: userLikedPlaylists,
      builder: (_, liked, __) {
        return ValueListenableBuilder<List>(
          valueListenable: userCustomPlaylists,
          builder: (_, custom, __) {
            return AsyncLoader<List<dynamic>>(
              future: _suggestedPlaylistsFuture,
              builder: (context, suggested) {
                final all = <Map>[
                  ...liked.where((p) => !isArtistPlaylist(p)),
                  ...custom,
                  ...suggested.whereType<Map>(),
                ];
                if (all.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TuneifySectionHeader(title: 'Your playlists'),
                    SizedBox(
                      height: 150,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: all.length.clamp(0, 10),
                        itemBuilder: (context, index) {
                          final pl = all[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: GestureDetector(
                              onTap: () =>
                                  context.push('/home/playlist/${pl['ytid']}'),
                              child: SizedBox(
                                width: 110,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _PlaylistCollage(playlist: pl),
                                    const SizedBox(height: 6),
                                    Text(
                                      pl['title']?.toString() ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildLikedSongsCard() {
    return ValueListenableBuilder<List>(
      valueListenable: userLikedSongsList,
      builder: (_, likedSongs, __) {
        if (likedSongs.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Material(
            color: Theme.of(context).colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.go('/library/userSongs/liked'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      FluentIcons.heart_24_filled,
                      color: Theme.of(context).colorScheme.primary,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Liked Songs',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${likedSongs.length} songs',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.tonal(
                      onPressed: () {
                        audioHandler.playPlaylistSong(
                          playlist: {
                            'title': 'Liked Songs',
                            'list': likedSongs,
                          },
                          songIndex: 0,
                          shuffle: true,
                        );
                      },
                      child: const Text('Shuffle'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOfflineShelf() {
    return ValueListenableBuilder<List>(
      valueListenable: userOfflineSongs,
      builder: (_, offline, __) {
        if (offline.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TuneifySectionHeader(title: 'Available offline'),
            ...offline.take(5).map((song) {
              return TuneifyListRow(
                title: song['title']?.toString() ?? '',
                subtitle: song['artist']?.toString(),
                coverUrl: song['artworkPath'] != null
                    ? null
                    : (song['highResImage']?.toString() ??
                          song['image']?.toString()),
                coverPath: song['artworkPath']?.toString(),
                coverTitle: song['title']?.toString(),
                trailing: Icon(
                  FluentIcons.pin_24_filled,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
                onTap: () {
                  audioHandler.addPlaylistToQueue([song], replace: true);
                  audioHandler.playSong(song);
                },
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildCurrentMonthRecapSection() {
    return ValueListenableBuilder<bool>(
      valueListenable: wrappedEnabled,
      builder: (_, isEnabled, __) {
        if (!isEnabled) return const SizedBox.shrink();

        final currentMonthKey = listeningStatsMonthKey(DateTime.now());
        final monthStats = listeningStatsService.monthStats(currentMonthKey);
        final songs = listeningStatsService.monthTopSongs(currentMonthKey);
        final displayMinutes = monthDisplayMinutes(monthStats);
        if (displayMinutes <= 0 && songs.isEmpty) {
          return const SizedBox.shrink();
        }

        final previewSongs = songs.take(wrappedShareSongsLimit).toList();
        final periodLabel = formatMonthPeriodLabel(
          Localizations.localeOf(context),
          currentMonthKey,
        );

        return Column(
          children: [
            TuneifySectionHeader(title: context.l10n!.timeMachine),
            ListeningRecapCard(
              periodLabel: periodLabel,
              minutes: displayMinutes,
              songs: previewSongs,
              onSongTap: (index) => _playRecapSongs(previewSongs, index),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () => context.push('/home/timeMachine'),
                  icon: const Icon(FluentIcons.arrow_right_24_regular),
                  label: Text(context.l10n!.listeningStats),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _playRecapSongs(
    List<Map<String, dynamic>> songs,
    int index,
  ) async {
    if (songs.isEmpty) return;
    await audioHandler.playPlaylistSong(
      playlist: {'title': context.l10n!.timeMachine, 'list': songs},
      songIndex: index,
    );
  }
}

class _PlaylistCollage extends StatelessWidget {
  const _PlaylistCollage({required this.playlist});

  final Map playlist;

  @override
  Widget build(BuildContext context) {
    final list = playlist['list'];
    final covers = <String>[];
    if (list is List) {
      for (final s in list) {
        if (s is Map) {
          final img = (s['highResImage'] ?? s['image'])?.toString();
          if (img != null && img.isNotEmpty) covers.add(img);
        }
        if (covers.length >= 4) break;
      }
    }
    final image = playlist['image']?.toString();

    if (covers.length >= 4) {
      return SizedBox(
        width: 110,
        height: 110,
        child: GridView.count(
          crossAxisCount: 2,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: covers
              .take(4)
              .map((u) => CachedNetworkImage(imageUrl: u, fit: BoxFit.cover))
              .toList(),
        ),
      );
    }

    return TuneifyCover(
      size: 110,
      imageUrl: image,
      title: playlist['title']?.toString(),
      borderRadius: 12,
    );
  }
}
