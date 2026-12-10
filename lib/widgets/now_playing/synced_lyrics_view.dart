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
import 'dart:io';
import 'dart:ui' as ui;

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musify/main.dart';
import 'package:musify/models/position_data.dart';
import 'package:musify/services/lyrics/lyrics_models.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Shows time-synced lyrics: the current line is highlighted and kept in view,
/// tapping a line seeks to it, and the timing can be nudged with +/- buttons
/// when a lyrics file is slightly early or late.
class SyncedLyricsView extends StatefulWidget {
  const SyncedLyricsView({super.key, required this.lyrics, this.artworkUrl});

  final Lyrics lyrics;
  final String? artworkUrl;

  @override
  State<SyncedLyricsView> createState() => _SyncedLyricsViewState();
}

class _SyncedLyricsViewState extends State<SyncedLyricsView> {
  static const Duration _offsetStep = Duration(milliseconds: 500);
  static const Duration _manualScrollPause = Duration(seconds: 3);
  static const Duration _scrollDuration = Duration(milliseconds: 350);

  StreamSubscription<PositionData>? _positionSubscription;
  List<GlobalKey> _lineKeys = const [];
  Duration _position = Duration.zero;
  Duration _offset = Duration.zero;
  int _activeIndex = -1;
  DateTime _autoScrollResumesAt = DateTime.fromMillisecondsSinceEpoch(0);

  final Set<int> _selected = <int>{};
  final GlobalKey _shareKey = GlobalKey();

  List<LyricLine> get _lines => widget.lyrics.synced ?? const <LyricLine>[];

  @override
  void initState() {
    super.initState();
    _prepareLines();
    _position = audioHandler.currentPositionData.position;
    _activeIndex = _computeActiveIndex();
    _positionSubscription = audioHandler.positionDataStream.listen((data) {
      _position = data.position;
      _refreshActiveLine();
    });
    _scheduleScrollToActive(animate: false);
  }

