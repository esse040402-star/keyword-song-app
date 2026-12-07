import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/builtin_song.dart';
import '../models/playlist.dart';
import '../models/song.dart';
import 'preset_keywords.dart';

/// 곡 추가가 거절된 이유 (AC2, AC3).
enum AddSongError { emptyTitle, noKeyword }

class AddSongResult {
  const AddSongResult.success(this.song) : errors = const {};
  const AddSongResult.failure(this.errors) : song = null;

  final Song? song;
  final Set<AddSongError> errors;

  bool get ok => song != null;
}

/// 키워드 폴더 하나: 같은 키워드가 붙은 곡 묶음 (F4).
class KeywordFolder {
  const KeywordFolder(this.keyword, this.songs);

  final String keyword;
  final List<Song> songs;
}

/// 플레이리스트 이름이 거절된 이유 (AC10, 같은 이름 금지).
enum PlaylistNameError { empty, duplicate }

/// 일부 일치 곡 하나와 그 곡에서 맞은 키워드 (F7).
class PartialMatch {
  const PartialMatch(this.song, this.matchedKeywords);

  final Song song;

  /// 검색한 키워드 중 이 곡에 붙은 것. 검색할 때 고른 표기를 따른다.
  final List<String> matchedKeywords;
}

/// 여러 키워드 검색 결과 (F7).
///
/// 키워드를 하나만 고르면 [allMatch]만 채워지고 [partial]은 비어 있다.
class SearchResult {
  const SearchResult({required this.allMatch, required this.partial});

  /// 고른 키워드가 모두 붙은 곡.
  final List<Song> allMatch;

  /// 하나 이상 붙었지만 [allMatch]에는 없는 곡. 맞은 키워드가 많은 순.
  final List<PartialMatch> partial;

  bool get isEmpty => allMatch.isEmpty && partial.isEmpty;
}

/// 앱 전체가 공유하는 곡·플레이리스트 데이터. 모든 화면이 같은 값을 본다.
/// 상태는 이 객체 한 곳에서만 바꾸고, 바뀌면 notifyListeners로 화면을 갱신한다.
class SongStore extends ChangeNotifier {
  SongStore(
    this._prefs, {
    List<Song> songs = const [],
    List<Playlist> playlists = const [],
    List<BuiltinSong> builtinSongs = const [],
    this.loadError,
  }) : _songs = List.of(songs),
       _playlists = List.of(playlists),
       builtinSongs = List.unmodifiable(builtinSongs);

  static const storageKey = 'songs_v1';
  static const playlistStorageKey = 'playlists_v1';
  static const builtinSongsAsset = 'assets/builtin_songs.json';

  final SharedPreferences _prefs;
  final List<Song> _songs;
  final List<Playlist> _playlists;

  /// 추천(F8)에 쓰는 내장 곡 목록. 앱이 도는 동안 바뀌지 않는다.
  final List<BuiltinSong> builtinSongs;

  /// 저장 데이터를 읽지 못했을 때의 안내 문구. 없으면 null.
  final String? loadError;

  Future<void> _lastSave = Future.value();

  /// 마지막 저장이 끝날 때까지 기다린다 (테스트에서 재시작을 흉내 낼 때 사용).
  Future<void> get saved => _lastSave;

