# 작업 검증 체크리스트 — 미구현 기능 구현 (PRD 2026-11-09 기준)

상태: 완료 — 8번 HANDOFF.md main 푸시(`223b203`). 저장소 이름 표기 수정분은 아직 커밋 안 함. F1~F11은 main에 푸시 완료(`85b9dfe`, `fdee99f`), F12는 보류(사용자: 나중에)
갱신일: 2026-12-07
근거: 사용자 채팅 지시, `PRD_2026-12-07.md`(Downloads), `AGENTS.md`

## 적용 규칙·스킬

- `AGENTS.md`: 응답 첫머리 `(이해도: N%)`, **95% 미만이면 먼저 질문하고 답 전에는 작업 금지**, 이 파일로 검증
- 사용자 규칙: 파일을 바꾸기 전에 무엇·어떻게를 설명하고 허락받기
- 사용자 결정(2026-12-07):
  - pubspec SDK `^3.13.3`으로 낮춤
  - 기능 하나씩: PRD 순서(F3 → F5·F6 → F7·F8 → F10·F11), 기능마다 계획 → 허락 → 구현 → 테스트, F12는 마지막에 따로 결정
  - 내장 곡 목록: 예시 곡 10개 정도로 JSON 형식만 (실제 100곡은 사용자가 작성)
  - 화면: PRD 5장 제안대로 하단 탭 3개(키워드·플레이리스트·검색) + 곡 상세
- `effective-dart-vibecoding`: Dart 코드 수정 시 적용, 응답에 발동 배지 표시

## 요구사항

| # | 요구사항 | 상태 | 근거 |
| --- | --- | --- | --- |
| 0a | 지시서 md를 바탕화면에 복사 | [x] | 실제 터미널에서 `C:\Users\412-31\Desktop\전역규칙_추가_지시서.md` (2379 bytes) 확인 |
| 0b | pubspec SDK `^3.13.3` → 테스트 실행 가능하게 | [x] | `flutter pub get` 성공, `dart analyze lib test` No issues, `flutter test` 10개 통과 |
| 1 | F3 곡 키워드 수정 (AC6) | [x] | 사용자 "응, 진행해" 후 구현. 폴더의 곡 카드 → 곡 상세 → 칩/직접 입력으로 키워드 수정 → 저장, 0개면 안내 후 거절. 테스트 3개 추가(AC6 3→2곡, 전부 빼면 거절, 수정 후 재시작 유지) → `flutter test` 13개 통과, `dart analyze lib test` No issues. **브라우저 직접 확인은 안 함** |
| 2 | F5·F6 플레이리스트·필터 (AC9~11), 하단 탭 | [x] | 사용자 "ㅇㅇ 그렇게해" 후 구현. 테스트 10개 추가(+ 선택 창 순서, AC9, AC10, 같은 이름 금지, 이름 변경, AC11, 곡 빼기, 삭제, AC16 플레이리스트 포함, 플레이리스트 데이터 손상) → `flutter test` 23개 통과, `dart analyze lib test` No issues. **브라우저 직접 확인은 안 함**. 사용자 결정: 탭 2개(키워드·플레이리스트, 검색은 F7 때) / + 버튼 → 선택 창 [곡 추가][플레이리스트 만들기], 현재 탭에 맞는 항목을 위로, "첫 곡 추가하기"는 바로 곡 추가 / 같은 이름 금지(앞뒤 공백·영문 대소문자 무시, 자기 이름 그대로 저장은 허용, 안내 "이미 있는 플레이리스트 이름이에요") |
| 3 | F7·F8 여러 키워드 검색·추천 (AC12~15), 내장 곡 예시 JSON | [x] | 사용자 "응, 추천안대로" 후 구현. 테스트 9개 추가(AC12, AC13 두 경우, 키워드 1개, 일부 일치 정렬, AC14, AC15, 이미 내 곡 기준, 추천 정렬, 예시 파일 읽기) → `flutter test` 32개 통과, `dart analyze lib test` No issues. **브라우저 직접 확인은 안 함**. 사용자 결정(추천안): 검색 탭 추가(탭 3개), 칩 누를 때마다 바로 결과 갱신(검색 버튼 없음) / '이미 내 곡' = 제목 같고 아티스트 같음, 내 곡 아티스트가 비면 제목만 (공백·대소문자 무시) / 추천 곡 추가 시 내장 곡 키워드 전부 |
| 4 | F10·F11 붙여넣기·곡 삭제 (AC17) | [x] | 사용자 "응, 추천안대로" 후 구현. 테스트 7개 추가(AC17, 줄 정리, 키워드 없이 거절, 이미 있는 제목, 삭제 반영, 삭제 취소, 삭제 후 재시작·빈 폴더 사라짐) → `flutter test` 39개 통과, `dart analyze lib test` No issues. **브라우저 직접 확인은 안 함**. 사용자 결정(추천안): 붙여넣은 곡은 미리보기에서 공통 키워드 1개 이상 필수 / 한 줄 전체 = 제목(아티스트 없음) / + 선택 창 세 번째 항목 [여러 곡 붙여넣기] / 이미 내 곡에 있는 제목은 "이미 내 곡에 있어요" 표시 + 체크 꺼 둠. 삭제: 곡 상세 맨 아래 버튼 → 확인 창 → 모든 플레이리스트에서도 빠짐 |
| 5 | F12 외부 API 추천 | 보류 | 사용자 결정(2026-12-07): "F12는 나중에". 다시 시작할 때 PRD 9장 조건(무료 여부, 이용 조건, 교수님 확인, 키 노출)부터 확인 |
| 6 | F9 저장에 플레이리스트 포함 (AC16) | [x] | `playlists_v1` 키에 따로 저장, 재시작 테스트 통과, 한쪽 데이터만 망가져도 다른 쪽은 살림 |
| 8 | (추가 요청) 다른 PC의 Claude용 작업 정리 파일 | [x] | 실제 터미널 `git push` → `fdee99f..223b203 main -> main`, `origin/main` = `223b203` 확인. `.agents/HANDOFF.md` 작성(시작 순서, 프로젝트 요약, F1~F11·사용자 결정, 남은 작업 F12·브라우저 확인, 코드 구조, 작업 규칙, 실행 방법, 새 PC 주의점). PRD 기능표·`playlistNameError`·README 44줄과 대조해 F1/F2/F4 설명 바로잡음. 사용자 결정: `.agents/HANDOFF.md`로 만들어 커밋·푸시(이 체크리스트 수정도 함께), 내용은 앱 작업 + PC 설정 주의점 + 작업 규칙 |
| 7 | 커밋 2개 + main 푸시 (`pubspec.lock`, `ios/macos/linux/windows` 제외) | [x] | `85b9dfe`(chore: SDK·AGENTS.md·analysis_options), `fdee99f`(feat), 실제 터미널 `git push` → `f2ebfd3..fdee99f main -> main`, `origin/main` = `fdee99f` 확인. 이 줄과 상태 줄 갱신은 푸시 뒤라 커밋 안 됨 | 사용자 "응, 커밋+푸시". 푸시 전에 원격에 새 커밋 `f2ebfd3`(AGENTS.md 검수 규칙) 발견 → 겹치지 않아 먼저 받고(fast-forward) 그 위에 커밋 |

