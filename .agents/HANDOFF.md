# 작업 인수인계 — 다른 PC에서 이어서 작업하기

> 다른 PC의 Claude(또는 에이전트)가 이 프로젝트 작업을 이어받을 때 **가장 먼저 읽는 파일**입니다.
> 작성일: 2026-12-07 · 기준 커밋: `223b203` (이 파일을 처음 추가한 커밋)

## 0. 시작 전에 꼭 할 일 (순서대로)

1. `AGENTS.md`를 읽고 규칙을 따릅니다 (아래 5장 요약 참고).
2. `.agents/task_verification.md`를 읽습니다. 맨 위 `상태:` 줄과 `[ ]` 항목이 지금 남은 일입니다. **파일과 기억이 다르면 파일을 따릅니다.**
3. 이 파일의 3장(남은 작업)을 확인하고, **사용자에게 무엇을 할지 먼저 묻습니다.** F12는 사용자가 "나중에"라고 보류한 상태라 먼저 시작하지 않습니다.

## 1. 프로젝트 요약

- **앱:** 키워드 기반 개인 플레이리스트 앱 (Flutter, 다크 테마, 한국어 UI)
- **기준 문서:** PRD `PRD_2026-12-07.md` (기능 F1~F12, 인수 조건 AC). **PRD 파일은 저장소에 없습니다** (원래 PC의 다운로드 폴더에 있었음). 필요하면 사용자에게 보내 달라고 요청하세요.
- **저장소:** GitHub `esse040402-star/keyword-song-app` (공개 저장소), 브랜치 `main`. `local-backup` 브랜치에는 예전 압축본(zip)만 있습니다.
- **과제 기록:** `과제/` 폴더 (예: `과제/11주차/dev-record.md`)

## 2. 구현 완료 기능 (F1~F11)

| 기능 | 내용 | 사용자가 정한 것 |
|---|---|---|
| F1 | 곡 추가 (제목 필수, 아티스트 선택, 키워드 1개 이상) | (기존 구현) |
| F2 | 기본 키워드 고르기 + 직접 입력, 만든 키워드는 다음에도 고를 수 있음 | (기존 구현) |
| F3 | 곡 상세에서 키워드 더하기/빼기 | 키워드 0개면 저장 거절 |
| F4 | 메인 화면 키워드 폴더(곡 수 표시), 누르면 그 곡들 | (기존 구현) |
| F5·F6 | 플레이리스트 만들기·이름 변경·삭제, 곡 넣기/빼기, 상단 키워드 칩으로 걸러 보기 | **같은 이름 금지**(대소문자·앞뒤 공백 무시). 하단 탭에 플레이리스트 탭 추가 |
| F7 | 검색 탭: 여러 키워드로 "모두 일치" / "일부 일치" 나눠 보기 | 일부 일치는 일치 개수 많은 순 → 원래 순서 |
| F8 | 내장 곡 목록에서 같은 키워드 곡 추천, 내 곡에 추가 | 내장 곡은 **예시 10곡만**(가짜 데이터 `assets/builtin_songs.json`), 이미 내 곡이면 추천 제외 |
| F9 | 기기에 저장 (곡·플레이리스트) | `shared_preferences` 키 `songs_v1`, `playlists_v1` |
| F10 | 여러 곡 붙여넣기: 한 줄 = 한 곡, 미리보기, 공통 키워드 | 이미 있는 곡은 "이미 내 곡에 있어요" 표시 |
| F11 | 곡 삭제 (확인 창, 플레이리스트에서도 제거) | |

- **+ 버튼(FAB):** 누르면 선택 창 → [곡 추가] / [여러 곡 붙여넣기] / [플레이리스트 만들기]. 플레이리스트 탭에서는 [플레이리스트 만들기]가 맨 위. (사용자 아이디어)
- **하단 탭 3개:** 키워드 · 플레이리스트 · 검색
- **브라우저(실제 앱) 직접 확인은 아직 안 했습니다.** 위젯 테스트로만 검증됨.

## 3. 남은 작업

- **F12 (외부 API 추천, PRD 우선순위 Could): 보류** (사용자: "F12는 나중에"). PRD상 무료 음악 API로 내장 목록에 없는 곡까지 추천하는 기능이며, 마지막 주차에 시간이 남으면 시도하기로 되어 있습니다. 사용자가 다시 꺼내기 전에는 시작하지 않습니다. 다시 시작할 때는 먼저 PRD 9장 조건(API 무료 여부, 이용 조건, 교수님 확인, API 키 노출 문제)을 사용자와 확인한 뒤 → 계획 제시 → 승인 → 구현 순서로 진행합니다.
- **실제 앱 화면 확인** (`flutter run -d chrome`)을 아직 안 했습니다. 사용자가 원하면 진행.
- `ios/`, `linux/`, `macos/`, `windows/` 폴더는 원래 PC에만 있고 **저장소에는 없습니다** (커밋하지 않기로 함). 필요하면 `flutter create .`로 다시 만들 수 있지만 사용자에게 먼저 물어보세요.

## 4. 코드 구조