  /// 기기 저장소에서 곡과 플레이리스트를 읽는다.
  ///
  /// 둘은 따로 읽어서, 한쪽을 읽지 못해도 다른 쪽은 살린다. 읽지 못한 쪽은
  /// 안내만 남기고 빈 상태로 시작한다 (PRD 8장 저장 안정성).
  /// [builtinSongs]는 [loadBuiltinSongs]로 미리 읽어서 넘긴다.
  static Future<SongStore> load({
    List<BuiltinSong> builtinSongs = const [],
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final errors = <String>[];
    final songs = _read(
      prefs.getString(storageKey),
      Song.fromJson,
      onError: () => errors.add('저장된 곡을 읽지 못해 빈 목록으로 시작했어요.'),
    );
    final playlists = _read(
      prefs.getString(playlistStorageKey),
      Playlist.fromJson,
      onError: () => errors.add('저장된 플레이리스트를 읽지 못해 빈 목록으로 시작했어요.'),
    );
    return SongStore(
      prefs,
      songs: songs,
      playlists: playlists,
      builtinSongs: builtinSongs,
      loadError: errors.isEmpty ? null : errors.join('\n'),
    );
  }

  /// 앱에 포함된 내장 곡 목록을 읽는다. 읽지 못하면 빈 목록 (추천만 비고 앱은 정상).
  static Future<List<BuiltinSong>> loadBuiltinSongs(AssetBundle bundle) async {
    try {
      return _read(
        await bundle.loadString(builtinSongsAsset),
        BuiltinSong.fromJson,
        onError: () {},
      );
    } catch (_) {
      return [];
    }
  }

  static List<T> _read<T>(
    String? raw,
    T Function(Map<String, dynamic>) fromJson, {
    required VoidCallback onError,
  }) {
    if (raw == null) return [];
    try {
      return [
        for (final e in jsonDecode(raw) as List)
          fromJson(e as Map<String, dynamic>),
      ];
    } catch (_) {
      onError();
      return [];
    }
  }

  List<Song> get songs => List.unmodifiable(_songs);

  /// 만든 순서대로의 플레이리스트.
  List<Playlist> get playlists => List.unmodifiable(_playlists);

  /// 직접 만든 키워드: 곡에 붙어 있지만 미리 있는 키워드가 아닌 것 (AC5).
  List<String> get customKeywords {
    final presetKeys = presetKeywords.map(_key).toSet();
    final seen = <String, String>{};
    for (final song in _songs) {
      for (final k in song.keywords) {
        if (!presetKeys.contains(_key(k))) seen.putIfAbsent(_key(k), () => k);
      }
    }
    return seen.values.toList();
  }

  /// 키워드마다 곡을 묶은 폴더. 곡이 0개인 키워드는 만들지 않는다.
  /// 곡이 많은 폴더가 앞에 오고, 곡 수가 같으면 이름순이다.
  List<KeywordFolder> get folders {
    final byKey = <String, List<Song>>{};
    final label = <String, String>{};
    for (final song in _songs) {
      for (final k in song.keywords) {
        byKey.putIfAbsent(_key(k), () => []).add(song);
        label.putIfAbsent(_key(k), () => k);
      }
    }
    final result = [
      for (final e in byKey.entries) KeywordFolder(label[e.key]!, e.value),
    ];
    result.sort((a, b) {
      final byCount = b.songs.length.compareTo(a.songs.length);
      return byCount != 0 ? byCount : a.keyword.compareTo(b.keyword);
    });
    return result;
  }

  /// 선택한 키워드 + 직접 입력(쉼표 분리)을 합쳐 공백·중복을 정리한다 (AC4).
  /// 비교는 앞뒤 공백과 영문 대소문자를 무시하고, 먼저 나온 표기를 남긴다.
  static List<String> parseKeywords(
    Iterable<String> selected,
    String customInput,
  ) {
    final seen = <String>{};
    final result = <String>[];
    for (final raw in [...selected, ...customInput.split(',')]) {
      final k = raw.trim();
      if (k.isEmpty) continue;
      if (seen.add(_key(k))) result.add(k);
    }
    return result;
  }

  /// 곡을 추가한다. 제목이 비었거나 키워드가 없으면 목록을 바꾸지 않는다.
  AddSongResult addSong({
    required String title,
    String? artist,
    Iterable<String> selectedKeywords = const [],
    String customKeywordInput = '',
  }) {
    final cleanTitle = title.trim();
    final keywords = parseKeywords(selectedKeywords, customKeywordInput);
    final errors = <AddSongError>{
      if (cleanTitle.isEmpty) AddSongError.emptyTitle,
      if (keywords.isEmpty) AddSongError.noKeyword,
    };
    if (errors.isNotEmpty) return AddSongResult.failure(errors);

    final cleanArtist = artist?.trim();
    final song = Song(
      id: _nextSongId(),
      title: cleanTitle,
      artist: (cleanArtist == null || cleanArtist.isEmpty) ? null : cleanArtist,
      keywords: keywords,
      createdAt: DateTime.now(),
    );
    _songs.add(song);
    _changed();
    return AddSongResult.success(song);
  }

  int _nextSongId() => _songs.isEmpty
      ? 1
      : _songs.map((s) => s.id).reduce((a, b) => a > b ? a : b) + 1;

  /// 붙여넣은 글을 곡 제목 목록으로 나눈다 (F10). 한 줄 = 한 곡.
  ///
  /// 빈 줄은 빼고 앞뒤 공백은 정리한다. 제목이 같은 줄(공백·영문 대소문자 무시)은
  /// 먼저 나온 것 하나만 남긴다.
  static List<String> parsePastedTitles(String text) {
    final seen = <String>{};
    return [
      for (final line in const LineSplitter().convert(text))
        if (line.trim().isNotEmpty && seen.add(_key(line))) line.trim(),
    ];
  }

  /// 제목이 [title]인 곡이 이미 내 곡에 있는지 (공백·영문 대소문자 무시).
  bool hasSongTitled(String title) =>
      _songs.any((s) => _key(s.title) == _key(title));

  /// 제목만 있는 곡 여러 개를 한꺼번에 추가한다 (F10).
  ///
  /// 모든 곡에 같은 키워드를 붙인다. 정리한 키워드가 0개면 아무것도 추가하지 않고
  /// null을 돌려준다 (곡은 키워드 1개 이상). 빈 제목은 건너뛴다.
  List<Song>? addSongs({
    required Iterable<String> titles,
    Iterable<String> selectedKeywords = const [],
    String customKeywordInput = '',
  }) {
    final keywords = parseKeywords(selectedKeywords, customKeywordInput);
    if (keywords.isEmpty) return null;
    final now = DateTime.now();
    final added = <Song>[];
    for (final raw in titles) {
      final title = raw.trim();
      if (title.isEmpty) continue;
      final song = Song(
        id: _nextSongId(),
        title: title,
        keywords: keywords,
        createdAt: now,
      );
      _songs.add(song);
      added.add(song);
    }
    if (added.isNotEmpty) _changed();
    return added;
  }

  /// [id] 곡을 지운다 (F11). 그 곡이 든 모든 플레이리스트에서도 뺀다.
  void deleteSong(int id) {
    final before = _songs.length;
    _songs.removeWhere((s) => s.id == id);
    if (_songs.length == before) return;
    for (final (i, p) in _playlists.indexed) {
      if (p.songIds.contains(id)) {
        _playlists[i] = p.copyWith(
          songIds: [
            for (final s in p.songIds)
              if (s != id) s,
          ],
        );
      }
    }
    _changed();
  }

  Future<void> _persist() => Future.wait([
    _prefs.setString(
      storageKey,
      jsonEncode([for (final s in _songs) s.toJson()]),
    ),
    _prefs.setString(
      playlistStorageKey,
      jsonEncode([for (final p in _playlists) p.toJson()]),
    ),
  ]);

  void _changed() {
    notifyListeners();
    _lastSave = _persist();
  }

  /// [id] 곡의 키워드를 바꾼다 (F3).
  ///
  /// 정리 규칙은 [parseKeywords]와 같다. 정리한 키워드가 0개이거나 [id] 곡이
  /// 없으면 아무것도 바꾸지 않고 `false`를 돌려준다 (곡은 키워드 1개 이상).
  bool updateKeywords(
    int id, {
    Iterable<String> selectedKeywords = const [],
    String customKeywordInput = '',
  }) {
    final index = _songs.indexWhere((s) => s.id == id);
    final keywords = parseKeywords(selectedKeywords, customKeywordInput);
    if (index == -1 || keywords.isEmpty) return false;

    final old = _songs[index];
    _songs[index] = Song(
      id: old.id,
      title: old.title,
      artist: old.artist,
      keywords: keywords,
      createdAt: old.createdAt,
    );
    _changed();
    return true;
  }

  /// [id] 곡을 찾는다. 없으면 null.
  Song? songById(int id) {
    for (final song in _songs) {
      if (song.id == id) return song;
    }
    return null;
  }

  /// [id] 플레이리스트를 찾는다. 없으면 null.
  Playlist? playlistById(int id) {
    for (final playlist in _playlists) {
      if (playlist.id == id) return playlist;
    }
    return null;
  }

  /// [playlist]에 든 곡을 넣은 순서대로 돌려준다. 이미 없어진 곡은 건너뛴다.
  List<Song> songsIn(Playlist playlist) => [
    for (final id in playlist.songIds) ?songById(id),
  ];

  /// [playlist] 안 곡들에 붙은 키워드 (F6). 같은 키워드는 먼저 나온 표기 하나만.
  List<String> keywordsIn(Playlist playlist) {
    final seen = <String>{};
    return [
      for (final song in songsIn(playlist))
        for (final k in song.keywords)
          if (seen.add(_key(k))) k,
    ];
  }

  /// [name]을 플레이리스트 이름으로 쓸 수 없는 이유. 쓸 수 있으면 null.
  ///
  /// 비교는 키워드와 같이 앞뒤 공백과 영문 대소문자를 무시한다. [exceptId]
  /// 플레이리스트는 비교에서 빼서, 이름 변경 때 자기 이름 그대로 저장할 수 있다.
  PlaylistNameError? playlistNameError(String name, {int? exceptId}) {
    final key = _key(name);
    if (key.isEmpty) return PlaylistNameError.empty;
    final taken = _playlists.any(
      (p) => p.id != exceptId && _key(p.name) == key,
    );
    return taken ? PlaylistNameError.duplicate : null;
  }

  /// 플레이리스트를 만든다 (F5). 이름을 쓸 수 없으면 만들지 않고 이유를 돌려준다.
  PlaylistNameError? createPlaylist(String name) {
    final error = playlistNameError(name);
    if (error != null) return error;
    final nextId = _playlists.isEmpty
        ? 1
        : _playlists.map((p) => p.id).reduce((a, b) => a > b ? a : b) + 1;
    _playlists.add(
      Playlist(
        id: nextId,
        name: name.trim(),
        songIds: const [],
        createdAt: DateTime.now(),
      ),
    );
    _changed();
    return null;
  }

  /// [id] 플레이리스트 이름을 바꾼다. 이름을 쓸 수 없으면 바꾸지 않고 이유를 돌려준다.
  PlaylistNameError? renamePlaylist(int id, String name) {
    final index = _playlists.indexWhere((p) => p.id == id);
    if (index == -1) return null;
    final error = playlistNameError(name, exceptId: id);
    if (error != null) return error;
    _playlists[index] = _playlists[index].copyWith(name: name.trim());
    _changed();
    return null;
  }

  /// [id] 플레이리스트를 지운다. 곡은 지우지 않는다.
  void deletePlaylist(int id) {
    final before = _playlists.length;
    _playlists.removeWhere((p) => p.id == id);
    if (_playlists.length != before) _changed();
  }

  /// [id] 플레이리스트에 든 곡을 [songIds]로 바꾼다 (곡 넣기 화면).
  ///
  /// 원래 있던 곡은 원래 순서를 지키고, 새로 넣은 곡은 내 곡 목록 순서대로 뒤에
  /// 붙는다. 없는 곡 id는 무시한다.
  void setPlaylistSongs(int id, Set<int> songIds) {
    final index = _playlists.indexWhere((p) => p.id == id);
    if (index == -1) return;
    final old = _playlists[index].songIds;
    final next = [
      for (final songId in old)
        if (songIds.contains(songId)) songId,
      for (final song in _songs)
        if (songIds.contains(song.id) && !old.contains(song.id)) song.id,
    ];
    _playlists[index] = _playlists[index].copyWith(songIds: next);
    _changed();
  }

  /// [playlistId] 플레이리스트에서 [songId] 곡만 뺀다. 곡 자체는 남는다.
  void removeSongFromPlaylist(int playlistId, int songId) {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index == -1) return;
    final old = _playlists[index];
    _playlists[index] = old.copyWith(
      songIds: [
        for (final id in old.songIds)
          if (id != songId) id,
      ],
    );
    _changed();
  }

