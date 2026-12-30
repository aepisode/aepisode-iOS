# 애피소드 iOS

> 오늘 있었던 실랑이 한 줄이, 우리 아이가 주인공인 동화가 됩니다.

애피소드는 보호자가 오늘 아이와 있었던 일을 한 줄 적으면, 아이가 주인공인 2~3분짜리 동화를 만들어 주는 iOS 앱입니다. 동화에는 그림과 음성, 그리고 아이가 직접 고르는 갈림길이 하나 들어 있어서, 아이가 고른 행동에 따라 결말이 달라집니다.

<br/>

## 주요 기능

- **Apple 로그인**: 별도 회원가입 없이 Apple 계정으로 시작합니다.
- **동화 만들기**: 아이의 별명, 나이, 오늘 있었던 일을 적으면 AI가 동화를 만듭니다.
- **갈림길이 있는 동화 보기**: 그림과 낭독으로 동화를 보고, 갈림길에서 아이가 고른 선택에 따라 결말이 이어집니다.
- **마이페이지**: 프로필과 아이 정보 관리, 별 내역, 약관과 개인정보 처리방침을 확인합니다.

<br/>

## 두 사람 : iOS Developers

> 팀 이름은 **성시경**입니다. 성환의 **성**, 시언의 **시**, 그리고 두 사람이 만났으니 **경**축의 **경**.
> 둘이서 만드는 앱이라 첫 곡은 역시 「두 사람」입니다.

