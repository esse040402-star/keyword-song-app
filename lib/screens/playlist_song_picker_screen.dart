import 'package:flutter/material.dart';

import '../data/song_store.dart';
import '../theme.dart';

/// 곡 넣기: 내 곡 전체를 체크 목록으로 보여 주고, 완료를 누르면 반영한다 (F5).
///
/// 이미 든 곡은 체크된 채로 시작한다. 체크를 풀면 플레이리스트에서 빠진다.
class PlaylistSongPickerScreen extends StatefulWidget {
  const PlaylistSongPickerScreen({
    super.key,
    required this.store,
    required this.playlistId,
  });

  final SongStore store;
  final int playlistId;

  @override
  State<PlaylistSongPickerScreen> createState() =>
      _PlaylistSongPickerScreenState();
}

class _PlaylistSongPickerScreenState extends State<PlaylistSongPickerScreen> {
  late final Set<int> _checked = {
    ...?widget.store.playlistById(widget.playlistId)?.songIds,
  };

  void _done() {
    widget.store.setPlaylistSongs(widget.playlistId, _checked);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final songs = widget.store.songs;
    return Scaffold(
      appBar: AppBar(title: const Text('곡 넣기')),
      body: SafeArea(
        child: songs.isEmpty
            ? const Center(
                child: Text(
                  '먼저 곡을 추가해 주세요',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      children: [
                        for (final song in songs)
                          CheckboxListTile(
                            key: Key('pick-${song.id}'),
                            value: _checked.contains(song.id),
                            onChanged: (on) => setState(() {
                              (on ?? false)
                                  ? _checked.add(song.id)
                                  : _checked.remove(song.id);
                            }),
                            title: Text(song.title),
                            subtitle: Text(
                              song.keywords.map((k) => '#$k').join(' '),
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: FilledButton(
                      key: const Key('picker-done'),
                      onPressed: _done,
                      child: Text('완료 (${_checked.length}곡)'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
