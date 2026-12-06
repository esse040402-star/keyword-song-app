---
name: effective-dart-vibecoding
description: >-
  Use this skill whenever writing, editing, refactoring, or vibe-coding Dart or
  Flutter code (*.dart), implementing new features, designing classes/widgets/APIs,
  or reviewing Dart code in this project. Enforces official Effective Dart
  guidelines (Style, Documentation, Usage, Design) and outputs a visible
  activation indicator in chat.
---

# Effective Dart Vibecoding

Dart 및 Flutter 코드를 작성, 수정, 리팩토링(바이브코딩)할 때 공식 **Effective Dart** 기준을 적극적으로 반영하기 위한 스킬입니다.

## 1. 발동 확인 표시 (필수)

이 스킬이 로드되어 적용될 때, 사용자에게 스킬이 정상 발동했음을 알 수 있도록 **채팅 응답의 첫머리(또는 작업 시작 안내)에 아래 배지를 반드시 표시**하세요:

> 🎯 **[Skill Activated: `effective-dart-vibecoding`]** Effective Dart 가이드라인(Style · Documentation · Usage · Design)을 반영하여 코드를 작성합니다.

---

## 2. 핵심 철학 (Overarching Themes)

1. **일관성 유지 (Be consistent):** 프로젝트 전반의 네이밍, 포매팅, 패턴을 일관되게 유지합니다.
2. **간결하게 작성 (Be brief):** 의미가 같다면 Dart가 제공하는 간결하고 표현력 있는 문법(문자열 보간, 화살표 함수, tear-off, collection if/for 등)을 우선 사용합니다.

---

## 3. Effective Dart 적용 체크리스트

### A. Style (스타일)
* **식별자 네이밍:**
  * `UpperCamelCase`: 클래스, enum, typedef, extension, 타입 파라미터
  * `lowerCamelCase`: 변수, 매개변수, 함수, 메서드, 상수(constant)
  * `lowercase_with_underscores`: 파일명, 디렉토리명, 패키지명, 라이브러리명, import prefix
* **Import 정렬:** `dart:` → `package:` → 상대 경로 순으로 그룹화하고 알파벳 순으로 정렬합니다.
* **포매팅:** `dart format` 규칙(2칸 들여쓰기, 80자 줄 길이 권장, 위젯 트리 등의 가독성을 위한 trailing comma 활용)을 따릅니다.

### B. Documentation (문서화)
* 공개(public) API, 클래스, 주요 메서드/필드에는 블록 주석(`/** ... */`) 대신 **`///` 문서 주석**을 작성합니다.
* 첫 문장은 마침표(`.`)로 끝나는 명확한 한 줄 요약으로 시작하고, 본문이 이어질 경우 빈 줄(`///`)로 구분합니다.
* 코드 내 심볼(클래스, 메서드, 변수 등)을 언급할 때는 대괄호(`[symbolName]`)로 감싸 링크합니다.
* 코드 자체만 보고 알 수 있는 뻔한 설명은 피하고, **왜(why)** 또는 **계약/제약 조건**을 설명합니다.

### C. Usage (사용법)
* **변수 및 상수:** 재할당하지 않는 지역 변수는 `final`, 컴파일 타임 상수는 `const`를 적극 사용합니다. 타입이 명확한 지역 변수는 타입 추론(`final`/`var`)을 사용하고, 공개 API 시그니처와 필드에는 명시적 타입을 적습니다.
* **컬렉션 & 문자열:**
  * `List()`, `Map()` 생성자 대신 리터럴(`[]`, `{}`, `<Type>{}`)을 사용합니다.
  * 빈 여부 확인은 `.length == 0` 대신 `.isEmpty` / `.isNotEmpty`를 사용합니다.
  * 문자열 연결(`+`) 대신 문자열 보간(`'$a $b'`)을 사용합니다.
* **불필요한 키워드 제거:** `new` 키워드와 (생성자 초기화 목록/이름 충돌 외의) 불필요한 `this.`를 사용하지 않습니다.
* **함수 & 비동기:**
  * 시그니처가 같은 함수를 전달할 때는 람다 대신 **tear-off**(`items.forEach(print)`)를 사용합니다.
  * `Future.then()` 체이닝보다 `async`/`await`와 `try`/`catch`를 우선 사용합니다.
  * 프로덕션 코드에 디버그용 `print()`를 남기지 않습니다.

### D. Design (설계)
* **명확하고 중복 없는 네이밍:** 클래스나 매개변수 맥락에서 이미 드러나는 단어를 메서드 이름에 반복하지 않습니다.
* **Getter vs Method:** 부수 효과가 없고 빠르게 계산되는 속성 접근은 `getter`로, 부수 효과가 있거나 연산 비용이 큰 작업은 `method`로 정의합니다.
* **불변성(Immutability)과 단순성:** 가능하면 `final` 필드와 `const` 생성자를 사용하여 불변 객체/위젯으로 설계하고, 단일 책임 원칙에 따라 작게 분리합니다.
* **매개변수 설계:** 매개변수가 많거나 선택적일 때는 명명된 매개변수(`{required ..., ...}`)를 사용하여 호출부 가독성을 높입니다.

---

## 4. 작업 후 검증

Dart 코드를 작성하거나 수정한 뒤에는 가능한 경우 `dart analyze`(또는 `flutter analyze`)를 실행하여 Effective Dart 및 프로젝트의 `analysis_options.yaml` 린트 규칙 위반이 없는지 확인합니다.
