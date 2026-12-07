import 'package:flutter/material.dart';

import '../data/preset_keywords.dart';
import '../data/song_store.dart';
import '../models/playlist.dart';
import '../theme.dart';
import '../widgets/keyword_widgets.dart';
import 'folder_screen.dart';
import 'playlist_list_screen.dart';
import 'playlist_song_picker_screen.dart';
import 'song_detail_screen.dart';

/// 플레이리스트 상세: 곡 목록, 상단 키워드 칩으로 걸러 보기 (F5·F6).
///
/// 칩은 한 번에 하나만 고른다. 고른 칩을 다시 누르면 전체 곡으로 돌아간다 (AC11).
class PlaylistDetailScreen extends StatefulWidget {
  const PlaylistDetailScreen({
    super.key,
    required this.store,
    required this.playlistId,
  });

  final SongStore store;
  final int playlistId;

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

enum _MenuAction { rename, delete }

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  /// 고른 키워드의 비교용 값([SongStore.keywordKey]). 없으면 전체 보기.
  String? _filterKey;

  SongStore get _store => widget.store;

  Future<void> _openPicker() => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => PlaylistSongPickerScreen(
        store: _store,
        playlistId: widget.playlistId,
      ),
    ),
  );

  Future<void> _onMenu(_MenuAction action, Playlist playlist) async {
    switch (action) {
      case _MenuAction.rename:
        await showPlaylistNameDialog(context, _store, playlist: playlist);
      case _MenuAction.delete:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: AppColors.surfaceHigh,
            title: Text("'${playlist.name}'을(를) 삭제할까요?"),
            content: const Text('플레이리스트만 지워지고, 곡은 그대로 남아요.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('취소'),
              ),
              TextButton(
                key: const Key('confirm-delete-playlist'),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text(
                  '삭제',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
        );
        if ((confirmed ?? false) && mounted) {
          final messenger = ScaffoldMessenger.of(context);
          Navigator.of(context).pop();
          _store.deletePlaylist(playlist.id);
          messenger.showSnackBar(
            const SnackBar(content: Text('플레이리스트를 삭제했어요')),
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final playlist = _store.playlistById(widget.playlistId);
        if (playlist == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(
              child: Text(
                '플레이리스트를 찾을 수 없어요',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          );
        }

        final allSongs = _store.songsIn(playlist);
        final keywords = _store.keywordsIn(playlist);
        // 곡 키워드를 고쳐서 고른 칩이 사라졌으면 전체 보기로 돌아간다.
        final filterKey =
            keywords.any((k) => SongStore.keywordKey(k) == _filterKey)
            ? _filterKey
            : null;
        final songs = filterKey == null
            ? allSongs
            : [
                for (final song in allSongs)
                  if (song.keywords.any(
                    (k) => SongStore.keywordKey(k) == filterKey,
                  ))
                    song,
              ];
        final presetKeys = presetKeywords.map(SongStore.keywordKey).toSet();

        return Scaffold(
          appBar: AppBar(
            title: Text(playlist.name),
            actions: [
              PopupMenuButton<_MenuAction>(
                key: const Key('playlist-menu'),
                onSelected: (action) => _onMenu(action, playlist),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    key: Key('menu-rename-playlist'),
                    value: _MenuAction.rename,
                    child: Text('이름 변경'),
                  ),
                  PopupMenuItem(
                    key: Key('menu-delete-playlist'),
                    value: _MenuAction.delete,
                    child: Text('삭제'),
                  ),
                ],
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        filterKey == null
                            ? '${allSongs.length}곡'
                            : '${songs.length}곡 / 전체 ${allSongs.length}곡',
                        key: const Key('playlist-count'),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      key: const Key('open-song-picker'),
                      onPressed: _openPicker,
                      icon: const Icon(Icons.playlist_add_rounded),
                      label: const Text('곡 넣기'),
                    ),
                  ],
                ),
                if (keywords.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final k in keywords)
                        KeywordChoiceChip(
                          keyword: k,
                          custom: !presetKeys.contains(SongStore.keywordKey(k)),
                          selected: SongStore.keywordKey(k) == filterKey,
                          onSelected: (on) => setState(
                            () => _filterKey = on
                                ? SongStore.keywordKey(k)
                                : null,
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                if (allSongs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: Text(
                      "아직 곡이 없어요. '곡 넣기'로 곡을 넣어 보세요",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                else
                  for (final song in songs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SongCard(
                        song: song,
                        store: _store,
                        onTap: () => openSongDetail(context, _store, song.id),
                        trailing: IconButton(
                          key: Key('remove-${song.id}'),
                          tooltip: '플레이리스트에서 빼기',
                          icon: const Icon(
                            Icons.remove_circle_outline_rounded,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () => _store.removeSongFromPlaylist(
                            playlist.id,
                            song.id,
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}
