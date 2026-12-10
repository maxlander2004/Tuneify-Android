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
 *
 *
 *     For more information about Musify, including how to contribute,
 *     please visit: https://github.com/gokadzev/Musify
 */

import 'package:audio_service/audio_service.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musify/main.dart';
import 'package:musify/models/position_data.dart';
import 'package:musify/screens/now_playing_page.dart';
import 'package:musify/theme/app_themes.dart';
import 'package:musify/widgets/marquee.dart';
import 'package:musify/widgets/song_artwork.dart';
import 'package:musify/widgets/tuneify/artwork_gradient.dart';
import 'package:musify/widgets/tuneify/tuneify_play_button.dart';
import 'package:rxdart/rxdart.dart';

typedef _PlayerSnapshot = ({PlaybackState playback, List<MediaItem> queue});

final Stream<_PlayerSnapshot> _snapshotStream = Rx.combineLatest2(
  audioHandler.playbackStateStream,
  audioHandler.queue.distinct(),
  (PlaybackState playback, List<MediaItem> queue) =>
      (playback: playback, queue: queue),
).asBroadcastStream();

final Stream<PositionData> _positionStream = audioHandler.positionDataStream
    .throttleTime(const Duration(milliseconds: 120), trailing: true)
    .asBroadcastStream();

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, this.embedded = false});

  final bool embedded;

  static const double playerHeight = 64;
  static const double _borderRadius = 12;
  static const double _artworkSize = 48;
  static const double _artworkRadius = 4;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      child: StreamBuilder<MediaItem?>(
        stream: audioHandler.mediaItem,
        builder: (context, mediaSnapshot) {
          final metadata = mediaSnapshot.data;
          if (metadata == null) return const SizedBox.shrink();

          return StreamBuilder<_PlayerSnapshot>(
            stream: _snapshotStream,
            builder: (context, snapshot) {
              final data = snapshot.data;
              if (data == null) return const SizedBox.shrink();

              final index = data.playback.queueIndex ?? 0;
              return _MiniPlayerBody(
                metadata: metadata,
                playbackState: data.playback,
                hasNext: index < data.queue.length - 1,
                embedded: embedded,
              );
            },
          );
        },
      ),
    );
  }
}

class _MiniPlayerBody extends StatefulWidget {
  const _MiniPlayerBody({
    required this.metadata,
    required this.playbackState,
    required this.hasNext,
    this.embedded = false,
  });

  final MediaItem metadata;
  final PlaybackState playbackState;
  final bool hasNext;
  final bool embedded;

  @override
  State<_MiniPlayerBody> createState() => _MiniPlayerBodyState();
}

