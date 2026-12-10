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

import 'dart:async';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musify/constants/app_constants.dart';
import 'package:musify/database/radio_stations.db.dart';
import 'package:musify/extensions/l10n.dart';
import 'package:musify/main.dart';
import 'package:musify/models/radio_model.dart';
import 'package:musify/services/common_services.dart';
import 'package:musify/services/data_manager.dart';
import 'package:musify/services/playlists_manager.dart';
import 'package:musify/services/router_service.dart';
import 'package:musify/utilities/app_utils.dart';
import 'package:musify/utilities/flutter_toast.dart';
import 'package:musify/widgets/artist_bar.dart';
import 'package:musify/widgets/custom_bar.dart';
import 'package:musify/widgets/custom_search_bar.dart';
import 'package:musify/widgets/mini_player_bottom_space.dart';
import 'package:musify/widgets/radio_station_card.dart';
import 'package:musify/widgets/section_title.dart';
import 'package:musify/widgets/song_bar.dart';
import 'package:musify/widgets/tuneify/tuneify_chip_row.dart';
import 'package:musify/widgets/tuneify/tuneify_section_header.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:musify/widgets/tuneify/tuneify_skeleton.dart';

// Global notifier so the search history stays reactive across the app.
final ValueNotifier<List> searchHistoryNotifier = ValueNotifier<List>(
  Hive.box('user').get('searchHistory', defaultValue: []),
);

void reloadSearchHistoryFromStorage() {
  searchHistoryNotifier.value = Hive.box('user')
      .get('searchHistory', defaultValue: []);
}

const _suggestionsDebounce = Duration(milliseconds: 300);
const _maxHistoryItems = 30;
const _maxItemsPerSection = 5;
const _maxItemsFull = 15;
const _maxArtists = 3;

/// Immutable snapshot of everything the page can show for one query.
class _SearchResults {
  const _SearchResults({
    this.songs = const [],
    this.artists = const [],
    this.albums = const [],
    this.playlists = const [],
    this.radios = const [],
  });

  final List<dynamic> songs;
  final List<Map<String, dynamic>> artists;
  final List<dynamic> albums;
  final List<dynamic> playlists;
  final List<RadioStation> radios;

  bool get isEmpty =>
      songs.isEmpty &&
      artists.isEmpty &&
      albums.isEmpty &&
      playlists.isEmpty &&
      radios.isEmpty;

  _SearchResults copyWith({
    List<dynamic>? songs,
    List<Map<String, dynamic>>? artists,
    List<dynamic>? albums,
    List<dynamic>? playlists,
    List<RadioStation>? radios,
  }) {
    return _SearchResults(
      songs: songs ?? this.songs,
      artists: artists ?? this.artists,
      albums: albums ?? this.albums,
      playlists: playlists ?? this.playlists,
      radios: radios ?? this.radios,
    );
  }
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchBar = TextEditingController();
  final FocusNode _inputNode = FocusNode();
  final ValueNotifier<bool> _loading = ValueNotifier(false);

  _SearchResults _results = const _SearchResults();
  List<String> _suggestions = [];

  /// The query the current results belong to. Empty means "no search active".
  String _activeQuery = '';

  int _selectedFilter = 0; // 0 All,1 Songs,2 Artists,3 Albums,4 Playlists

  Timer? _debounce;
  int _searchRequestId = 0;
  int _suggestionRequestId = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchBar.dispose();
    _inputNode.dispose();
    _loading.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final requestId = ++_suggestionRequestId;

    // An emptied field goes back to the history and drops old results.
    if (value.trim().isEmpty) {
      unawaited(_search(''));
      return;
    }