  /// [keywords]로 내 곡을 찾는다 (F7).
  ///
  /// 모두 일치 곡과 일부 일치 곡으로 나눈다. 일부 일치는 맞은 키워드가 많은 곡이
  /// 먼저이고, 수가 같으면 내 곡 목록 순서를 따른다.
  SearchResult search(Iterable<String> keywords) {
    final wanted = _uniqueByKey(keywords);
    if (wanted.isEmpty) return const SearchResult(allMatch: [], partial: []);

    final allMatch = <Song>[];
    final partial = <PartialMatch>[];
    for (final song in _songs) {
      final songKeys = song.keywords.map(_key).toSet();
      final matched = [
        for (final k in wanted)
          if (songKeys.contains(_key(k))) k,
      ];
      if (matched.length == wanted.length) {
        allMatch.add(song);
      } else if (matched.isNotEmpty) {
        partial.add(PartialMatch(song, matched));
      }
    }
    // sort는 안정 정렬이 아니므로, 같은 수일 때 원래 순서를 지키려고 index를 쓴다.
    final order = {for (final (i, p) in partial.indexed) p: i};
    partial.sort((a, b) {
      final byCount = b.matchedKeywords.length.compareTo(
        a.matchedKeywords.length,
      );
      return byCount != 0 ? byCount : order[a]!.compareTo(order[b]!);
    });
    return SearchResult(allMatch: allMatch, partial: partial);
  }

