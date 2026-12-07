/// 앱에 포함된 추천용 곡 (PRD 9장 내장 곡 목록).
///
/// 곡명·가수명·키워드만 담는다. 가사나 음원은 넣지 않는다.
class BuiltinSong {
  const BuiltinSong({
    required this.id,
    required this.title,
    required this.artist,
    required this.keywords,
  });

  final int id;
  final String title;
  final String artist;
  final List<String> keywords;

  factory BuiltinSong.fromJson(Map<String, dynamic> json) => BuiltinSong(
    id: json['id'] as int,
    title: json['title'] as String,
    artist: json['artist'] as String,
    keywords: (json['keywords'] as List).cast<String>(),
  );
}
