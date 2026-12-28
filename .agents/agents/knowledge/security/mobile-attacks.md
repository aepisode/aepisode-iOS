# iOS 앱 공격 경로

- 상태: 확정
- 확인일: 2026-12-26(Info.plist 위치), 2026-12-20(나머지)
- 출처: https://developer.apple.com/documentation/xcode/defining-a-custom-url-scheme-for-your-app , https://www.rfc-editor.org/rfc/rfc8252 , https://developer.apple.com/documentation/bundleresources/information-property-list/nsapptransportsecurity/nsallowsarbitraryloads , https://developer.apple.com/documentation/bundleresources/information-property-list/nsapptransportsecurity/nsallowslocalnetworking , https://developer.apple.com/documentation/foundation/urlsessionconfiguration/httpadditionalheaders , https://developer.apple.com/documentation/os/generating-log-messages-from-your-code

어디에 저장하고 Keychain 등급을 어떻게 고르는지는 `.agents/agents/knowledge/mobile/ios-data-security.md`가 원본입니다. 이 문서는 지적할 것과 오탐만 다룹니다.

## 저장

- 지적: 토큰, 비밀번호, 개인 키를 UserDefaults, `@AppStorage`, 평문 파일, 로컬 DB에 새로 저장합니다(기본 Medium).
- 지적: Keychain 항목에서 `…ThisDeviceOnly`를 빼 다른 기기로 옮겨지게 바꿉니다.
- 아이 이름과 사연이 남는 로컬 캐시와 임시 파일도 저장 경로로 봅니다.
- 오탐: 비민감 설정값, 백그라운드에서 읽어야 해서 쓴 `AfterFirstUnlock`.

## 딥링크와 URL 스킴

- custom scheme은 다른 앱도 등록할 수 있고 어느 앱이 열릴지 정해져 있지 않습니다. 로그인 링크나 비밀번호 재설정 토큰을 custom scheme으로 받으면 High 후보입니다. OAuth code는 PKCE가 있으면 가로채도 쓸 수 없습니다. 유니버설 링크는 도메인 검증으로 열릴 앱이 정해져 가로채기가 훨씬 어렵습니다.
- 링크 값으로 확인 없이 상태를 바꾸거나(삭제, 결제, 계정 변경), 링크에 담긴 URL을 검증 없이 열면 지적합니다.
- 링크를 받는 `onOpenURL`에서 `URLComponents`로 파싱하고 허용한 경로만 처리하는지 봅니다.
- 오탐: 화면 이동만 하는 링크, 서버가 다시 검증하는 id.

## 네트워크

- `NSAllowsArbitraryLoads`는 `NSExceptionDomains`에 없는 모든 도메인의 ATS를 끕니다. 켜졌으면 평문 HTTP로 토큰이나 개인정보가 오가는 주소가 코드에 있는지 봅니다. 같은 곳에 `NSAllowsArbitraryLoadsInWebContent`, `NSAllowsArbitraryLoadsForMedia`, `NSAllowsLocalNetworking` 중 하나라도 있으면 이 키는 무시됩니다. ATS 예외와 URL 스킴은 빌드 설정만으로 넣을 수 없으므로 `config/Info.plist`와 `INFOPLIST_FILE` 빌드 설정, 새로 추가된 `*.plist`를 함께 봅니다. 지금 `config/Info.plist`에는 서버 주소(`APIBaseURL`)만 있습니다.
- `URLSession` delegate에서 서버 신뢰(`serverTrust`)를 평가하지 않고 `.useCredential`로 통과시키면 High 후보입니다.
- 서버가 준 URL(그림, 음성)에 토큰이 함께 나가지 않는지 봅니다. `httpAdditionalHeaders`나 공용 요청 코드로 모든 요청에 토큰을 붙이거나, 리다이렉트 처리에서 `Authorization`을 새 요청에 복사하면 다른 도메인으로 나갑니다.
- 오탐: 로컬 개발용 `NSAllowsLocalNetworking`, 인증서 피닝이 없다는 것만으로의 지적.

## 로그

- `Logger`는 동적 문자열을 기본으로 가리지만 숫자와 Bool은 그대로 남깁니다. 토큰이나 개인정보에 `privacy: .public`을 붙이면 지적합니다.
- `print`와 `NSLog`에는 값을 골라 가리는 기능이 없으므로 토큰이나 개인정보를 넘기면 지적합니다. 오류 수집 도구로 요청 본문이나 사용자 입력을 보내는 것도 같은 기준으로 봅니다.

웹뷰를 쓰게 되면 JS 브리지와 토큰 주입 기준을 이 문서에 추가합니다.