| <img src="https://github.com/limtjdghks.png" width="160"/> | <img src="https://avatars.githubusercontent.com/u/200627004?s=320&u=19f08dfbd8a1dc76740ab568f677578015e2ee01&v=4" width="160"/> |
| :---: | :---: |
| **임성환** · 성<br/>[@limtjdghks](https://github.com/limtjdghks) | **전시언** · 시<br/>[@siiooin](https://github.com/siiooin) |
| `메인` `동화 모음` `동화 재생` `별 사용 내역` | `동화 생성` `설정` `로그인` `온보딩` |

### 담당 기능

| 담당 | 화면 | 기능 |
| --- | --- | --- |
| 성환 | 메인 | 홈 화면, 각 기능으로 이동 |
| | 동화 모음 | 만든 동화 목록 보기 |
| | 동화 재생 | 그림과 낭독으로 동화 보기, 갈림길 선택 |
| | 별 사용 내역 | 별 적립·사용 내역 보기 |
| 시언 | 동화 생성 | 고민 입력, 시나리오 보기 및 내용 수정 |
| | 설정 | 내 정보 관리, 아이 정보 관리, 이용 약관, 개인정보 처리방침, 개인정보 동의와 철회, 회원 탈퇴 |
| | 로그인 및 온보딩 | Apple 로그인 흐름, 첫 실행 온보딩 |

<br/>

## 내게 오는 길 : Tech Stack

| 구분 | 기술 | 고른 이유 |
| --- | --- | --- |
| UI | SwiftUI + Observation(`@Observable`) | 짧은 일정 안에 화면을 빠르게 만들고 고칠 수 있습니다. |
| 최소 지원 버전 | iOS 17 | `@Observable`을 쓸 수 있는 버전이고, iPhone XS·XR 이후 기기를 지원합니다. |
| 비동기 | Swift Concurrency (async/await, actor) | 완료 핸들러와 Combine 대신 씁니다. 콜백이 중첩되지 않아 위에서 아래로 읽힙니다. |
| 아키텍처 | Clean Architecture + MVVM | 계층마다 책임을 나눠 화면이나 서버가 바뀌어도 핵심 규칙이 흔들리지 않습니다. |
| 서버 통신 | Alamofire | 토큰이 만료됐을 때 재발급 요청이 겹치지 않게 막고, 기다리던 요청을 이어서 보내 줍니다. |
| 그림 로딩 | Kingfisher | 동화 장면 그림과 썸네일을 캐시해 두어 다시 볼 때 빠르게 띄웁니다. |
| 로컬 DB | SQLiteData | 앱 데이터를 기기에 저장합니다. |
| 로그인 | Sign in with Apple | 외부 SDK 없이 쓸 수 있고, 소셜 로그인을 더할 때 필요한 심사 조건도 미리 채웁니다. |
| 테스트 | Swift Testing | 동화 생성 상태, 갈림길, 로그인처럼 규칙이 중요한 기능을 자동으로 검사합니다. |
| 포맷 | SwiftFormat | 들여쓰기와 줄바꿈은 도구에 맡기고, 리뷰는 내용에 집중합니다. |

- 개발 환경: Xcode 27, Swift 6.4 도구 (Swift 5 언어 모드, MainActor 기본 격리)
- 구조나 기술을 왜 골랐는지는 [`docs/decisions`](docs/decisions)에 결정 문서로 남깁니다.

<br/>

## 우린 제법 잘 어울려요 : Convention

### Code Convention

이름 짓기는 [Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/)를 따르고, 코드 모양은 저장소의 `.swiftformat` 설정으로 맞춥니다. SwiftUI 코드에서 헷갈리는 부분은 [Airbnb Swift Style Guide](https://github.com/airbnb/swift)를 참고하되, 아래 우리 규칙이 우선합니다.

**이름 짓기**

| 규칙 | 예시 |
| --- | --- |
| 선언한 곳보다 쓰는 곳에서 읽었을 때 뜻이 분명하게 짓습니다. | `stories.remove(at: 0)` |
| 타입은 UpperCamelCase, 변수와 함수는 lowerCamelCase로 씁니다. | `Story`, `fetchStory()` |
| 타입 이름보다 역할로 짓고, 없어도 뜻이 통하는 단어는 뺍니다. | `title`, `remove(story)` |
| Bool은 참과 거짓으로 읽히게 짓습니다. | `isEmpty`, `isLoading` |
| 약어는 대소문자를 통일합니다. | `userID`, `urlString` |
| 파일 이름은 타입 이름과 맞추고 역할을 끝에 붙입니다. | `StoryListView`, `StoryListViewModel`, `StoryRepository` |

**코드 작성**

| 규칙 | 예시 |
| --- | --- |
| 강제 언래핑(`!`), `try!`, `as!`는 쓰지 않습니다. | `if let story`, `try await` |
| 밖에서 쓰지 않는 것은 `private`, 밖에서 읽기만 하는 것은 `private(set)`으로 둡니다. | `private let repository` |
| 조건이 맞지 않으면 `guard`로 먼저 빠져나갑니다. | `guard let story else { return }` |
| 값을 돌려주는 함수와 계산 프로퍼티는 한 줄이어도 `return`을 씁니다. (`@ViewBuilder`와 한 줄 클로저는 생략) | `var isEmpty: Bool { return stories.isEmpty }` |
| 비동기 코드는 async/await로 씁니다. | `let story = try await repository.fetchStory(id: storyID)` |
| 주석에는 코드만 봐서는 알 수 없는 이유와 제약만 적습니다. | `// 화면이 사라져 취소된 요청은 실패로 보여 주지 않는다.` |
| 미룬 일은 이슈 번호와 함께 적습니다. | `// TODO(#12): 서버 API가 나오면 샘플 데이터 교체` |

```swift
// 피할 예: 강제 언래핑, 중첩 if, 타입 이름을 반복한 매개변수
func getStory(storyIDString: String?) -> Story? {
    if let storyIDString {
        if !stories.isEmpty {
            return storiesByID[storyIDString]!
        }
    }
    return nil
}

// 좋은 예: 역할 이름, guard 조기 탈출, 안전한 옵셔널 반환
private func story(for storyID: String?) -> Story? {
    guard let storyID, !stories.isEmpty else {
        return nil
    }
    return storiesByID[storyID]
}
```

### Type

커밋, 브랜치, 이슈·PR 제목에 같은 유형을 쓰고, 이슈와 PR에는 같은 이름의 라벨을 붙입니다.

| 유형 | 라벨 | 쓰는 경우 |
| --- | --- | --- |
| `feat` | ✨ Feat | 기능 구현 |
| `fix` | 🔧 Fix | 버그 수정 |
| `refactor` | 🛠️ Refactor | 코드 개선 |
| `design` | 🎨 Design | 디자인 구현 및 수정 |
| `network` | 🌐 Network | 서버 API 연동 |
| `asset` | 🗂️ Asset | 이미지, 폰트, 색상 등 리소스 추가 |
| `test` | 🧪 Test | 테스트 추가 및 수정 |
| `docs` | 📋 Docs | README 등의 문서 수정 |
| `chore` | ⚙️ Chore | 패키지 업데이트, 빌드 등 프로젝트 설정 |
| `release` | 🚀 Release | 앱스토어 심사 제출 및 반려 대응 |

작성자 라벨도 함께 붙입니다: `🦊 성환`, `🦦 시언`

### Commit · Branch · Issue · PR

| 대상 | 형식 | 예시 |
| --- | --- | --- |
| 커밋 | `type: 한글 설명 (#이슈 번호)` | `feat: 동화 생성 화면 추가 (#12)` |
| 브랜치 | `type/이슈 번호-짧은-설명` | `feat/12-story-viewer` |
| 이슈 · PR 제목 | `[Type] 한글 설명` | `[Feat] 동화 생성 화면 추가` |

- 커밋과 브랜치의 유형은 소문자, 이슈와 PR 제목은 첫 글자를 대문자로 대괄호 안에 씁니다.
- PR 하나로 끝나는 작업은 이슈 하나로, 큰 작업은 상위 이슈 아래에 하위 이슈를 나눕니다. 브랜치와 PR은 하위 이슈 번호로 만듭니다.
- PR 본문은 [PR 템플릿](.github/pull_request_template.md)을 채우고, 검증 항목에는 실제로 실행한 명령과 결과만 적습니다.

<br/>

## 거리에서 : Git Flow

`develop` 브랜치 없이 `main`에 개발 내용을 모으고, 앱스토어에 제출할 때만 배포 브랜치를 만듭니다. 둘이서 빠르게 작업하니까 브랜치 단계를 줄여 충돌과 관리 부담을 덜었습니다.

| 브랜치 | 역할 |
| --- | --- |
| `main` | 개발 내용을 모으는 기본 브랜치. 직접 push하지 않고 PR로만 합칩니다. |
| `<type>/<이슈 번호>-<설명>` | 이슈 하나를 작업하는 브랜치 |
| `release/v<버전>` | 앱스토어 심사에 내는 브랜치. 수정도 PR로만 반영합니다. |

1. 이슈를 만듭니다.
2. 최신 `main`에서 작업 브랜치를 만듭니다.
3. 기능을 구현하고 커밋합니다.
4. `scripts/test.sh`로 테스트하고 빌드를 확인합니다.
5. PR을 올리고 서로 리뷰합니다.
6. **스쿼시 병합**합니다. 병합한 브랜치에서 이어서 작업하지 않고, `main`에서 새 브랜치를 만듭니다.

<br/>

## 너의 모든 순간 : Foldering

클린 아키텍처의 계층으로 먼저 나누고, 그 안에서 기능별로 나눕니다. 모듈 분리 없이 폴더로 구분합니다.

```
aepisode-iOS
├── aepisode
│   ├── App                 # 앱 진입점, DIContainer (Presentation과 Data를 잇는 유일한 곳)
│   ├── Presentation        # View, ViewModel
│   │   ├── Root            # RootView, AppRoute (화면 이동을 한 곳에서 관리)
│   │   ├── Auth            # 로그인
│   │   ├── Onboarding      # 온보딩
│   │   ├── Main            # 메인
│   │   ├── StoryCreation   # 동화 만들기
│   │   ├── Story           # 동화 목록, 동화 재생
│   │   ├── Star            # 별 내역
│   │   ├── MyPage          # 마이페이지, 프로필·아이 관리, 약관
│   │   ├── Settings        # 설정
│   │   └── Preview         # Xcode 미리보기용 코드
│   ├── Domain              # Entity, Repository 프로토콜, UseCase
│   │   └── Story
│   ├── Data                # DTO, Repository 구현, 서버 API, 로컬 DB
│   │   ├── Database
│   │   └── Story
│   └── Resources           # 이미지, 색상
├── aepisodeTests           # 단위 테스트 (Swift Testing)
├── config                  # xcconfig (개인 서명 설정은 Local.xcconfig)
├── docs                    # 결정 문서, 에이전트 지침 세부 문서
└── scripts                 # 테스트 실행 스크립트
```

### 계층 규칙

```
Presentation ──▶ Domain ◀── Data
                   ▲
                  App (DIContainer에서 조립)
```

- 의존성 방향은 `Presentation → Domain ← Data`로 유지합니다.
- `Domain`은 다른 계층과 UI·네트워크 프레임워크를 참조하지 않습니다. 순수 Swift라 화면이나 서버 없이도 단위 테스트를 빠르게 돌릴 수 있습니다.
- DTO는 `Data` 밖으로 넘기지 않습니다. 서버 응답 형식이 바뀌어도 `Data` 안의 변환 코드만 고치면 됩니다.
- `Presentation`은 `Data`의 타입을 직접 쓰지 않고, 구현체는 `App`의 `DIContainer`가 연결합니다. 테스트할 때 가짜 저장소로 바꾸기 쉽습니다.
- Alamofire는 `Data`에서만 import합니다.
- 화면을 추가할 때는 `AppRoute`에 case를 더하고 `RootView`의 `destination(for:)`에 연결합니다. 다른 화면에서 `NavigationStack`을 새로 만들지 않습니다.

### 새 파일 둘 곳

| 만들려는 파일 | 둘 폴더 | 파일 이름 예시 |
| --- | --- | --- |
| 새 화면과 상태 관리 | `aepisode/Presentation/<기능>` | `StoryListView.swift`, `StoryListViewModel.swift` |
| 핵심 모델, 저장소 프로토콜, 규칙이 있는 로직 | `aepisode/Domain/<기능>` | `Story.swift`, `StoryRepository.swift`, `CreateStoryUseCase.swift` |
| DTO, 서버 요청, 저장소 구현 | `aepisode/Data/<기능>` | `StoryDTO.swift`, `SampleStoryRepository.swift` |
| 화면과 데이터 계층을 잇는 조립 코드 | `aepisode/App` | `DIContainer.swift` |
| 단위 테스트 | `aepisodeTests` | `CreateStoryUseCaseTests.swift` |

<br/>

## 처음처럼 : Getting Started

```bash
git clone https://github.com/aepisode/aepisode-iOS.git
cd aepisode-iOS
open aepisode.xcodeproj
```

- 외부 의존성(SQLiteData, Alamofire, Kingfisher)은 Xcode가 Swift Package Manager로 자동으로 내려받습니다.
- 처음 빌드할 때 매크로 승인 창이 뜨면 Xcode에서 **Trust & Enable**을 눌러 주세요.
- 실기기에서 실행하려면 `config/Local.xcconfig.example`을 `config/Local.xcconfig`로 복사하고 팀 ID와 번들 ID 접미사를 채웁니다. 시뮬레이터는 그대로 실행됩니다.
- 포맷터는 `brew install swiftformat`으로 설치합니다.

```bash
scripts/test.sh                                              # 전체 테스트
scripts/test.sh -only-testing:aepisodeTests/<Suite>/<test>   # 일부 테스트
```

<br/>

## 서버와 맞출 것

앱이 먼저 정해 구현한 기준입니다. 서버 기준이 정해지면 앱을 맞추고 이 표에서 지웁니다.

| 항목 | 지금 앱의 기준 | 서버와 확인할 것 | 고칠 곳 |
| --- | --- | --- | --- |
| 고민의 전화번호 형식 (#76) | 휴대폰(010·011·016~019), 지역번호, 070, 050 계열과 `+82` 표기를 막습니다. 구분자는 하이픈(비슷한 줄표 포함)·공백·점을 인식하고 없어도 됩니다. 1588 같은 대표번호는 막지 않습니다. | 막을 번호의 종류와 구분자 | `WorryIssue` |
| 고민의 글자 수 (#76) | 최소 5자는 공백을 모두 빼고, 최대 300자는 앞뒤 공백만 빼고 셉니다. 이모지는 하나를 1자로 셉니다. | 중간 공백과 이모지를 세는 방법 | `WorryIssue` |

<br/>

## 잘 지내나요 : AI와 함께 일하기

두 사람 모두 AI 코딩 에이전트와 함께 작업합니다. 에이전트가 같은 규칙을 따르도록 저장소에 공용 지침을 둡니다.

| 경로 | 내용 |
| --- | --- |
| [`AGENTS.md`](AGENTS.md) | 모든 에이전트가 따르는 공용 지침의 원본 |
| [`CLAUDE.md`](CLAUDE.md) | Claude Code용 진입점 (`AGENTS.md`를 불러옴) |
| `.claude/rules` | 계층별(Presentation, Domain, Data)·품질 규칙 |
| `.agents/skills` | 작업 절차(`team-task`), 커밋, PR, 이슈 스킬 |
| `.agents/agents` | 코드 리뷰어, 보안 리뷰어 하위 에이전트와 참고 지식 |
| `.agents/hooks` | 편집 후 포맷, 비밀 값 차단 훅 |

<br/>

---

<p align="center">SOPT 39기 APPJAM · 팀 성시경</p>