    _debounce = Timer(_suggestionsDebounce, () async {
      try {
        final suggestions = await getSearchSuggestions(value);
        if (!mounted || requestId != _suggestionRequestId) return;
        setState(() => _suggestions = List<String>.from(suggestions));
      } catch (e, stackTrace) {
        logger.log(
          'Error while fetching search suggestions',
          error: e,
          stackTrace: stackTrace,
        );
      }
    });
  }

  Future<void> _submit([String? query]) async {
    if (query != null) {
      _searchBar.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
    _inputNode.unfocus();
    await _search(_searchBar.text);
  }

  Future<void> _search(String rawQuery) async {
    final query = rawQuery.trim();
    final requestId = ++_searchRequestId;

    // Anything still pending for suggestions is now irrelevant.
    _debounce?.cancel();
    _suggestionRequestId++;

    if (query.isEmpty) {
      _loading.value = false;
      setState(() {
        _activeQuery = '';
        _suggestions = [];
        _results = const _SearchResults();
      });
      return;
    }

    bool isStale() => !mounted || requestId != _searchRequestId;

    void update(_SearchResults Function(_SearchResults current) change) {
      if (isStale()) return;
      setState(() => _results = change(_results));
    }

    _loading.value = true;
    setState(() {
      _activeQuery = query;
      _suggestions = [];
      // Radio stations are local, so they show up immediately.
      _results = _SearchResults(radios: _searchRadioStations(query));
    });
    _saveToHistory(query);

    // Started once so the songs fallback can reuse it without a second request.
    final artistsFuture = _guard<List<Map<String, dynamic>>>(
      'artists',
      () async =>
          (await searchArtists(query))
              .whereType<Map>()
              .map(Map<String, dynamic>.from)
              .toList(),
      const [],
    );

    final songsFuture = _guard<List<dynamic>>('songs', () async {
      final songs = await fetchSongsList(query);
      if (songs.isNotEmpty) return songs;

      final artists = await artistsFuture;
      if (artists.isEmpty) return const [];
      return _fetchSongsForArtist(query, artists.first);
    }, const []);

    final albumsFuture = _guard<List<dynamic>>(
      'albums',
      () => getPlaylists(query: query, type: 'album'),
      const [],
    );

    final playlistsFuture = _guard<List<dynamic>>(
      'playlists',
      () => getPlaylists(query: query, type: 'playlist'),
      const [],
    );

    // Each section appears as soon as its own request finishes.
    await Future.wait([
      artistsFuture.then((v) => update((r) => r.copyWith(artists: v))),
      songsFuture.then((v) => update((r) => r.copyWith(songs: v))),
      albumsFuture.then((v) => update((r) => r.copyWith(albums: v))),
      playlistsFuture.then((v) => update((r) => r.copyWith(playlists: v))),
    ]);

    if (!isStale()) _loading.value = false;
  }

  /// Runs [task], logging and returning [fallback] on failure so one broken
  /// source never blocks the others.
  Future<T> _guard<T>(
    String label,
    Future<T> Function() task,
    T fallback,
  ) async {
    try {
      return await task();
    } catch (e, stackTrace) {
      logger.log(
        'Error while searching online $label',
        error: e,
        stackTrace: stackTrace,
      );
      return fallback;
    }
  }

  /// When a query only matches an artist, look up songs by the artist's name.
  Future<List<dynamic>> _fetchSongsForArtist(
    String query,
    Map<String, dynamic> artist,
  ) async {
    final name = artist['title']?.toString().trim();
    if (name == null || name.isEmpty) return const [];

    final fallbackQueries = <String>{
      if (name.toLowerCase() != query.toLowerCase()) name,
      '$name songs',
      '$name music',
    };

    for (final fallbackQuery in fallbackQueries) {
      final songs = await fetchSongsList(fallbackQuery);
      if (songs.isNotEmpty) return songs;
    }
    return const [];
  }

  List<RadioStation> _searchRadioStations(String query) {
    final needle = query.toLowerCase();
    return radioStationsDB
        .where(
          (station) =>
              station.name.toLowerCase().contains(needle) ||
              (station.genre?.toLowerCase().contains(needle) ?? false),
        )
        .toList();
  }

  void _saveToHistory(String query) {
    // Re-searching an old query moves it back to the top.
    final updated = List.from(searchHistoryNotifier.value)
      ..remove(query)
      ..insert(0, query);
    if (updated.length > _maxHistoryItems) {
      updated.removeRange(_maxHistoryItems, updated.length);
    }
    _writeHistory(updated);
  }

  Future<void> _removeFromHistory(String query) async {
    _writeHistory(List.from(searchHistoryNotifier.value)..remove(query));
  }

  void _writeHistory(List updated) {
    searchHistoryNotifier.value = updated;
    unawaited(addOrUpdateData<List>('user', 'searchHistory', updated));
  }

  void _clearHistory() {
    searchHistoryNotifier.value = [];
    unawaited(addOrUpdateData('user', 'searchHistory', <dynamic>[]));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n!;
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              l10n.search,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Theme.of(context).colorScheme.onSurface,
                letterSpacing: -0.8,
              ),
            ),
          ),
          CustomSearchBar(
            loadingProgressNotifier: _loading,
            controller: _searchBar,
            focusNode: _inputNode,
            labelText: '${l10n.search}...',
            onChanged: _onChanged,
            onSubmitted: (_) => _submit(),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: commonSingleChildScrollViewPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_activeQuery.isEmpty) ...[
                    _buildBeforeTyping(context),
                  ] else if (_suggestions.isNotEmpty) ...[
                    _buildSuggestions(context),
                  ] else ...[
                    _buildFilterChips(),
                    const SizedBox(height: 8),
                    _buildResults(context, primaryColor),
                  ],
                  const MiniPlayerBottomSpace(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBeforeTyping(BuildContext context) {
    final l10n = context.l10n!;
    return ValueListenableBuilder<List>(
      valueListenable: searchHistoryNotifier,
      builder: (context, history, _) {
        if (history.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                Icon(
                  FluentIcons.search_24_regular,
                  size: 48,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.search,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Find songs, artists, albums and playlists',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                _buildCategoryGrid(),
                const SizedBox(height: 16),
                // Radio shortcut
                OutlinedButton.icon(
                  onPressed: () => context.go('/library/radioStations'),
                  icon: const Icon(FluentIcons.speaker_2_24_regular),
                  label: const Text('Radio stations'),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Text(
                    'Recent searches',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _clearHistory,
                    child: const Text('Clear all'),
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: history.map((q) {
                final query = q.toString();
                return InputChip(
                  label: Text(query),
                  onPressed: () => _submit(query),
                  onDeleted: () => _removeFromHistory(query),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            _buildCategoryGrid(),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => context.go('/library/radioStations'),
              icon: const Icon(FluentIcons.speaker_2_24_regular),
              label: const Text('Radio stations'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCategoryGrid() {
    final categories = <({String title, List<Color> colors, int filter})>[
      (title: 'Songs', colors: const [Color(0xFF1DB954), Color(0xFF0D5C2A)], filter: 1),
      (title: 'Artists', colors: const [Color(0xFF3B82F6), Color(0xFF1E3A8A)], filter: 2),
      (title: 'Albums', colors: const [Color(0xFFA855F7), Color(0xFF581C87)], filter: 3),
      (title: 'Playlists', colors: const [Color(0xFFF97316), Color(0xFF7C2D12)], filter: 4),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.6,
      ),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final c = categories[index];
        return Material(
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: c.colors,
              ),
            ),
            child: InkWell(
              onTap: () {
                setState(() => _selectedFilter = c.filter);
                _inputNode.requestFocus();
                if (_searchBar.text.trim().isNotEmpty) {
                  _submit();
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    c.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSuggestions(BuildContext context) {
    return Column(
      children: _suggestions.map((s) {
        return CustomBar(
          s,
          FluentIcons.search_24_regular,
          onTap: () => _submit(s),
          trailing: IconButton(
            icon: const Icon(FluentIcons.arrow_up_left_24_regular),
            onPressed: () {
              _searchBar.value = TextEditingValue(
                text: s,
                selection: TextSelection.collapsed(offset: s.length),
              );
            },
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFilterChips() {
    const labels = ['All', 'Songs', 'Artists', 'Albums', 'Playlists'];
    return TuneifyChipRow(
      labels: labels,
      selected: {_selectedFilter},
      onChanged: (s) {
        if (s.isNotEmpty) setState(() => _selectedFilter = s.first);
      },
    );
  }

  Widget _buildResults(BuildContext context, Color primaryColor) {
    final l10n = context.l10n!;
    final results = _results;

    // Determine visible sections based on filter.
    final showAll = _selectedFilter == 0;
    final showSongs = showAll || _selectedFilter == 1;
    final showArtists = showAll || _selectedFilter == 2;
    final showAlbums = showAll || _selectedFilter == 3;
    final showPlaylists = showAll || _selectedFilter == 4;

    // Top result card (All only): first artist if present else first song.
    Widget? topResult;
    if (showAll) {
      if (results.artists.isNotEmpty) {
        final a = results.artists.first;
        topResult = ArtistBar(
          artist: a,
          onTap: () {
            final id = a['ytid']?.toString() ?? a['title']?.toString() ?? '';
            if (id.isNotEmpty) {
              context.push(
                '${NavigationManager.searchPath}/artist/${Uri.encodeComponent(id)}',
                extra: a,
              );
            }
          },
        );
      } else if (results.songs.isNotEmpty) {
        final s = results.songs.first;
        topResult = SongBar(s, true, showMusicDuration: true);
      }
    }

    final limit = showAll ? _maxItemsPerSection : _maxItemsFull;

    return Column(
      key: const ValueKey('results'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (topResult != null) ...[
          TuneifySectionHeader(title: 'Top result'),
          topResult,
          const SizedBox(height: 8),
        ],
        if (showArtists) ...[
          if (results.artists.isEmpty && _loading.value)
            _skeletonRows(3)
          else if (results.artists.isNotEmpty)
            ..._section<Map<String, dynamic>>(
              title: l10n.artists,
              icon: FluentIcons.person_24_filled,
              color: primaryColor,
              items: results.artists,
              limit: showAll ? _maxArtists : _maxItemsFull,
              itemBuilder: (artist, index, borderRadius) {
                final artistId =
                    artist['ytid']?.toString() ??
                    artist['title']?.toString() ??
                    '';
                if (artistId.isEmpty) return const SizedBox.shrink();
                return ArtistBar(
                  key: listItemKey('search_artist', index, artist),
                  artist: artist,
                  borderRadius: borderRadius,
                  onTap: () => context.push(
                    '${NavigationManager.searchPath}/artist/${Uri.encodeComponent(artistId)}',
                    extra: artist,
                  ),
                );
              },
              onSeeAll: showAll
                  ? () => setState(() => _selectedFilter = 2)
                  : null,
            ),
        ],
        if (showSongs) ...[
          if (results.songs.isEmpty && _loading.value)
            _skeletonRows(4)
          else if (results.songs.isNotEmpty)
            ..._section<dynamic>(
              title: l10n.songs,
              icon: FluentIcons.music_note_1_24_filled,
              color: primaryColor,
              items: results.songs,
              limit: limit,
              itemBuilder: (song, index, borderRadius) => SongBar(
                song,
                true,
                key: listItemKey('search_song', index, song),
                showMusicDuration: true,
                borderRadius: borderRadius,
              ),
              onSeeAll: showAll
                  ? () => setState(() => _selectedFilter = 1)
                  : null,
            ),
        ],
        if (showAlbums) ...[
          if (results.albums.isEmpty && _loading.value)
            _skeletonRows(3)
          else if (results.albums.isNotEmpty)
            _buildAlbumShelf(
              results.albums,
              showAll,
              l10n.albums,
              primaryColor,
            ),
        ],
        if (showPlaylists) ...[
          if (results.playlists.isEmpty && _loading.value)
            _skeletonRows(3)
          else if (results.playlists.isNotEmpty)
            _buildPlaylistShelf(
              results.playlists,
              showAll,
              l10n.playlists,
              primaryColor,
            ),
        ],
        if (showAll && results.radios.isNotEmpty) ...[
          ..._section<RadioStation>(
            title: l10n.radioStations,
            icon: FluentIcons.speaker_2_24_filled,
            color: primaryColor,
            items: results.radios,
            padLast: true,
            itemBuilder: (station, index, _) => RadioStationCard(
              key: listItemKey('search_radio_station', index, station),
              station: station,
              onPressed: () => _playRadio(station),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAlbumShelf(
    List<dynamic> items,
    bool showAll,
    String title,
    Color color,
  ) {
    final list = items.take(10).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TuneifySectionHeader(title: title),
        SizedBox(
          height: 150,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: list.length,
            itemBuilder: (context, index) {
              final album = list[index] is Map
                  ? Map<String, dynamic>.from(list[index])
                  : <String, dynamic>{};
              final id = album['ytid']?.toString() ?? '';
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: GestureDetector(
                  onTap: () {
                    if (id.isNotEmpty) {
                      context.push('/home/album/${Uri.encodeComponent(id)}');
                    }
                  },
                  child: SizedBox(
                    width: 110,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(
                            imageUrl: album['image']?.toString() ?? '',
                            width: 110,
                            height: 110,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(
                              width: 110,
                              height: 110,
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHigh,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          album['title']?.toString() ?? '',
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
        if (showAll && items.length > 5)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() => _selectedFilter = 3),
              child: const Text('See all'),
            ),
          ),
      ],
    );
  }

  Widget _buildPlaylistShelf(
    List<dynamic> items,
    bool showAll,
    String title,
    Color color,
  ) {
    final list = items.take(10).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TuneifySectionHeader(title: title),
        SizedBox(
          height: 150,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: list.length,
            itemBuilder: (context, index) {
              final playlist = list[index] is Map
                  ? Map<String, dynamic>.from(list[index])
                  : <String, dynamic>{};
              final id = playlist['ytid']?.toString() ?? '';
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: GestureDetector(
                  onTap: () {
                    if (id.isNotEmpty) {
                      context.push('/home/playlist/${Uri.encodeComponent(id)}');
                    }
                  },
                  child: SizedBox(
                    width: 110,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(
                            imageUrl: playlist['image']?.toString() ?? '',
                            width: 110,
                            height: 110,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(
                              width: 110,
                              height: 110,
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHigh,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          playlist['title']?.toString() ?? '',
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
        if (showAll && items.length > 5)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() => _selectedFilter = 4),
              child: const Text('See all'),
            ),
          ),
      ],
    );
  }

  List<Widget> _section<T>({
    required String title,
    required IconData icon,
    required Color color,
    required List<T> items,
    required Widget Function(T item, int index, BorderRadius borderRadius)
    itemBuilder,
    int limit = _maxItemsPerSection,
    bool padLast = false,
    VoidCallback? onSeeAll,
  }) {
    if (items.isEmpty) return const [];

    final count = items.length > limit ? limit : items.length;
    final widgets = <Widget>[
      Row(
        children: [
          Expanded(child: SectionTitle(title, color, icon: icon)),
          if (onSeeAll != null && items.length > limit)
            TextButton(onPressed: onSeeAll, child: const Text('See all')),
        ],
      ),
      for (var i = 0; i < count; i++)
        Padding(
          padding: padLast && i == count - 1
              ? commonListViewBottomPadding
              : EdgeInsets.zero,
          child: itemBuilder(items[i], i, getItemBorderRadius(i, count)),
        ),
    ];
    return widgets;
  }

  Widget _skeletonRows(int count) {
    return Column(
      children: List.generate(
        count,
        (_) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          child: Row(
            children: [
              TuneifySkeleton(width: 52, height: 52, borderRadius: 8),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TuneifySkeleton(height: 14),
                    const SizedBox(height: 6),
                    TuneifySkeleton(width: 120, height: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _playRadio(RadioStation station) async {
    final success = await audioHandler.playRadioStream(
      id: station.id,
      name: station.name,
      streamUrl: station.streamUrl,
      image: station.image,
      genre: station.genre,
    );
    if (!success && mounted) {
      showToast(context, context.l10n!.failedPlayingRadio);
    }
  }
}
