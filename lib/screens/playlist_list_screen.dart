import 'package:flutter/material.dart';

import '../data/song_store.dart';
import '../models/playlist.dart';
import '../theme.dart';
import 'playlist_detail_screen.dart';

/// 플레이리스트 이름 입력 창을 띄운다 (만들기·이름 변경 공용).
///
/// [playlist]가 있으면 그 이름을 바꾸고, 없으면 새로 만든다. 저장하면 `true`.
/// 이름이 비었거나 다른 플레이리스트와 같으면 창을 닫지 않고 안내를 보인다.
Future<bool> showPlaylistNameDialog(
  BuildContext context,
  SongStore store, {
  Playlist? playlist,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _PlaylistNameDialog(store: store, playlist: playlist),
  );
  return saved ?? false;
}

/// 플레이리스트 이름 오류의 안내 문구.
String playlistNameErrorText(PlaylistNameError error) => switch (error) {
  PlaylistNameError.empty => '플레이리스트 이름을 입력하세요',
  PlaylistNameError.duplicate => '이미 있는 플레이리스트 이름이에요',
};

class _PlaylistNameDialog extends StatefulWidget {
  const _PlaylistNameDialog({required this.store, this.playlist});

  final SongStore store;
  final Playlist? playlist;

  @override
  State<_PlaylistNameDialog> createState() => _PlaylistNameDialogState();
}

class _PlaylistNameDialogState extends State<_PlaylistNameDialog> {
  late final _controller = TextEditingController(text: widget.playlist?.name);
  PlaylistNameError? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final playlist = widget.playlist;
    final error = playlist == null
        ? widget.store.createPlaylist(_controller.text)
        : widget.store.renamePlaylist(playlist.id, _controller.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return AlertDialog(
      backgroundColor: AppColors.surfaceHigh,
      title: Text(widget.playlist == null ? '플레이리스트 만들기' : '이름 변경'),
      content: TextField(
        key: const Key('playlist-name-field'),
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          hintText: '예: 공부용',
          errorText: error == null ? null : playlistNameErrorText(error),
        ),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('취소'),
        ),
        TextButton(
          key: const Key('playlist-name-confirm'),
          onPressed: _submit,
          child: Text(widget.playlist == null ? '만들기' : '저장'),
        ),
      ],
    );
  }
}

/// 플레이리스트 탭: 플레이리스트 목록과 곡 수 (F5).
class PlaylistListScreen extends StatelessWidget {
  const PlaylistListScreen({super.key, required this.store});

  final SongStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final playlists = store.playlists;
        return SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '플레이리스트 ${playlists.length}개',
                        key: const Key('playlist-summary'),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        '내 플레이리스트',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (playlists.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyPlaylists(
                    onCreate: () => showPlaylistNameDialog(context, store),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                  sliver: SliverList.separated(
                    itemCount: playlists.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _PlaylistTile(
                      playlist: playlists[i],
                      songCount: store.songsIn(playlists[i]).length,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PlaylistDetailScreen(
                            store: store,
                            playlistId: playlists[i].id,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _PlaylistTile extends StatelessWidget {
  const _PlaylistTile({
    required this.playlist,
    required this.songCount,
    required this.onTap,
  });

  final Playlist playlist;
  final int songCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('playlist-${playlist.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(
                Icons.queue_music_rounded,
                color: AppColors.accent,
                size: 28,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  playlist.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$songCount곡',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyPlaylists extends StatelessWidget {
  const _EmptyPlaylists({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.queue_music_rounded,
            size: 56,
            color: AppColors.accent,
          ),
          const SizedBox(height: 16),
          const Text(
            '플레이리스트를 만들어 보세요',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '곡을 묶어 두고, 그 안에서 키워드로 걸러 볼 수 있어요',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('create-first-playlist'),
            onPressed: onCreate,
            child: const Text('플레이리스트 만들기'),
          ),
        ],
      ),
    );
  }
}
