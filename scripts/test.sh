#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

pick_iphone() {
    xcrun simctl list devices available | grep 'iPhone' | grep -F "$1" \
        | grep -oE '[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}' | head -1
}

# 기기를 지정하지 않으면 xcodebuild가 "My Mac"을 골라 서명 팀이 없는 환경에서 실패한다.
udid=$(pick_iphone '(Booted)')
[ -n "$udid" ] || udid=$(pick_iphone 'iPhone')
if [ -z "$udid" ]; then
    echo "사용할 수 있는 iPhone 시뮬레이터가 없습니다. Xcode에서 iOS 시뮬레이터를 설치하세요." >&2
    exit 1
fi

# 부팅이 끝나기 전에 테스트를 시작하면 앱 실행이 Busy 오류로 거절된다.
xcrun simctl bootstatus "$udid" -b >/dev/null

# 한국 시간대로 두면 한국 시간 대신 기기 시간대를 쓰는 버그가 있어도 테스트가 통과한다.
export TEST_RUNNER_TZ="${TEST_RUNNER_TZ:-UTC}"

# worker를 1로 두지 않으면 시뮬레이터 복제본이 생겨 앱 실행이 Busy 오류로 거절될 수 있다.
# NO로 끄면 Swift Testing의 병렬 실행까지 꺼져 상태를 공유하는 테스트의 문제가 드러나지 않는다.
exec xcodebuild test -project aepisode.xcodeproj -scheme aepisode \
    -destination "platform=iOS Simulator,id=$udid" \
    -parallel-testing-enabled YES -parallel-testing-worker-count 1 "$@"