## 필수 검수 (F1~F11 완료 보고 전, 2026-12-07)

- [x] 사용자 요구사항 1:1 누락 여부 대조 — PRD Must F3·F5·F6·F7·F8·F9(플레이리스트), Should F10·F11 모두 구현. AC6, AC9~AC17 테스트 있음(AC1~5·7·8·16은 기존). F12(Could)는 사용자 결정 대기
- [x] 스킬·`AGENTS.md` 규칙 준수 — 매 응답 이해도 표시, 95% 미만일 때 질문 후 진행, 기능마다 계획 → 허락 → 구현, `effective-dart-vibecoding` 배지 표시·`///` 문서 주석·`final`/`const`·명명 매개변수 적용
- [x] 정적 분석·동작 검증 — `dart analyze lib test` No issues found, `flutter test` 39개 통과. 브라우저 직접 확인은 하지 않음
- [x] 생성·수정 파일 목록과 변경 내역 기록 — 아래 목록

## 검수 이력

| 회차 | 항목 | 결과 | 실패 내용·원인 | 수정한 것 |
| --- | --- | --- | --- | --- |
| 1차 | 정적 분석·동작 검증 (main 맞춘 직후) | 실패 | `flutter pub get`/`flutter test`: pubspec `sdk: ^3.13.4`인데 이 PC는 Dart 3.13.3 | 사용자 결정으로 `^3.13.3`으로 낮춤 |
| 2차 | 정적 분석·동작 검증 | 통과 | — | `dart analyze lib test` No issues, `flutter test` 10개 통과 |
| 3차 | 변경 파일 범위 (F5·F6 중) | 실패 | `dart format lib`이 손대지 않은 파일 4개까지 바꿈 | 4개를 `git checkout`으로 되돌리고 `dart analyze lib` 재실행 → No issues |
| 4차 | 정적 분석·동작 검증 (F10·F11 후) | 통과 | — | `flutter test` 39개 통과, `dart analyze lib test` No issues |
| 5차 | 정적 분석·동작 검증 (원격 `f2ebfd3` 받은 뒤, 커밋 전) | 통과 | — | 다시 실행: `dart analyze lib test` No issues, `flutter test` 39개 통과 |
| 6차 | 8번 HANDOFF.md 내용 사실 대조 | 실패→수정 | 초안의 F1·F2·F4 설명이 PRD 기능표와 다름(기억으로 씀) | PRD 표대로 고침, F12 설명·PRD 9장 조건 추가. Dart 코드 변경 없음 → analyze/test 대상 아님 |
| 7차 | 8번 푸시 후 재확인 | 실패→수정 | HANDOFF.md에 저장소 이름을 `keyword_song_app`으로 적음, 실제는 `keyword-song-app`(푸시 출력 URL) | 로컬에서 고침, 커밋은 사용자 확인 후 |

## 생성·수정 파일

