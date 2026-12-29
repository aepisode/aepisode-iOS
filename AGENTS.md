# aepisode-ios 에이전트 지침

이 문서는 팀원이 쓰는 AI 코딩 에이전트가 함께 따르는 저장소 공용 지침의 원본입니다. 매 작업에 필요한 내용만 두고, 세부 규칙은 아래 "더 읽을 문서"로 나눴습니다. 팀 규칙을 바꾸려면 이 파일이나 해당 문서를 PR로 고치세요.

## 프로젝트 개요

엄마가 오늘의 실랑이를 한 줄 적으면 아이가 주인공인 2~3분 동화(그림·음성·갈림길 1개)를 만들어 주는 iOS 앱입니다.

- Swift 6.4 도구(Swift 5 언어 모드, MainActor 기본 격리), Xcode 27
- SwiftUI + Observation(@Observable), 최소 iOS 17
- Swift Concurrency(async/await, actor). 완료 핸들러와 Combine 대신 사용
- 클린 아키텍처(Presentation → Domain ← Data). 모듈 분리 없이 폴더로 구분

사용자에게 한국어로 응답하고, 코드 식별자·파일 경로·기술 용어는 원래 표기를 유지하세요.

## 저장소 구조

| 경로 | 역할 |
| --- | --- |
| `aepisode/App` | 앱 진입점과 DIContainer 조립. Presentation과 Data를 연결하는 유일한 곳 |
| `aepisode/Presentation` | 화면 계층. View와 ViewModel. Domain만 참조 |
| `aepisode/Domain` | 중심 계층. Entity, Repository 프로토콜, UseCase. 다른 계층과 UI·네트워크 프레임워크를 참조하지 않음 |
| `aepisode/Data` | 데이터 계층. DTO, Repository 구현, 서버 API와 로컬 저장소. Domain만 참조 |
| `aepisode/Resources` | 에셋 |

## 주요 명령

| 명령 | 용도 |
| --- | --- |
| `scripts/test.sh` | 전체 테스트 1회 실행. 켜져 있는 iPhone 시뮬레이터를, 없으면 설치된 첫 iPhone 시뮬레이터를 골라 테스트합니다 |
| `scripts/test.sh -only-testing:aepisodeTests/<Suite>/<test>` | 일부 테스트만 실행 |
| `xcodebuild -project aepisode.xcodeproj -scheme aepisode -destination 'generic/platform=iOS Simulator' build` | 빌드 |
| `node --test '.agents/hooks/test/*.test.mjs'` | 훅 테스트. 훅 스크립트나 훅 설정, 비밀 값 파일 목록(아래 "읽지 않는 경로", `.gitignore`)을 바꿨을 때 실행 |
| `brew install swiftformat` | 포매터 준비. 수정 후 포맷 훅은 swiftformat이 필요합니다. Swift 파일을 고치기 전에 설치되어 있는지 확인하고, 없으면 사용자에게 설치할지 물은 뒤 허락받았을 때만 실행하세요 |

- 앱의 외부 의존성은 SQLiteData(로컬 DB), Alamofire(서버 통신, `aepisode/Data`에서만 import), Kingfisher(그림 로딩·캐시)이고, Xcode가 자동으로 내려받습니다. 처음 빌드하거나 버전이 바뀌어 매크로 승인 오류가 나면, 사람이 Xcode에서 빌드해 오류를 누르고 Trust & Enable을 선택해야 합니다. 에이전트는 `-skipMacroValidation`으로 건너뛰지 말고 사용자에게 알리세요.
- 매크로는 빌드할 때 Mac에서 실행되는 코드입니다. 승인하기 전에 (1) `StructuredQueriesMacros`, `StructuredQueriesSQLiteMacros`, `PerceptionMacros`, `DependenciesMacrosPlugin` 중 하나인지, (2) `Package.resolved`가 `main`과 같거나 의도한 버전 변경인지 확인하세요. 하나라도 아니면 승인하지 말고 팀에 알리세요.
- 에이전트 훅은 Node.js가 필요합니다(`node --version`으로 확인).
- Swift 코드나 프로젝트 설정을 바꿨으면 작업을 마치기 전에 전체 테스트(`scripts/test.sh`)와 빌드를 모두 실행하세요. 문서만 바꿨으면 가리키는 경로와 형식을 확인하는 것으로 대신합니다.
- 표에 없는 명령으로 바꿔 실행하지 마세요. 명령이 실패하면 다른 명령을 추측하기 전에 실패 내용을 보고하세요.