  @override
  void didUpdateWidget(SyncedLyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.lyrics, widget.lyrics)) {
      _prepareLines();
      _offset = Duration.zero;
      _selected.clear();
      _activeIndex = _computeActiveIndex();
      _scheduleScrollToActive(animate: false);
    }
  }

  @override
  void dispose() {
    unawaited(_positionSubscription?.cancel());
    super.dispose();
  }

  void _prepareLines() {
    _lineKeys = List<GlobalKey>.generate(_lines.length, (_) => GlobalKey());
  }

  int _computeActiveIndex() => widget.lyrics.lineIndexAt(_position + _offset);

  void _refreshActiveLine() {
    final index = _computeActiveIndex();
    if (index == _activeIndex || !mounted) return;
    setState(() => _activeIndex = index);
    _scheduleScrollToActive();
  }

  void _scheduleScrollToActive({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (DateTime.now().isBefore(_autoScrollResumesAt)) return;
      if (_activeIndex < 0 || _activeIndex >= _lineKeys.length) return;

      final lineContext = _lineKeys[_activeIndex].currentContext;
      if (lineContext == null) return;

      unawaited(
        Scrollable.ensureVisible(
          lineContext,
          alignment: 0.35,
          duration: animate ? _scrollDuration : Duration.zero,
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  void _changeOffset(Duration delta) {
    setState(() {
      _offset = delta == Duration.zero ? Duration.zero : _offset + delta;
      _activeIndex = _computeActiveIndex();
    });
    _autoScrollResumesAt = DateTime.fromMillisecondsSinceEpoch(0);
    _scheduleScrollToActive();
  }

  void _seekToLine(LyricLine line) {
    final target = line.start - _offset;
    unawaited(audioHandler.seek(target.isNegative ? Duration.zero : target));
    _autoScrollResumesAt = DateTime.fromMillisecondsSinceEpoch(0);
  }

  String get _offsetLabel {
    if (_offset == Duration.zero) return '0.0s';
    final seconds = _offset.inMilliseconds / 1000;
    return '${seconds > 0 ? '+' : ''}${seconds.toStringAsFixed(1)}s';
  }

  Future<void> _shareSelected() async {
    if (_selected.isEmpty) return;
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _shareKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final bytes = byteData?.buffer.asUint8List();
      if (bytes == null) return;

      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/lyric.png');
      await file.writeAsBytes(bytes);

      await SharePlus.instance.share(
        ShareParams(
          title: 'Tuneify',
          subject: 'Tuneify',
          text: 'Tuneify',
          files: [XFile(file.path, mimeType: 'image/png')],
        ),
      );
    } catch (e, st) {
      logger.log('Error sharing lyric', error: e, stackTrace: st);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textColor = colorScheme.onSecondaryContainer;
    final lines = _lines;
    final paused = DateTime.now().isBefore(_autoScrollResumesAt);

    return Stack(
      children: [
        Column(
          children: [
            Expanded(
              child: NotificationListener<ScrollStartNotification>(
                onNotification: (notification) {
                  if (notification.dragDetails != null) {
                    _autoScrollResumesAt = DateTime.now().add(
                      _manualScrollPause,
                    );
                    if (mounted) setState(() {});
                  }
                  return false;
                },
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final edgePadding = constraints.maxHeight * 0.35;
                    return SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        edgePadding,
                        20,
                        edgePadding,
                      ),
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        children: [
                          for (var i = 0; i < lines.length; i++)
                            _buildLine(i, lines[i], textColor, colorScheme),
                          Padding(
                            padding: const EdgeInsets.only(top: 24),
                            child: Text(
                              '© ${widget.lyrics.source}',
                              style: TextStyle(
                                fontSize: 12,
                                color: textColor.withValues(alpha: 0.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            _buildControls(textColor, colorScheme),
          ],
        ),
        // Sync pill
        if (paused)
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Center(
              child: ActionChip(
                avatar: const Icon(FluentIcons.arrow_sync_24_regular, size: 16),
                label: const Text('Sync'),
                onPressed: () {
                  _autoScrollResumesAt = DateTime.fromMillisecondsSinceEpoch(0);
                  _scheduleScrollToActive();
                  setState(() {});
                },
              ),
            ),
          ),
        // Share button
        if (_selected.isNotEmpty)
          Positioned(
            top: 8,
            right: 8,
            child: FloatingActionButton.small(
              onPressed: _shareSelected,
              child: const Icon(FluentIcons.share_24_regular),
            ),
          ),
        // Hidden share card
        Offstage(
          offstage: true,
          child: RepaintBoundary(
            key: _shareKey,
            child: Container(
              width: 320,
              padding: const EdgeInsets.all(16),
              color: colorScheme.surface,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.artworkUrl != null &&
                      widget.artworkUrl!.isNotEmpty)
                    Image.network(widget.artworkUrl!, height: 120),
                  const SizedBox(height: 8),
                  for (final i in _selected.toList()..sort())
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        lines[i].text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tuneify',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLine(
    int index,
    LyricLine line,
    Color baseColor,
    ColorScheme colorScheme,
  ) {
    final isActive = index == _activeIndex;
    final isPast = _activeIndex >= 0 && index < _activeIndex;
    final isSelected = _selected.contains(index);
    final textColor = isActive
        ? colorScheme.onSecondaryContainer
        : isPast
        ? baseColor.withValues(alpha: 0.35)
        : baseColor.withValues(alpha: 0.65);

    return GestureDetector(
      key: _lineKeys[index],
      behavior: HitTestBehavior.opaque,
      onTap: () => _seekToLine(line),
      onLongPress: () {
        setState(() {
          if (_selected.contains(index)) {
            _selected.remove(index);
          } else if (_selected.length < 4) {
            _selected.add(index);
          }
        });
      },
      child: Container(
        color: isSelected
            ? colorScheme.primary.withValues(alpha: 0.15)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: TextStyle(
            fontSize: isActive ? 26 : 22,
            height: 1.4,
            fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
            color: textColor,
          ),
          textAlign: TextAlign.center,
          child: AnimatedScale(
            scale: isActive ? 1.03 : 1.0,
            duration: const Duration(milliseconds: 200),
            child: Text(line.text.isEmpty ? '♪' : line.text),
          ),
        ),
      ),
    );
  }

  Widget _buildControls(Color color, ColorScheme colorScheme) {
    final dimmed = color.withValues(alpha: 0.6);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PopupMenuButton<int>(
            icon: Icon(FluentIcons.options_24_regular, size: 18, color: dimmed),
            itemBuilder: (_) => [
              PopupMenuItem<int>(
                value: 0,
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(FluentIcons.subtract_24_regular),
                      onPressed: () => _changeOffset(-_offsetStep),
                    ),
                    GestureDetector(
                      onTap: () => _changeOffset(Duration.zero),
                      child: Text(_offsetLabel),
                    ),
                    IconButton(
                      icon: const Icon(FluentIcons.add_24_regular),
                      onPressed: () => _changeOffset(_offsetStep),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