```
lib/
  main.dart                       내장 곡 로드 → SongStore.load → MainTabs
  theme.dart                      다크 테마, AppColors
  data/
    preset_keywords.dart          기본 키워드 6개 (새벽, 운동, 공부, 드라이브, 비 오는 날, 휴식)
    song_store.dart               상태·저장 전부 (ChangeNotifier). 곡/플레이리스트/검색/추천/붙여넣기
  models/
    song.dart                     Song (int id, String? artist, keywords)
    playlist.dart                 Playlist {id, name, songIds, createdAt}
    builtin_song.dart             BuiltinSong {id, title, artist, keywords}
  screens/
    main_tabs.dart                하단 탭 3개 + FAB 선택 창
    home_screen.dart              키워드 폴더 목록
    folder_screen.dart            폴더 안 곡 목록, SongCard
    add_song_screen.dart          곡 추가
    song_detail_screen.dart       키워드 수정(F3), 곡 삭제(F11)
    playlist_list_screen.dart     플레이리스트 목록, 이름 입력 대화상자
    playlist_detail_screen.dart   플레이리스트 상세, 키워드 칩 필터, 메뉴(이름 변경·삭제)
    playlist_song_picker_screen.dart  곡 고르기(체크박스)
    search_screen.dart            검색(F7)·추천(F8)
    paste_songs_screen.dart       여러 곡 붙여넣기(F10)
  widgets/
    keyword_widgets.dart          KeywordTag, KeywordChoiceChip
assets/builtin_songs.json         추천용 예시 곡 10개
test/song_flow_test.dart          위젯·단위 테스트 39개
```

- **상태 관리:** `SongStore`(ChangeNotifier) + `ListenableBuilder`. 바뀔 때마다 `_changed()` → 알림 + 저장.
- **키워드 비교:** `SongStore.keywordKey` = 앞뒤 공백 제거 + 소문자. 같은 키워드 판단은 모두 이 함수로.
- **테스트에서 위젯 찾기:** 주요 위젯에 `Key`가 붙어 있습니다 (예: `add-fab`, `menu-add-song`, `tab-playlists`, `song-<id>`, `playlist-<id>`, `save-keywords-button`, `paste-add-button`). 새 화면에도 같은 방식으로 Key를 붙여 주세요.

## 5. 작업 규칙 (AGENTS.md 요약 + 사용자가 대화에서 정한 것)

- 모든 응답 첫머리에 `(이해도: XX%)` 표시.
- **이해도 95% 미만이면 먼저 질문.** 답을 받기 전에는 일부가 분명해도 **아무 작업도 하지 않습니다**(파일 수정·삭제, 명령 실행 포함). 추측 금지. 추측한 게 있으면 반드시 알리기.
  - 원래 PC에서 85% 상태로 묻지 않고 진행했다가 지적받은 적이 있습니다. 꼭 지켜 주세요.
- 기능 작업 순서: **계획 보여주기 → 사용자 승인 → 구현 → 테스트 → 체크리스트 기록.** 기능은 하나씩 확인하며 진행.
- `.agents/task_verification.md`에 요청마다 요구사항·필수 검수 4개·검수 이력(회차별)·변경 파일 기록. 맨 위 상태 줄 갱신. 실패하면 수정 후 다시 실행해 재검수.
- 커밋·푸시는 사용자가 요청할 때만. 커밋 전에 "커밋할 목록"을 보여 주면 좋아합니다. 커밋 메시지는 한국어, 끝에 `Co-Authored-By` 줄.
- `dart format`은 **내가 바꾼 파일만** 실행 (`dart format lib` 전체 실행 시 손대지 않은 파일까지 바뀜).
- 사용자 개인정보(이메일 등)는 외부에 보내지 않기.

## 6. 실행·검증 방법

```powershell
flutter pub get
dart analyze lib test
flutter test
flutter run -d chrome
```

- 원래 PC 기준: 분석 이슈 0개, 테스트 39개 통과.
- **`flutter analyze`는 한글이 들어간 경로에서 실패할 수 있습니다** → `dart analyze lib test`를 쓰세요 (README에도 적혀 있음).

## 7. 새 PC에서 주의할 점

- **Dart SDK 3.13.3 이상 필요** (`pubspec.yaml`의 `sdk: ^3.13.3`). 원래 PC: Flutter 3.47.4 / Dart 3.13.3. 버전이 낮으면 `flutter upgrade`가 필요한지 사용자에게 먼저 물어보세요.
- **`pubspec.lock`은 이번 변경분을 커밋하지 않았습니다.** 원래 PC는 중국 미러(`PUB_HOSTED_URL=https://pub.flutter-io.cn`, `FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`) 환경이라 lock 파일 주소가 바뀌어서, 사용자 결정으로 커밋에서 뺐습니다. 새 PC에서는 `flutter pub get`이 알아서 맞춰 줍니다. 새 PC에서 lock이 바뀌어도 커밋할지는 사용자에게 물어보세요.
- **GitHub CLI(gh):** 새 PC에 없으면 설치 후 **로그인은 사용자가 직접** (`gh auth login`). 원래 PC에서는 관리자 권한 없이 zip 버전으로 설치했습니다(winget MSI 설치가 멈췄음).
- **경로에 한글이 있을 수 있음:** 위 `flutter analyze` 문제 참고. 일부 터미널 도구는 한글 명령을 못 받으니 스크립트 파일이나 와일드카드로 우회.
- 원래 PC의 Claude 메모리(전역 규칙)는 새 PC로 따라오지 않습니다. 사용자가 바탕화면용 `전역규칙_추가_지시서.md`를 따로 가져갔을 수 있습니다. 이 파일과 `AGENTS.md`만으로도 규칙은 알 수 있습니다.