## 행동 경계

자율 수준: **표준**. 로컬 파일 수정과 테스트는 자유롭게 합니다. 커밋·푸시·PR은 사람이 요청했을 때만 합니다.

### 항상 (Always)

- 고치기 전에 관련 코드와 지시 문서를 읽으세요.
- 바꾼 범위의 테스트와 검사를 실행하세요.
- 실행한 명령과 결과를 그대로 보고하세요. 실행하지 않은 검사를 통과로 보고하지 마세요.

### 먼저 묻기 (Ask first)

- 커밋, 푸시, PR·이슈 생성. 요청받지 않았으면 하지 말고 제안만 하세요. 요청받은 단계는 다시 묻지 않고 진행합니다("커밋해 줘"는 커밋까지, "PR 올려 줘"는 push와 PR 생성까지). 문서를 남길지 묻는 것만 예외입니다(`docs/agents/docs.md`의 "문서로 남길 때").
- 병합, 브랜치 삭제, 강제 푸시, `git reset --hard`, `git rebase`. 매번 따로 승인받습니다.
- 의존성 추가·삭제·버전 변경
- 공개 API, 데이터베이스 스키마, 빌드·배포 설정 변경

### 하지 않기 (Never)

- 비밀 값(토큰, API 키, 비밀번호)을 읽거나 출력하거나 커밋하지 마세요.
- `main` 브랜치에 직접 커밋하지 마세요.
- 테스트를 지우거나 건너뛰게 바꿔서 검사를 통과시키지 마세요.

### 읽지 않는 경로

아래 경로의 파일은 열거나 검색하지 마세요. 셸 명령(`cat`, `grep` 등)으로 읽는 것도 포함합니다. 작업에 꼭 필요하면 이유를 말하고 사람에게 확인받으세요.

`.env*`, `*.pem`, `*.key`, `*.p12`, `*.p8`, `.npmrc`, `*.mobileprovision`, `Secrets.xcconfig`, `GoogleService-Info.plist`

비밀 값을 담는 설정 파일은 이름을 `Secrets.xcconfig`로 두세요. 다른 이름의 파일에 비밀 값을 넣으면 차단 목록에 걸리지 않습니다.

## 자료 조사

아래 내용은 기억에 기대지 말고 웹 검색으로 최신 자료를 확인하세요.

- API(Apple 프레임워크, 서버·외부 서비스), 정책(App Store 심사 지침, 외부 서비스 약관), 법·규제
- 라이브러리와 도구의 버전: 의존성을 추가하거나 올릴 때 최신 버전, 지원하는 최소 iOS, 릴리스 노트의 변경 사항
- 원인을 모르는 빌드·실행 오류: 추측으로 고치기 전에 오류 메시지로 알려진 문제인지 먼저 찾아보세요.

조사한 내용은 이렇게 다루세요.

- 공식 문서와 원문을 먼저 보고, 출처 링크와 문서의 날짜·버전을 함께 적으세요. 자료끼리 다르면 더 최신인 공식 자료를 따르고 다른 점을 알리세요.
- 검색으로 확인하지 못한 내용은 사실처럼 쓰지 말고 "확인 못 함"으로 표시하세요.

## 작업 절차와 스킬

코드나 설정을 바꾸는 작업을 시작하기 전에 `team-task` 스킬을 불러와 그 절차를 따르세요. 질문에 답하거나 코드를 읽기만 하는 일에는 쓰지 않습니다. 스킬 원본은 `.agents/skills/<이름>/SKILL.md`입니다.

| 스킬 | 언제 쓰는지 |
| --- | --- |
| `team-task` | 코드 작성, 파일 수정, 설정 변경처럼 저장소의 결과물을 바꾸는 작업을 시작할 때 |
| `commit` | 사용자가 커밋을 요청했을 때 |
| `pr` | PR 제목과 본문을 쓰거나, 요청받아 PR을 만들 때 |
| `team-issue` | 이슈를 쓰거나, 요청받아 GitHub 이슈를 등록할 때 |
| `aepisode-context` | 기능 구현 계획, 정책 변경, 테스트 설계, 코드 리뷰에서 서비스 요구사항이나 정책을 확인할 때 |