- `pubspec.yaml`: SDK `^3.13.4` → `^3.13.3`
- `pubspec.lock`: `flutter pub get`이 자동으로 바꿈 (이 PC의 `PUB_HOSTED_URL=https://pub.flutter-io.cn` 미러 주소, 전이 의존성 추가) → **커밋하지 않음**(사용자 결정)
- `analysis_options.yaml`: `flutter pub get`이 자동으로 `ios/windows/macos/linux` 제외 4줄 추가 → 커밋 1에 포함
- F3:
  - `lib/data/song_store.dart`: `updateKeywords()`, `songById()`, 공개 `keywordKey()` 추가 (`_key`는 `keywordKey`를 부름)
  - `lib/screens/song_detail_screen.dart` (새 파일): 곡 상세·키워드 수정 화면
  - `lib/screens/folder_screen.dart`: `SongCard`에 `onTap`·키 `song-<id>` 추가, 누르면 곡 상세, 저장하면 "키워드를 저장했어요" 안내 (`dart format` 적용)
  - `test/song_flow_test.dart`: F3 테스트 3개 추가
- F5·F6:
  - `lib/models/playlist.dart` (새 파일): Playlist 모델·JSON
  - `lib/data/song_store.dart`: 플레이리스트 목록·저장(`playlists_v1`)·불러오기(곡/플레이리스트 따로), `createPlaylist`·`renamePlaylist`(같은 이름·공백 거절)·`deletePlaylist`·`setPlaylistSongs`·`removeSongFromPlaylist`·`songsIn`·`keywordsIn`, 저장·갱신을 `_changed()`로 통일
  - `lib/screens/main_tabs.dart` (새 파일): 하단 탭(키워드·플레이리스트) + + 버튼 선택 창
  - `lib/screens/playlist_list_screen.dart` (새 파일): 플레이리스트 탭, 이름 입력 창(만들기·변경 공용)
  - `lib/screens/playlist_detail_screen.dart` (새 파일): 상세, 키워드 칩 필터, 빼기, 이름 변경·삭제 메뉴
  - `lib/screens/playlist_song_picker_screen.dart` (새 파일): 곡 넣기 체크 목록
  - `lib/screens/home_screen.dart`: 자체 + 버튼 제거(하단 탭으로 이동), 첫 곡 추가는 `openAddSongScreen`
  - `lib/screens/add_song_screen.dart`: `openAddSongScreen()` 공용 함수
  - `lib/screens/song_detail_screen.dart`: `openSongDetail()` 공용 함수
  - `lib/screens/folder_screen.dart`: `openSongDetail` 사용, `SongCard`에 `trailing` 추가
  - `lib/main.dart`: 첫 화면 `MainTabs`
  - `test/song_flow_test.dart`: 기존 AC2·AC3·AC5를 + → 곡 추가 순서로 수정, 테스트 10개 추가
  - `dart format`이 건드리지 않은 파일 4개(preset_keywords, song, theme, keyword_widgets)까지 바꿔서 `git checkout`으로 되돌림
- F7·F8:
  - `assets/builtin_songs.json` (새 파일): 가짜 예시 곡 10개 (`예시곡 N` / `예시 가수 X`, 미리 있는 키워드만)
  - `pubspec.yaml`: `flutter.assets`에 위 파일 등록
  - `lib/models/builtin_song.dart` (새 파일): 내장 곡 모델
  - `lib/data/song_store.dart`: `builtinSongs`, `loadBuiltinSongs()`, `search()`(모두/일부 일치, `SearchResult`·`PartialMatch`), `recommend()`, `isMine()`, `addFromBuiltin()`
  - `lib/screens/search_screen.dart` (새 파일): 검색 탭 (칩 → 바로 결과, 모두/일부 일치, 추천·내 곡에 추가)
  - `lib/screens/main_tabs.dart`: 검색 탭 추가 (탭 3개)
  - `lib/main.dart`: 시작할 때 내장 곡 목록 읽기
  - `test/song_flow_test.dart`: `newStore`에 내장 곡 인자, 검색 도우미 함수, 테스트 9개 추가
- F10·F11:
  - `lib/data/song_store.dart`: `parsePastedTitles()`, `hasSongTitled()`, `addSongs()`, `deleteSong()`(플레이리스트에서도 제거), `_nextSongId()`
  - `lib/screens/paste_songs_screen.dart` (새 파일): 붙여넣기·미리보기·공통 키워드
  - `lib/screens/main_tabs.dart`: + 선택 창에 [여러 곡 붙여넣기]
  - `lib/screens/song_detail_screen.dart`: 곡 삭제 버튼·확인 창
  - `test/song_flow_test.dart`: 테스트 7개 추가
- `AGENTS.md`: 재질문 기준 95% (이전 요청)
- `.agents/task_verification.md` (이 파일, 새 AGENTS.md 형식: 상태 줄·검수 이력 추가)
- `.agents/HANDOFF.md` (새 파일, 8번): 다른 PC 인수인계 문서
- 커밋하지 않음: `pubspec.lock`, `ios/`, `macos/`, `linux/`, `windows/`
