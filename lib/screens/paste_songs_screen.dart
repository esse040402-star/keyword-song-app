import 'package:flutter/material.dart';

import '../data/preset_keywords.dart';
import '../data/song_store.dart';
import '../theme.dart';
import '../widgets/keyword_widgets.dart';

/// 붙여넣기 화면을 열고, 곡을 추가하면 몇 곡을 추가했는지 안내를 띄운다.
Future<void> openPasteSongsScreen(BuildContext context, SongStore store) async {
  final count = await Navigator.of(context).push<int>(
    MaterialPageRoute(builder: (_) => PasteSongsScreen(store: store)),
  );
  if (count != null && count > 0 && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$count곡을 추가했어요')));
  }
}

/// 여러 곡 붙여넣기: 곡 이름 여러 줄 → 미리보기 → 공통 키워드 → 한 번에 추가 (F10).
///
/// 한 줄 전체를 제목으로 본다. 이미 내 곡에 있는 제목은 체크를 꺼 둔 채로
/// 보여 주고, 원하면 체크해서 추가할 수 있다.
class PasteSongsScreen extends StatefulWidget {
  const PasteSongsScreen({super.key, required this.store});

  final SongStore store;

  @override
  State<PasteSongsScreen> createState() => _PasteSongsScreenState();
}

class _PasteSongsScreenState extends State<PasteSongsScreen> {
  final _pasteController = TextEditingController();
  final _customController = TextEditingController();
  final Set<String> _selectedKeywords = {};

  /// 사용자가 기본 체크 상태를 바꾼 제목 ([SongStore.keywordKey] 값 → 체크 여부).
  final Map<String, bool> _checkOverrides = {};
  List<String> _titles = [];
  bool _noKeyword = false;

  SongStore get _store => widget.store;

  @override
  void dispose() {
    _pasteController.dispose();
    _customController.dispose();
    super.dispose();
  }

  bool _isChecked(String title) =>
      _checkOverrides[SongStore.keywordKey(title)] ??
      !_store.hasSongTitled(title);

  List<String> get _checkedTitles => [
    for (final t in _titles)
      if (_isChecked(t)) t,
  ];

  void _submit() {
    final added = _store.addSongs(
      titles: _checkedTitles,
      selectedKeywords: _selectedKeywords,
      customKeywordInput: _customController.text,
    );
    if (added == null) {
      setState(() => _noKeyword = true);
      return;
    }
    Navigator.of(context).pop(added.length);
  }

  @override
  Widget build(BuildContext context) {
    final checkedCount = _checkedTitles.length;
    return Scaffold(
      appBar: AppBar(title: const Text('여러 곡 붙여넣기')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _label('곡 이름 (한 줄에 한 곡)'),
            TextField(
              key: const Key('paste-field'),
              controller: _pasteController,
              minLines: 5,
              maxLines: 10,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                hintText: '여기에 붙여넣으세요\n예:\n곡 A\n곡 B',
              ),
              onChanged: (text) =>
                  setState(() => _titles = SongStore.parsePastedTitles(text)),
            ),
            const SizedBox(height: 20),
            Text(
              '미리보기 ${_titles.length}곡',
              key: const Key('paste-preview-count'),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (_titles.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  '붙여넣은 곡이 여기에 보여요',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else
              for (final title in _titles)
                CheckboxListTile(
                  key: Key('paste-item-$title'),
                  contentPadding: EdgeInsets.zero,
                  value: _isChecked(title),
                  onChanged: (on) => setState(
                    () => _checkOverrides[SongStore.keywordKey(title)] =
                        on ?? false,
                  ),
                  title: Text(title),
                  subtitle: _store.hasSongTitled(title)
                      ? const Text(
                          '이미 내 곡에 있어요',
                          style: TextStyle(color: AppColors.custom),
                        )
                      : null,
                ),
            const SizedBox(height: 20),
            _label('모든 곡에 붙일 키워드 (나중에 곡마다 고칠 수 있어요)'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final k in presetKeywords) _chip(k, custom: false),
                for (final k in _store.customKeywords) _chip(k, custom: true),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('paste-custom-keyword-field'),
              controller: _customController,
              decoration: const InputDecoration(hintText: '직접 입력 (쉼표로 여러 개)'),
              onChanged: (_) {
                if (_noKeyword) setState(() => _noKeyword = false);
              },
            ),
            if (_noKeyword)
              const Padding(
                key: Key('paste-keyword-error'),
                padding: EdgeInsets.only(top: 8, left: 4),
                child: Text(
                  '키워드를 1개 이상 선택하거나 입력하세요',
                  style: TextStyle(color: AppColors.error, fontSize: 13),
                ),
              ),
            const SizedBox(height: 28),
            FilledButton(
              key: const Key('paste-add-button'),
              onPressed: checkedCount == 0 ? null : _submit,
              child: Text('$checkedCount곡 추가'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String keyword, {required bool custom}) => KeywordChoiceChip(
    keyword: keyword,
    custom: custom,
    selected: _selectedKeywords.contains(keyword),
    onSelected: (on) => setState(() {
      on ? _selectedKeywords.add(keyword) : _selectedKeywords.remove(keyword);
      _noKeyword = false;
    }),
  );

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
