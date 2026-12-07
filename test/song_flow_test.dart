// 11주차 확인 사례: PRD 수용 기준(AC) 중 이번 행동(곡 추가·키워드 폴더·기기 저장)에 해당하는 것.
// 각 테스트 이름 앞의 ACn은 PRD의 수용 기준 번호다.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyword_song_app/data/song_store.dart';
import 'package:keyword_song_app/main.dart';
import 'package:keyword_song_app/models/builtin_song.dart';
import 'package:keyword_song_app/screens/search_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SongStore> newStore([
  Map<String, Object> initial = const {},
  List<BuiltinSong> builtinSongs = const [],
]) async {
  SharedPreferences.setMockInitialValues(initial);
  return SongStore.load(builtinSongs: builtinSongs);
}

/// 검색 탭을 열고 [keywords] 칩을 차례로 누른다.
Future<void> searchFor(WidgetTester tester, List<String> keywords) async {
  await tester.tap(find.byKey(const Key('tab-search')));
  await tester.pumpAndSettle();
  for (final k in keywords) {
    await tester.tap(find.widgetWithText(FilterChip, k));
    await tester.pumpAndSettle();
  }
}

/// 검색 탭 목록을 [target]이 보일 때까지 내린다.
Future<void> scrollSearchTo(WidgetTester tester, Finder target) =>
    tester.scrollUntilVisible(
      target,
      200,
      scrollable: find
          .descendant(
            of: find.byType(SearchScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );

Finder inSection(String sectionKey, Finder matching) =>
    find.descendant(of: find.byKey(Key(sectionKey)), matching: matching);

void addSongs(SongStore store, List<(String, List<String>)> songs) {
  for (final (title, keywords) in songs) {
    final r = store.addSong(title: title, selectedKeywords: keywords);
    expect(r.ok, isTrue, reason: '준비용 곡 추가 실패: $title');
  }
}

Future<void> pumpApp(WidgetTester tester, SongStore store) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(KeywordPlaylistApp(store: store));
  await tester.pumpAndSettle();
}

/// + 버튼을 누르고 선택 창에서 [itemKey] 항목(곡 추가 / 플레이리스트 만들기)을 고른다.
Future<void> openAddMenu(WidgetTester tester, String itemKey) async {
  await tester.tap(find.byKey(const Key('add-fab')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(itemKey)));
  await tester.pumpAndSettle();
}

/// 플레이리스트 이름 창에 [name]을 넣고 확인을 누른다.
Future<void> submitPlaylistName(WidgetTester tester, String name) async {
  await tester.enterText(find.byKey(const Key('playlist-name-field')), name);
  await tester.tap(find.byKey(const Key('playlist-name-confirm')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('AC1 곡 0개 → 제목+선택 키워드+직접 키워드로 추가하면 곡 1개·키워드 2개', (tester) async {
    final store = await newStore();
    await pumpApp(tester, store);

    await tester.tap(find.byKey(const Key('add-first-song')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('title-field')), '곡 A');
    await tester.tap(find.widgetWithText(FilterChip, '새벽'));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('custom-keyword-field')), '드라이브');
    await tester.tap(find.byKey(const Key('add-button')));
    await tester.pumpAndSettle();

    expect(store.songs.length, 1);
    expect(store.songs.single.keywords, ['새벽', '드라이브']);
    expect(find.text('내 곡 1곡 · 키워드 2개'), findsOneWidget);
    expect(find.byKey(const Key('folder-새벽')), findsOneWidget);
    expect(find.byKey(const Key('folder-드라이브')), findsOneWidget);
  });

  testWidgets('AC2 제목이 공백뿐이면 안내를 보이고 곡 수는 그대로', (tester) async {
    final store = await newStore();
    addSongs(store, [('곡 1', ['새벽']), ('곡 2', ['운동'])]);
    await pumpApp(tester, store);

    await openAddMenu(tester, 'menu-add-song');
    await tester.enterText(find.byKey(const Key('title-field')), '   ');
    await tester.tap(find.widgetWithText(FilterChip, '공부'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('add-button')));
    await tester.pumpAndSettle();

    expect(find.text('곡 제목을 입력하세요'), findsOneWidget);
    expect(store.songs.length, 2);
  });

  testWidgets('AC3 키워드가 없으면 안내를 보이고 곡 수는 그대로', (tester) async {
    final store = await newStore();
    addSongs(store, [('곡 1', ['새벽']), ('곡 2', ['운동'])]);
    await pumpApp(tester, store);

    await openAddMenu(tester, 'menu-add-song');
    await tester.enterText(find.byKey(const Key('title-field')), '곡 3');
    await tester.tap(find.byKey(const Key('add-button')));
    await tester.pumpAndSettle();

    expect(find.text('키워드를 1개 이상 선택하거나 입력하세요'), findsOneWidget);
    expect(store.songs.length, 2);
  });

  test("AC4 직접 입력 ' 새벽 , 새벽,카페' → 키워드 '새벽','카페' 2개", () {
    expect(SongStore.parseKeywords(const [], ' 새벽 , 새벽,카페'), ['새벽', '카페']);
  });

  test('AC4 보충: 선택한 키워드와 직접 입력이 겹치거나 영문 대소문자만 달라도 한 번만', () {
    expect(SongStore.parseKeywords(['새벽'], '새벽, Cafe, cafe,  '), ['새벽', 'Cafe']);
  });

  testWidgets("AC5 직접 만든 '카페'가 새 곡 추가 화면의 선택 목록에 보임", (tester) async {
    final store = await newStore();
    store.addSong(title: '곡 A', customKeywordInput: '카페');
    await pumpApp(tester, store);

    await openAddMenu(tester, 'menu-add-song');

    expect(find.widgetWithText(FilterChip, '카페'), findsOneWidget);
  });

  testWidgets("AC7 '새벽' 곡 3개·'운동' 곡 1개 → 폴더 새벽(3), 운동(1), 새벽을 열면 3곡", (tester) async {
    final store = await newStore();
    addSongs(store, [
      ('곡 1', ['새벽']),
      ('곡 2', ['새벽']),
      ('곡 3', ['새벽']),
      ('곡 4', ['운동']),
    ]);
    await pumpApp(tester, store);

    expect(find.descendant(of: find.byKey(const Key('folder-새벽')), matching: find.text('3곡')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('folder-운동')), matching: find.text('1곡')), findsOneWidget);

    await tester.tap(find.byKey(const Key('folder-새벽')));
    await tester.pumpAndSettle();

    expect(find.text('#새벽 · 3곡'), findsOneWidget);
    expect(find.text('곡 1'), findsOneWidget);
    expect(find.text('곡 3'), findsOneWidget);
    expect(find.text('곡 4'), findsNothing);
  });

  testWidgets('AC8 곡 0개로 시작하면 "곡을 추가해 보세요" 안내', (tester) async {
    final store = await newStore();
    await pumpApp(tester, store);

    expect(find.text('곡을 추가해 보세요'), findsOneWidget);
    expect(find.text('내 곡 0곡 · 키워드 0개'), findsOneWidget);
  });

  test('AC16 곡을 저장한 뒤 앱을 다시 시작해도(저장소에서 다시 읽어도) 곡과 키워드가 그대로', () async {
    final store = await newStore();
    store.addSong(
      title: '곡 A',
      artist: '가수 X',
      selectedKeywords: ['새벽'],
      customKeywordInput: '드라이브',
    );
    await store.saved;

    final reopened = await SongStore.load();
    expect(reopened.songs.length, 1);
    expect(reopened.songs.single.title, '곡 A');
    expect(reopened.songs.single.artist, '가수 X');
    expect(reopened.songs.single.keywords, ['새벽', '드라이브']);
  });

  testWidgets("AC6 '새벽' 곡 3개 → 그중 1곡에서 '새벽'을 빼면 메인 '새벽' 폴더 3곡 → 2곡", (tester) async {
    final store = await newStore();
    addSongs(store, [
      ('곡 1', ['새벽', '운동']),
      ('곡 2', ['새벽']),
      ('곡 3', ['새벽']),
    ]);
    await pumpApp(tester, store);
    expect(find.descendant(of: find.byKey(const Key('folder-새벽')), matching: find.text('3곡')), findsOneWidget);

    await tester.tap(find.byKey(const Key('folder-새벽')));
    await tester.pumpAndSettle();
    final song1 = store.songs.firstWhere((s) => s.title == '곡 1');
    await tester.tap(find.byKey(Key('song-${song1.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, '새벽'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('save-keywords-button')));
    await tester.pumpAndSettle();

    expect(find.text('#새벽 · 2곡'), findsOneWidget);
    expect(find.text('키워드를 저장했어요'), findsOneWidget);
    expect(store.songById(song1.id)!.keywords, ['운동']);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('folder-새벽')), matching: find.text('2곡')), findsOneWidget);
  });

  testWidgets('F3 키워드를 전부 빼고 저장하면 안내를 보이고 키워드는 그대로', (tester) async {
    final store = await newStore();
    addSongs(store, [('곡 1', ['새벽'])]);
    await pumpApp(tester, store);

    await tester.tap(find.byKey(const Key('folder-새벽')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('song-${store.songs.single.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, '새벽'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('save-keywords-button')));
    await tester.pumpAndSettle();

    expect(find.text('키워드를 1개 이상 선택하거나 입력하세요'), findsOneWidget);
    expect(find.byKey(const Key('save-keywords-button')), findsOneWidget);
    expect(store.songs.single.keywords, ['새벽']);
  });

  test('F3·F9 키워드를 고친 뒤 다시 읽어도(재시작) 고친 키워드가 그대로', () async {
    final store = await newStore();
    addSongs(store, [('곡 1', ['새벽'])]);
    final id = store.songs.single.id;

    final ok = store.updateKeywords(id, selectedKeywords: ['운동'], customKeywordInput: ' 카페 , 운동');
    expect(ok, isTrue);
    await store.saved;

    final reopened = await SongStore.load();
    expect(reopened.songs.single.keywords, ['운동', '카페']);
  });

  testWidgets('+ 버튼 선택 창: 키워드 탭에서는 곡 추가가 위, 플레이리스트 탭에서는 플레이리스트 만들기가 위', (tester) async {
    final store = await newStore();
    await pumpApp(tester, store);

    double top(String key) => tester.getTopLeft(find.byKey(Key(key))).dy;

    await tester.tap(find.byKey(const Key('add-fab')));
    await tester.pumpAndSettle();
    expect(top('menu-add-song'), lessThan(top('menu-add-playlist')));
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('tab-playlists')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-fab')));
    await tester.pumpAndSettle();
    expect(top('menu-add-playlist'), lessThan(top('menu-add-song')));
  });

  testWidgets("AC9 '공부용' 플레이리스트를 만들고 곡 2개를 넣으면 목록에 '공부용' 2곡", (tester) async {
    final store = await newStore();
    addSongs(store, [('곡 1', ['새벽']), ('곡 2', ['운동']), ('곡 3', ['공부'])]);
    await pumpApp(tester, store);

    await openAddMenu(tester, 'menu-add-playlist');
    await submitPlaylistName(tester, '공부용');
    expect(store.playlists.single.name, '공부용');
    expect(find.text('플레이리스트 1개'), findsOneWidget);

    final playlist = store.playlists.single;
    await tester.tap(find.byKey(Key('playlist-${playlist.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-song-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('pick-${store.songs[0].id}')));
    await tester.tap(find.byKey(Key('pick-${store.songs[1].id}')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('picker-done')));
    await tester.pumpAndSettle();
    expect(find.text('2곡'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    final tile = find.byKey(Key('playlist-${playlist.id}'));
    expect(find.descendant(of: tile, matching: find.text('공부용')), findsOneWidget);
    expect(find.descendant(of: tile, matching: find.text('2곡')), findsOneWidget);
  });

  testWidgets('AC10 플레이리스트 이름에 공백만 넣으면 안내를 보이고 플레이리스트 수는 그대로', (tester) async {
    final store = await newStore();
    await pumpApp(tester, store);

    await openAddMenu(tester, 'menu-add-playlist');
    await submitPlaylistName(tester, '   ');

    expect(find.text('플레이리스트 이름을 입력하세요'), findsOneWidget);
    expect(store.playlists, isEmpty);
  });

  testWidgets('같은 이름 금지: 앞뒤 공백·영문 대소문자만 다른 이름도 막고 안내', (tester) async {
    final store = await newStore();
    expect(store.createPlaylist('Study'), isNull);
    await pumpApp(tester, store);

    await openAddMenu(tester, 'menu-add-playlist');
    await submitPlaylistName(tester, ' study ');

    expect(find.text('이미 있는 플레이리스트 이름이에요'), findsOneWidget);
    expect(store.playlists.length, 1);
  });

  test('이름 변경: 자기 이름 그대로는 허용, 다른 플레이리스트 이름이나 공백은 거절', () async {
    final store = await newStore();
    store.createPlaylist('공부용');
    store.createPlaylist('운동용');
    final study = store.playlists.first;

    expect(store.renamePlaylist(study.id, ' 공부용 '), isNull);
    expect(store.renamePlaylist(study.id, '운동용'), PlaylistNameError.duplicate);
    expect(store.renamePlaylist(study.id, '  '), PlaylistNameError.empty);
    expect(store.renamePlaylist(study.id, '집중용'), isNull);
    expect(store.playlists.map((p) => p.name), ['집중용', '운동용']);
  });

  testWidgets("AC11 '새벽' 곡 2개·'운동' 곡 1개 → '새벽' 칩을 누르면 2곡, 다시 누르면 3곡", (tester) async {
    final store = await newStore();
    addSongs(store, [('곡 1', ['새벽']), ('곡 2', ['새벽']), ('곡 3', ['운동'])]);
    store.createPlaylist('공부용');
    final playlist = store.playlists.single;
    store.setPlaylistSongs(playlist.id, {for (final s in store.songs) s.id});
    await pumpApp(tester, store);

    await tester.tap(find.byKey(const Key('tab-playlists')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('playlist-${playlist.id}')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilterChip, '새벽'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, '운동'), findsOneWidget);
    expect(find.text('곡 3'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, '새벽'));
    await tester.pumpAndSettle();
    expect(find.text('곡 1'), findsOneWidget);
    expect(find.text('곡 2'), findsOneWidget);
    expect(find.text('곡 3'), findsNothing);

    await tester.tap(find.widgetWithText(FilterChip, '새벽'));
    await tester.pumpAndSettle();
    expect(find.text('곡 3'), findsOneWidget);
    expect(find.text('3곡'), findsOneWidget);
  });

  testWidgets('F5 플레이리스트에서 곡을 빼면 그 플레이리스트에서만 빠지고 곡은 남음', (tester) async {
    final store = await newStore();
    addSongs(store, [('곡 1', ['새벽']), ('곡 2', ['운동'])]);
    store.createPlaylist('공부용');
    final playlist = store.playlists.single;
    store.setPlaylistSongs(playlist.id, {for (final s in store.songs) s.id});
    await pumpApp(tester, store);

    await tester.tap(find.byKey(const Key('tab-playlists')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('playlist-${playlist.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('remove-${store.songs.first.id}')));
    await tester.pumpAndSettle();

    expect(find.text('곡 1'), findsNothing);
    expect(store.playlistById(playlist.id)!.songIds, [store.songs[1].id]);
    expect(store.songs.length, 2);
  });

  testWidgets('F5 플레이리스트 삭제: 확인 후 목록에서 사라지고 곡은 그대로', (tester) async {
    final store = await newStore();
    addSongs(store, [('곡 1', ['새벽'])]);
    store.createPlaylist('공부용');
    final playlist = store.playlists.single;
    await pumpApp(tester, store);

    await tester.tap(find.byKey(const Key('tab-playlists')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('playlist-${playlist.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('playlist-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-delete-playlist')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete-playlist')));
    await tester.pumpAndSettle();

    expect(store.playlists, isEmpty);
    expect(find.text('플레이리스트를 만들어 보세요'), findsOneWidget);
    expect(store.songs.length, 1);
  });

  test('AC16 곡 3개·플레이리스트 1개를 저장한 뒤 다시 읽어도 곡·키워드·플레이리스트가 그대로', () async {
    final store = await newStore();
    addSongs(store, [('곡 1', ['새벽']), ('곡 2', ['운동']), ('곡 3', ['공부', '새벽'])]);
    store.createPlaylist('공부용');
    final playlist = store.playlists.single;
    store.setPlaylistSongs(playlist.id, {store.songs[0].id, store.songs[2].id});
    await store.saved;

    final reopened = await SongStore.load();
    expect(reopened.songs.length, 3);
    expect(reopened.songs[2].keywords, ['공부', '새벽']);
    expect(reopened.playlists.single.name, '공부용');
    expect(reopened.songsIn(reopened.playlists.single).map((s) => s.title), ['곡 1', '곡 3']);
  });

  test('저장 안정성: 플레이리스트 데이터만 망가져 있으면 곡은 살리고 플레이리스트는 빈 상태', () async {
    final first = await newStore();
    addSongs(first, [('곡 1', ['새벽'])]);
    await first.saved;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(SongStore.playlistStorageKey, '이건 JSON이 아님');

    final reopened = await SongStore.load();
    expect(reopened.songs.single.title, '곡 1');
    expect(reopened.playlists, isEmpty);
    expect(reopened.loadError, contains('플레이리스트'));
  });

  testWidgets("AC12 '새벽+드라이브' 곡 1개·'새벽'만 곡 2개 → 모두 일치 1곡, 일부 일치 2곡('새벽만 일치')", (tester) async {
    final store = await newStore();
    addSongs(store, [
      ('곡 1', ['새벽', '드라이브']),
      ('곡 2', ['새벽']),
      ('곡 3', ['새벽']),
      ('곡 4', ['운동']),
    ]);
    await pumpApp(tester, store);

    await searchFor(tester, ['새벽', '드라이브']);

    expect(inSection('section-all', find.text('모두 일치 1곡')), findsOneWidget);
    expect(inSection('section-all', find.text('곡 1')), findsOneWidget);
    expect(inSection('section-partial', find.text('일부 일치 2곡')), findsOneWidget);
    expect(inSection('section-partial', find.text('곡 2')), findsOneWidget);
    expect(inSection('section-partial', find.text('곡 3')), findsOneWidget);
    expect(inSection('section-partial', find.text('새벽만 일치')), findsNWidgets(2));
    expect(find.text('곡 4'), findsNothing);
  });

  testWidgets('AC13 모두 일치 0곡·일부 일치 2곡 → 안내와 일부 일치 / 아무 곡도 없으면 "해당 키워드의 곡이 없어요"', (tester) async {
    final store = await newStore();
    addSongs(store, [('곡 1', ['새벽']), ('곡 2', ['운동'])]);
    await pumpApp(tester, store);

    await searchFor(tester, ['새벽', '운동']);
    expect(find.text('모두 일치하는 곡이 없어요'), findsOneWidget);
    expect(inSection('section-partial', find.text('일부 일치 2곡')), findsOneWidget);

    // 고른 칩을 풀고, 어느 곡에도 없는 조합으로 다시 검색한다.
    for (final k in ['새벽', '운동', '공부', '휴식']) {
      await tester.tap(find.widgetWithText(FilterChip, k));
      await tester.pumpAndSettle();
    }
    expect(find.text('해당 키워드의 곡이 없어요'), findsOneWidget);
    expect(find.byKey(const Key('section-all')), findsNothing);
  });

  testWidgets('F7 키워드를 하나만 고르면 목록 하나만 (일부 일치 영역 없음)', (tester) async {
    final store = await newStore();
    addSongs(store, [('곡 1', ['운동', '새벽']), ('곡 2', ['새벽'])]);
    await pumpApp(tester, store);

    await searchFor(tester, ['운동']);

    expect(inSection('section-all', find.text('내 곡 1곡')), findsOneWidget);
    expect(inSection('section-all', find.text('곡 1')), findsOneWidget);
    expect(find.byKey(const Key('section-partial')), findsNothing);
  });

  test('F7 일부 일치는 맞은 키워드가 많은 순, 같으면 내 곡 순서', () async {
    final store = await newStore();
    addSongs(store, [
      ('곡 1', ['새벽']),
      ('곡 2', ['새벽', '운동']),
      ('곡 3', ['공부']),
      ('곡 4', ['새벽', '운동', '공부']),
    ]);

    final result = store.search(['새벽', '운동', '공부', '휴식']);
    expect(result.allMatch, isEmpty);
    expect(result.partial.map((p) => p.song.title), ['곡 4', '곡 2', '곡 1', '곡 3']);
    expect(result.partial.first.matchedKeywords, ['새벽', '운동', '공부']);
  });

  final workoutBuiltins = [
    for (var i = 1; i <= 5; i++)
      BuiltinSong(id: i, title: '운동곡 $i', artist: '가수 $i', keywords: const ['운동']),
  ];

  testWidgets("AC14 내장 '운동' 곡 5개 중 1곡이 이미 내 곡 → 추천 4곡, 내 곡 영역과 구분", (tester) async {
    final store = await newStore(const {}, workoutBuiltins);
    store.addSong(title: '운동곡 2', artist: '가수 2', selectedKeywords: ['운동']);
    await pumpApp(tester, store);

    await searchFor(tester, ['운동']);

    expect(inSection('section-all', find.text('운동곡 2')), findsOneWidget);
    await scrollSearchTo(tester, find.byKey(const Key('section-recommend')));
    expect(find.text('추천 곡 4곡'), findsOneWidget);
    expect(find.byKey(const Key('recommend-2')), findsNothing);
    expect(inSection('section-recommend', find.text('운동곡 2')), findsNothing);
  });

  testWidgets("AC15 추천 곡에서 '내 곡에 추가' → 내 곡 +1, 추천에서 사라짐", (tester) async {
    final store = await newStore(const {}, workoutBuiltins);
    store.addSong(title: '운동곡 2', artist: '가수 2', selectedKeywords: ['운동']);
    await pumpApp(tester, store);
    await searchFor(tester, ['운동']);

    final addButton = find.byKey(const Key('recommend-add-1'));
    await scrollSearchTo(tester, addButton);
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    expect(store.songs.length, 2);
    expect(store.songs.last.title, '운동곡 1');
    expect(store.songs.last.keywords, ['운동']);
    expect(find.byKey(const Key('recommend-1')), findsNothing);
    expect(find.text('추천 곡 3곡'), findsOneWidget);
  });

  test("F8 '이미 내 곡' 기준: 제목·아티스트가 같아야 하고, 내 곡 아티스트가 비면 제목만", () async {
    final store = await newStore();
    const builtin = BuiltinSong(id: 1, title: 'Song A', artist: 'Singer', keywords: ['운동']);
    expect(store.isMine(builtin), isFalse);

    store.addSong(title: 'song a', artist: '다른 가수', selectedKeywords: ['운동']);
    expect(store.isMine(builtin), isFalse);

    store.addSong(title: ' SONG A ', selectedKeywords: ['운동']);
    expect(store.isMine(builtin), isTrue);
  });

  test('F8 추천은 겹치는 키워드가 많은 곡이 먼저, 같으면 내장 목록 순서', () async {
    final store = await newStore(const {}, const [
      BuiltinSong(id: 1, title: 'A', artist: 'x', keywords: ['새벽']),
      BuiltinSong(id: 2, title: 'B', artist: 'x', keywords: ['공부']),
      BuiltinSong(id: 3, title: 'C', artist: 'x', keywords: ['새벽', '드라이브']),
      BuiltinSong(id: 4, title: 'D', artist: 'x', keywords: ['드라이브']),
    ]);

    expect(store.recommend(['새벽', '드라이브']).map((b) => b.title), ['C', 'A', 'D']);
  });

  test('내장 곡 예시 파일(assets/builtin_songs.json)을 읽을 수 있음', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final songs = await SongStore.loadBuiltinSongs(rootBundle);
    expect(songs.length, 10);
    expect(songs.every((s) => s.keywords.isNotEmpty), isTrue);
  });

  testWidgets('AC17 3줄 붙여넣기(그중 1줄은 빈 줄) → 미리보기 2곡, 확인하면 2곡 추가', (tester) async {
    final store = await newStore();
    await pumpApp(tester, store);

    await openAddMenu(tester, 'menu-paste-songs');
    await tester.enterText(find.byKey(const Key('paste-field')), '곡 A\n\n곡 B');
    await tester.pump();
    expect(find.text('미리보기 2곡'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, '새벽'));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('paste-add-button')));
    await tester.tap(find.byKey(const Key('paste-add-button')));
    await tester.pumpAndSettle();

    expect(store.songs.map((s) => s.title), ['곡 A', '곡 B']);
    expect(store.songs.every((s) => s.keywords.single == '새벽'), isTrue);
    expect(find.text('2곡을 추가했어요'), findsOneWidget);
    expect(find.text('내 곡 2곡 · 키워드 1개'), findsOneWidget);
  });

  test('F10 붙여넣은 줄 정리: 앞뒤 공백 제거, 빈 줄 빼기, 같은 제목(대소문자 무시)은 하나만', () {
    expect(
      SongStore.parsePastedTitles(' 곡 A \r\nsong b\n\n   \nSong B\n곡 A'),
      ['곡 A', 'song b'],
    );
  });

  testWidgets('F10 키워드 없이 추가하면 안내를 보이고 곡은 추가되지 않음', (tester) async {
    final store = await newStore();
    await pumpApp(tester, store);

    await openAddMenu(tester, 'menu-paste-songs');
    await tester.enterText(find.byKey(const Key('paste-field')), '곡 A\n곡 B');
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('paste-add-button')));
    await tester.tap(find.byKey(const Key('paste-add-button')));
    await tester.pumpAndSettle();

    expect(find.text('키워드를 1개 이상 선택하거나 입력하세요'), findsOneWidget);
    expect(store.songs, isEmpty);
  });

  testWidgets("F10 이미 내 곡에 있는 제목은 '이미 내 곡에 있어요' 표시 + 체크 꺼짐, 체크하면 추가 대상", (tester) async {
    final store = await newStore();
    addSongs(store, [('곡 A', ['운동'])]);
    await pumpApp(tester, store);

    await openAddMenu(tester, 'menu-paste-songs');
    await tester.enterText(find.byKey(const Key('paste-field')), ' 곡 a \n곡 B');
    await tester.pump();

    expect(find.text('이미 내 곡에 있어요'), findsOneWidget);
    expect(find.text('1곡 추가'), findsOneWidget);

    await tester.tap(find.byKey(const Key('paste-item-곡 a')));
    await tester.pump();
    expect(find.text('2곡 추가'), findsOneWidget);
  });

  testWidgets('F11 곡 삭제: 확인하면 폴더 곡 수가 줄고 플레이리스트에서도 빠짐', (tester) async {
    final store = await newStore();
    addSongs(store, [('곡 1', ['새벽']), ('곡 2', ['새벽'])]);
    final song1 = store.songs.first;
    store.createPlaylist('공부용');
    final playlist = store.playlists.single;
    store.setPlaylistSongs(playlist.id, {song1.id, store.songs[1].id});
    await pumpApp(tester, store);

    await tester.tap(find.byKey(const Key('folder-새벽')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('song-${song1.id}')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('delete-song-button')));
    await tester.tap(find.byKey(const Key('delete-song-button')));
    await tester.pumpAndSettle();
    expect(find.text("'곡 1'을(를) 삭제할까요?"), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-delete-song')));
    await tester.pumpAndSettle();

    expect(find.text('#새벽 · 1곡'), findsOneWidget);
    expect(find.text("'곡 1'을(를) 삭제했어요"), findsOneWidget);
    expect(store.songById(song1.id), isNull);
    expect(store.playlistById(playlist.id)!.songIds, [store.songs.single.id]);
  });

  testWidgets('F11 삭제 확인 창에서 취소하면 곡은 그대로', (tester) async {
    final store = await newStore();
    addSongs(store, [('곡 1', ['새벽'])]);
    await pumpApp(tester, store);

    await tester.tap(find.byKey(const Key('folder-새벽')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('song-${store.songs.single.id}')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('delete-song-button')));
    await tester.tap(find.byKey(const Key('delete-song-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();

    expect(store.songs.length, 1);
    expect(find.text('곡 상세'), findsOneWidget);
  });

  test('F11·F9 삭제 후 다시 읽어도 반영됨, 곡이 0개가 된 키워드 폴더는 사라짐', () async {
    final store = await newStore();
    addSongs(store, [('곡 1', ['새벽', '카페']), ('곡 2', ['새벽'])]);
    store.createPlaylist('공부용');
    final playlist = store.playlists.single;
    store.setPlaylistSongs(playlist.id, {for (final s in store.songs) s.id});

    store.deleteSong(store.songs.first.id);
    expect(store.folders.map((f) => f.keyword), ['새벽']);
    await store.saved;

    final reopened = await SongStore.load();
    expect(reopened.songs.map((s) => s.title), ['곡 2']);
    expect(reopened.songsIn(reopened.playlists.single).map((s) => s.title), ['곡 2']);
  });

  testWidgets('저장 안정성: 저장 데이터가 망가져 있으면 안내를 보이고 빈 상태로 시작', (tester) async {
    final store = await newStore({SongStore.storageKey: '이건 JSON이 아님'});
    await pumpApp(tester, store);

    expect(find.byKey(const Key('load-error')), findsOneWidget);
    expect(find.text('곡을 추가해 보세요'), findsOneWidget);
  });
}