  /// [keywords]와 겹치는 내장 곡 중 아직 내 곡이 아닌 것 (F8).
  ///
  /// 겹치는 키워드가 많은 곡이 먼저이고, 수가 같으면 내장 목록 순서를 따른다.
  List<BuiltinSong> recommend(Iterable<String> keywords) {
    final wanted = _uniqueByKey(keywords).map(_key).toSet();
    if (wanted.isEmpty) return [];
    int overlap(BuiltinSong b) =>
        b.keywords.where((k) => wanted.contains(_key(k))).length;

    final candidates = [
      for (final (i, b) in builtinSongs.indexed)
        if (overlap(b) > 0 && !isMine(b))
          (index: i, song: b, count: overlap(b)),
    ];
    candidates.sort((a, b) {
      final byCount = b.count.compareTo(a.count);
      return byCount != 0 ? byCount : a.index.compareTo(b.index);
    });
    return [for (final c in candidates) c.song];
  }

  /// [builtin]이 이미 내 곡인지.
  ///
  /// 제목이 같고 아티스트도 같으면 같은 곡으로 본다. 내 곡에 아티스트가 없으면
  /// 제목만 비교한다. 비교는 앞뒤 공백과 영문 대소문자를 무시한다.
  bool isMine(BuiltinSong builtin) {
    final title = _key(builtin.title);
    final artist = _key(builtin.artist);
    return _songs.any(
      (s) =>
          _key(s.title) == title &&
          (s.artist == null || _key(s.artist!) == artist),
    );
  }

  /// [builtin]을 내 곡으로 추가한다 (AC15). 키워드는 내장 곡의 것을 그대로 쓴다.
  AddSongResult addFromBuiltin(BuiltinSong builtin) => addSong(
    title: builtin.title,
    artist: builtin.artist,
    selectedKeywords: builtin.keywords,
  );

  /// 비교용 값이 같은 키워드는 먼저 나온 표기 하나만 남긴다. 빈 키워드는 뺀다.
  static List<String> _uniqueByKey(Iterable<String> keywords) {
    final seen = <String>{};
    return [
      for (final k in keywords)
        if (_key(k).isNotEmpty && seen.add(_key(k))) k.trim(),
    ];
  }

  /// 키워드 비교용 값: 앞뒤 공백 제거 + 영문 소문자.
  static String keywordKey(String keyword) => keyword.trim().toLowerCase();

  static String _key(String keyword) => keywordKey(keyword);
}
