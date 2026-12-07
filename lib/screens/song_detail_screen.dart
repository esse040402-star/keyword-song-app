import 'package:flutter/material.dart';

import '../data/preset_keywords.dart';
import '../data/song_store.dart';
import '../models/song.dart';
import '../theme.dart';
import '../widgets/keyword_widgets.dart';

/// 곡 상세를 열고, 키워드를 저장하면 안내를 띄운다.
Future<void> openSongDetail(
  BuildContext context,
  SongStore store,
  int songId,
) async {
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => SongDetailScreen(store: store, songId: songId),
    ),
  );
  if ((saved ?? false) && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('키워드를 저장했어요')));
  }
}

/// 곡 상세: 저장한 곡의 키워드를 더하거나 빼고 (F3), 곡을 지운다 (F11).
///
/// 저장에 성공하면 `true`를 돌려주며 닫힌다. 키워드가 0개가 되면 저장하지 않고
/// 안내를 보인다.
class SongDetailScreen extends StatefulWidget {
  const SongDetailScreen({
    super.key,
    required this.store,
    required this.songId,
  });

  final SongStore store;
  final int songId;

  @override
  State<SongDetailScreen> createState() => _SongDetailScreenState();
}

class _SongDetailScreenState extends State<SongDetailScreen> {
  final _customController = TextEditingController();

  /// 선택된 키워드의 비교용 값([SongStore.keywordKey]).
  late final Set<String> _selectedKeys;
  bool _noKeyword = false;

  @override
  void initState() {
    super.initState();
    final song = widget.store.songById(widget.songId);
    _selectedKeys = {...?song?.keywords.map(SongStore.keywordKey)};
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  /// 칩으로 보여 줄 키워드: 미리 있는 키워드 → 이 곡의 키워드 → 다른 직접 키워드.
  ///
  /// 비교용 값이 같으면 먼저 나온 표기 하나만 남겨서, 이 곡에 붙은 표기가
  /// 다른 곡의 표기보다 우선한다.
  List<String> _chipKeywords(Song song) {
    final seen = <String>{};
    return [
      for (final k in [
        ...presetKeywords,
        ...song.keywords,
        ...widget.store.customKeywords,
      ])
        if (seen.add(SongStore.keywordKey(k))) k,
    ];
  }

  void _save(List<String> chipKeywords) {
    final saved = widget.store.updateKeywords(
      widget.songId,
      selectedKeywords: [
        for (final k in chipKeywords)
          if (_selectedKeys.contains(SongStore.keywordKey(k))) k,
      ],
      customKeywordInput: _customController.text,
    );
    if (!saved) {
      setState(() => _noKeyword = true);
      return;
    }
    Navigator.of(context).pop(true);
  }

  /// 확인을 받은 뒤 곡을 지우고 이전 화면으로 돌아간다 (F11).
  Future<void> _delete(Song song) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceHigh,
        title: Text("'${song.title}'을(를) 삭제할까요?"),
        content: const Text('삭제하면 되돌릴 수 없어요. 들어 있던 플레이리스트에서도 빠져요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          TextButton(
            key: const Key('confirm-delete-song'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('삭제', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    widget.store.deleteSong(song.id);
    messenger.showSnackBar(
      SnackBar(content: Text("'${song.title}'을(를) 삭제했어요")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final song = widget.store.songById(widget.songId);
    if (song == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: Text(
            '곡을 찾을 수 없어요',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final presetKeys = presetKeywords.map(SongStore.keywordKey).toSet();
    final chipKeywords = _chipKeywords(song);
    return Scaffold(
      appBar: AppBar(title: const Text('곡 상세')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(
              song.title,
              key: const Key('detail-title'),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (song.artist != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  song.artist!,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                  ),
                ),
              ),
            const SizedBox(height: 28),
            _label('키워드 (눌러서 더하거나 빼기)'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final k in chipKeywords)
                  KeywordChoiceChip(
                    keyword: k,
                    custom: !presetKeys.contains(SongStore.keywordKey(k)),
                    selected: _selectedKeys.contains(SongStore.keywordKey(k)),
                    onSelected: (on) => setState(() {
                      final key = SongStore.keywordKey(k);
                      on ? _selectedKeys.add(key) : _selectedKeys.remove(key);
                      _noKeyword = false;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _label('직접 입력 (쉼표로 여러 개)'),
            TextField(
              key: const Key('detail-custom-keyword-field'),
              controller: _customController,
              decoration: const InputDecoration(hintText: '예: 카페, 집중'),
              onChanged: (_) {
                if (_noKeyword) setState(() => _noKeyword = false);
              },
            ),
            if (_noKeyword)
              const Padding(
                key: Key('detail-keyword-error'),
                padding: EdgeInsets.only(top: 8, left: 4),
                child: Text(
                  '키워드를 1개 이상 선택하거나 입력하세요',
                  style: TextStyle(color: AppColors.error, fontSize: 13),
                ),
              ),
            const SizedBox(height: 28),
            FilledButton(
              key: const Key('save-keywords-button'),
              onPressed: () => _save(chipKeywords),
              child: const Text('저장'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('delete-song-button'),
              onPressed: () => _delete(song),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('곡 삭제'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 2),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
