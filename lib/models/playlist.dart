/// 내가 만든 플레이리스트 (PRD 9장 Playlist).
///
/// 곡은 [songIds]로만 연결한다. 그래서 곡의 키워드를 고치면 플레이리스트에도
/// 그대로 반영된다.
class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.songIds,
    required this.createdAt,
  });

  final int id;
  final String name;
  final List<int> songIds;
  final DateTime createdAt;

  /// 바꾼 값만 새로 넣은 복사본을 만든다.
  Playlist copyWith({String? name, List<int>? songIds}) => Playlist(
    id: id,
    name: name ?? this.name,
    songIds: songIds ?? this.songIds,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'songIds': songIds,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Playlist.fromJson(Map<String, dynamic> json) => Playlist(
    id: json['id'] as int,
    name: json['name'] as String,
    songIds: (json['songIds'] as List).cast<int>(),
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}