구현과 검증이 끝난 변경의 리뷰는 읽기 전용 하위 에이전트 `code-reviewer`(`.agents/agents/code-reviewer.md`)에게 목표·범위·완료 기준·검증 결과와 함께 맡기세요.
보안에 민감한 변경은 사용자가 요청하거나 승인하면 읽기 전용 `security-reviewer`(`.agents/agents/security-reviewer.md`)에게도 맡깁니다(조건은 `team-task` 스킬 "6. 리뷰").

## 더 읽을 문서

아래 상황이 되면 해당 문서를 먼저 읽고 따르세요. Claude Code는 `.claude/rules/`의 문서를 해당 파일을 다룰 때 자동으로 불러오지만, 그 밖의 문서와 Codex에서는 직접 열어야 합니다.

| 상황 | 문서 |
| --- | --- |
| `aepisode/Presentation`의 Swift 파일을 만들거나 고칠 때 | `.claude/rules/presentation.md` |
| `aepisode/Domain`의 Swift 파일을 만들거나 고칠 때 | `.claude/rules/domain.md` |
| `aepisode/Data`의 Swift 파일을 만들거나 고칠 때 | `.claude/rules/data.md` |
| Swift 코드를 작성·수정하거나 리뷰할 때(테스트 기준, 리뷰 체크리스트, 주석, 코드 구조, 코드 스타일) | `.claude/rules/quality.md` |
| Swift 동시성 코드(async/await, actor, `Task`, 액터 격리)를 쓰거나 리뷰할 때 | `.agents/agents/knowledge/mobile/swift-concurrency.md` |
| SwiftUI 화면의 상태·내비게이션·URL 진입을 만들거나 리뷰할 때 | `.agents/agents/knowledge/mobile/swiftui-state.md` |
| 테스트를 쓰거나, 테스트·빌드 실패를 보거나, 서명·capability를 다룰 때 | `.agents/agents/knowledge/mobile/ios-testing-build.md` |
| 토큰·개인정보·앱 데이터를 저장하는 코드(Keychain, UserDefaults, SQLiteData)를 쓰거나 리뷰할 때 | `.agents/agents/knowledge/mobile/ios-data-security.md` |
| 커밋, 브랜치, 이슈, PR을 만들 때 | `docs/agents/git.md` |
| 기능 구현, API 연동, 구조·기술 선택과 관련된 작업을 시작할 때 | `docs/agents/docs.md`의 "문서 목록"에서 관련 명세·가이드·조사 문서를, `rg '^# ' docs/decisions`로 나온 제목에서 관련 결정 문서를 찾아 읽기. 기존 문서와 다르게 가야 하면 먼저 알리세요 |
| 구현하거나 리뷰할 기능의 서비스 요구사항·정책을 확인할 때 | `aepisode-context` 스킬로 조회한 공통 기획 명세. 비공개 원문이므로 공개 이슈·PR·코드·문서에 옮기지 마세요 |
| 작업 중 다른 기능의 코드를 쓰거나 고치는데 왜 이런 구조인지 코드만으로 알 수 없을 때 | 추측하지 말고 `docs/decisions/`에서 그 타입·파일·폴더 이름을 검색해(예: `rg AppNavigation docs/decisions`) 나온 결정 문서 |
| 문서를 새로 쓰거나 옮기거나 지울 때 | `docs/agents/docs.md`(무엇을 저장소에 두는지, 폴더, 형식) |
| 훅이 작업을 막았을 때, 지침·훅·개인 설정을 고칠 때 | `docs/agents/harness.md` |

구조나 기술을 골랐거나 문서로 남길 내용이 생기면 `docs/agents/docs.md`의 "문서로 남길 때"를 따르고, 코드를 바꿔 기존 문서와 어긋나게 되면 같은 PR에서 그 문서를 고치세요. 공개 저장소이므로 비밀 값, 개인 정보, 공개하면 안 되는 기획 내용은 문서에 적지 마세요.
