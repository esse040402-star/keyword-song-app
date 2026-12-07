import 'package:flutter/material.dart';

import '../data/preset_keywords.dart';
import '../data/song_store.dart';
import '../models/builtin_song.dart';
import '../theme.dart';
import '../widgets/keyword_widgets.dart';
import 'folder_screen.dart';
import 'song_detail_screen.dart';

/// 검색 탭: 키워드를 여러 개 골라 내 곡을 찾고, 내장 목록에서 추천받는다 (F7·F8).
///
/// 칩을 누를 때마다 결과가 바로 바뀐다. 키워드를 2개 이상 고르면 모두 일치와
/// 일부 일치로 나눠 보여 준다.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.store});

  final SongStore store;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  /// 고른 키워드. 고른 순서를 지킨다 ("새벽·운동 일치" 표시 순서).
  final List<String> _selected = [];

  SongStore get _store => widget.store;

  bool _isSelected(String keyword) => _selected.any(
    (k) => SongStore.keywordKey(k) == SongStore.keywordKey(keyword),
  );

  void _toggle(String keyword, bool on) => setState(() {
    _selected.removeWhere(
      (k) => SongStore.keywordKey(k) == SongStore.keywordKey(keyword),
    );
    if (on) _selected.add(keyword);
  });

  void _addRecommended(BuiltinSong song) {
    final result = _store.addFromBuiltin(song);
    if (!result.ok) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("'${song.title}'을(를) 내 곡에 추가했어요")));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final presetKeys = presetKeywords.map(SongStore.keywordKey).toSet();
        final chips = [...presetKeywords, ..._store.customKeywords];
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
            children: [
              const Text(
                '키워드로 찾기',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '여러 개를 고르면 모두 일치와 일부 일치로 나눠 보여 줘요',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final k in chips)
                    KeywordChoiceChip(
                      keyword: k,
                      custom: !presetKeys.contains(SongStore.keywordKey(k)),
                      selected: _isSelected(k),
                      onSelected: (on) => _toggle(k, on),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              if (_selected.isEmpty)
                const _Message('키워드를 골라 보세요', key: Key('search-hint'))
              else ...[
                ..._mySongs(),
                ..._recommendations(),
              ],
            ],
          ),
        );
      },
    );
  }

  List<Widget> _mySongs() {
    final result = _store.search(_selected);
    if (result.isEmpty) {
      return [const _Message('해당 키워드의 곡이 없어요', key: Key('search-no-result'))];
    }
    if (_selected.length == 1) {
      return [
        _Section(
          key: const Key('section-all'),
          title: '내 곡 ${result.allMatch.length}곡',
          children: [for (final s in result.allMatch) _songCard(s.id)],
        ),
      ];
    }
    return [
      _Section(
        key: const Key('section-all'),
        title: '모두 일치 ${result.allMatch.length}곡',
        children: result.allMatch.isEmpty
            ? [const _Message('모두 일치하는 곡이 없어요')]
            : [for (final s in result.allMatch) _songCard(s.id)],
      ),
      if (result.partial.isNotEmpty)
        _Section(
          key: const Key('section-partial'),
          title: '일부 일치 ${result.partial.length}곡',
          children: [
            for (final p in result.partial)
              _songCard(p.song.id, note: _matchNote(p.matchedKeywords)),
          ],
        ),
    ];
  }

  /// "새벽만 일치", "새벽·운동 일치".
  static String _matchNote(List<String> matched) =>
      matched.length == 1 ? '${matched.single}만 일치' : '${matched.join('·')} 일치';

  Widget _songCard(int songId, {String? note}) {
    final song = _store.songById(songId)!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SongCard(
        song: song,
        store: _store,
        onTap: () => openSongDetail(context, _store, songId),
        trailing: note == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  note,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
      ),
    );
  }

  List<Widget> _recommendations() {
    final songs = _store.recommend(_selected);
    if (songs.isEmpty) return [];
    return [
      const SizedBox(height: 8),
      _Section(
        key: const Key('section-recommend'),
        title: '추천 곡 ${songs.length}곡',
        subtitle: '앱에 들어 있는 곡 중 같은 키워드의 곡이에요',
        children: [
          for (final s in songs)
            _RecommendCard(song: s, onAdd: () => _addRecommended(s)),
        ],
      ),
    ];
  }
}

class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                subtitle!,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _RecommendCard extends StatelessWidget {
  const _RecommendCard({required this.song, required this.onAdd});

  final BuiltinSong song;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key('recommend-${song.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song.title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  song.artist,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final k in song.keywords) KeywordTag(k)],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(
            key: Key('recommend-add-${song.id}'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: onAdd,
            child: const Text('내 곡에 추가'),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.textSecondary),
      ),
    );
  }
}