class _MiniPlayerBodyState extends State<_MiniPlayerBody> {
  static const double _swipeUpVelocity = -300;
  static const double _swipeHorizontalVelocity = 300;

  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  void _openNowPlaying() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const NowPlayingPage(),
        reverseTransitionDuration: const Duration(milliseconds: 250),
        transitionsBuilder: (_, animation, _, child) => SlideTransition(
          position: animation.drive(
            Tween(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).chain(CurveTween(curve: Curves.easeInOut)),
          ),
          child: child,
        ),
      ),
    );
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    if ((details.primaryVelocity ?? 0) < _swipeUpVelocity) _openNowPlaying();
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    final v = details.primaryVelocity ?? 0;
    if (v < -_swipeHorizontalVelocity) {
      audioHandler.skipToNext();
    } else if (v > _swipeHorizontalVelocity) {
      audioHandler.skipToPrevious();
    }
  }

  @override
  Widget build(BuildContext context) {
    final metadata = widget.metadata;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: _openNowPlaying,
      onVerticalDragEnd: _onVerticalDragEnd,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeInOut,
        child: Container(
          height: MiniPlayer.playerHeight,
          decoration: BoxDecoration(
            color: widget.embedded ? Colors.transparent : tuneifyElevated,
            borderRadius: widget.embedded
                ? BorderRadius.zero
                : BorderRadius.circular(MiniPlayer._borderRadius),
          ),
          clipBehavior: Clip.antiAlias,
          child: ArtworkGradient(
            songId: metadata.id,
            color: tuneifyGreen,
            opacity: 0.25,
            child: Stack(
              children: [
                Row(
                  children: [
                    const SizedBox(width: 8),
                    _Artwork(metadata: metadata),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        switchInCurve: Curves.easeIn,
                        switchOutCurve: Curves.easeOut,
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.centerLeft,
                          children: [...previous, if (current != null) current],
                        ),
                        transitionBuilder: (child, animation) =>
                            FadeTransition(opacity: animation, child: child),
                        child: _Metadata(
                          key: ValueKey(metadata.id),
                          title: metadata.title,
                          artist: metadata.artist,
                        ),
                      ),
                    ),
                    _Controls(
                      playbackState: widget.playbackState,
                      fallbackDuration: metadata.duration,
                      hasNext: widget.hasNext,
                    ),
                    const SizedBox(width: 6),
                  ],
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: RepaintBoundary(
                    child: StreamBuilder<PositionData>(
                      stream: _positionStream,
                      builder: (context, snapshot) {
                        final data = snapshot.data;
                        final total =
                            (data?.duration ?? Duration.zero) > Duration.zero
                            ? data!.duration
                            : (metadata.duration ?? Duration.zero);
                        final progress = total > Duration.zero && data != null
                            ? (data.position.inMilliseconds /
                                      total.inMilliseconds)
                                  .clamp(0.0, 1.0)
                            : 0.0;
                        return LinearProgressIndicator(
                          value: progress,
                          minHeight: 2,
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            tuneifyGreen,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.metadata});

  final MediaItem metadata;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: 'now_playing_artwork',
      child: SongArtworkWidget(
        metadata: metadata,
        size: MiniPlayer._artworkSize,
        errorWidgetIconSize: 22,
        borderRadius: MiniPlayer._artworkRadius,
      ),
    );
  }
}

class _Metadata extends StatelessWidget {
  const _Metadata({required this.title, required this.artist, super.key});

  final String title;
  final String? artist;

  @override
  Widget build(BuildContext context) {
    final hasArtist = artist != null && artist!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MarqueeWidget(
            manualScrollEnabled: false,
            animationDuration: const Duration(seconds: 8),
            backDuration: const Duration(seconds: 2),
            pauseDuration: const Duration(seconds: 2),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: tuneifyText,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.1,
              ),
            ),
          ),
          if (hasArtist) ...[
            const SizedBox(height: 2),
            Text(
              artist!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: tuneifyTextSecondary, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.playbackState,
    required this.fallbackDuration,
    required this.hasNext,
  });

  final PlaybackState playbackState;
  final Duration? fallbackDuration;
  final bool hasNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PlayPauseButton(playbackState: playbackState),
        if (hasNext) ...[
          const SizedBox(width: 2),
          IconButton(
            onPressed: audioHandler.skipToNext,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            icon: const Icon(
              FluentIcons.next_24_filled,
              size: 20,
              color: tuneifyTextSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({required this.playbackState});

  static const double _size = 36;

  final PlaybackState playbackState;

  @override
  Widget build(BuildContext context) {
    final processingState = playbackState.processingState;
    final isPlaying = playbackState.playing;
    final isLoading =
        processingState == AudioProcessingState.loading ||
        processingState == AudioProcessingState.buffering;
    final isCompleted = processingState == AudioProcessingState.completed;

    if (isLoading) {
      return const SizedBox.square(
        dimension: _size,
        child: Center(
          child: SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(tuneifyText),
            ),
          ),
        ),
      );
    }

    if (isCompleted) {
      return SizedBox.square(
        dimension: _size,
        child: IconButton(
          onPressed: audioHandler.playAgain,
          icon: const Icon(
            FluentIcons.arrow_counterclockwise_24_filled,
            size: 20,
            color: tuneifyText,
          ),
        ),
      );
    }

    return TuneifyPlayButton(
      isPlaying: isPlaying,
      onPressed: isPlaying ? audioHandler.pause : audioHandler.play,
      size: _size,
    );
  }
}
