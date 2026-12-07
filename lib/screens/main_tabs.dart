import 'package:flutter/material.dart';

import '../data/song_store.dart';
import '../theme.dart';
import 'add_song_screen.dart';
import 'home_screen.dart';
import 'paste_songs_screen.dart';
import 'playlist_list_screen.dart';
import 'search_screen.dart';

/// 하단 탭(키워드·플레이리스트·검색)과 어느 탭에서나 쓰는 + 버튼.
///
/// + 버튼을 누르면 [곡 추가]·[여러 곡 붙여넣기]·[플레이리스트 만들기] 중 하나를 고른다. 지금
/// 보고 있는 탭에 맞는 항목이 위에 온다 (플레이리스트 탭만 플레이리스트 만들기가 위).
class MainTabs extends StatefulWidget {
  const MainTabs({super.key, required this.store});

  final SongStore store;

  @override
  State<MainTabs> createState() => _MainTabsState();
}

class _MainTabsState extends State<MainTabs> {
  static const _keywordTab = 0;
  static const _playlistTab = 1;

  int _tab = _keywordTab;

  Future<void> _openAddMenu() async {
    final addSong = ListTile(
      key: const Key('menu-add-song'),
      leading: const Icon(Icons.music_note_rounded),
      title: const Text('곡 추가'),
      onTap: () => Navigator.of(context).pop(_AddChoice.song),
    );
    final addPlaylist = ListTile(
      key: const Key('menu-add-playlist'),
      leading: const Icon(Icons.queue_music_rounded),
      title: const Text('플레이리스트 만들기'),
      onTap: () => Navigator.of(context).pop(_AddChoice.playlist),
    );
    final pasteSongs = ListTile(
      key: const Key('menu-paste-songs'),
      leading: const Icon(Icons.content_paste_rounded),
      title: const Text('여러 곡 붙여넣기'),
      onTap: () => Navigator.of(context).pop(_AddChoice.paste),
    );
    final choice = await showModalBottomSheet<_AddChoice>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _tab == _playlistTab
              ? [addPlaylist, addSong, pasteSongs]
              : [addSong, pasteSongs, addPlaylist],
        ),
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case _AddChoice.song:
        await openAddSongScreen(context, widget.store);
      case _AddChoice.paste:
        await openPasteSongsScreen(context, widget.store);
      case _AddChoice.playlist:
        final created = await showPlaylistNameDialog(context, widget.store);
        if (created && mounted) setState(() => _tab = _playlistTab);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HomeScreen(store: widget.store),
          PlaylistListScreen(store: widget.store),
          SearchScreen(store: widget.store),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('add-fab'),
        tooltip: '추가',
        onPressed: _openAddMenu,
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        backgroundColor: AppColors.surface,
        destinations: const [
          NavigationDestination(
            key: Key('tab-keywords'),
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder_rounded),
            label: '키워드',
          ),
          NavigationDestination(
            key: Key('tab-playlists'),
            icon: Icon(Icons.queue_music_outlined),
            selectedIcon: Icon(Icons.queue_music_rounded),
            label: '플레이리스트',
          ),
          NavigationDestination(
            key: Key('tab-search'),
            icon: Icon(Icons.search_rounded),
            label: '검색',
          ),
        ],
      ),
    );
  }
}

enum _AddChoice { song, paste, playlist }
