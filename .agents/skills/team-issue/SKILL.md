---
name: team-issue
description: 기능 추가, 버그 수정, 리팩터링, 설정·문서 작업을 저장소의 유형별 이슈 템플릿에 맞춰 작성하고, 요청받으면 GitHub 이슈로 등록한다. "이슈 써 줘", "이슈 만들어 줘"처럼 이슈를 요청할 때 불러온다. 이슈 등록은 사용자가 요청했을 때만 한다.
---

# 이슈 작성

이슈 본문은 `.github/ISSUE_TEMPLATE/`의 유형별 템플릿이 원본입니다. 템플릿의 항목을 이 스킬에 옮겨 적지 않습니다.

## 순서

1. 본문에 쓸 템플릿을 고르고 읽습니다. 애매하면 사용자에게 묻습니다.

   | 템플릿 | 쓰는 경우 |
   | --- | --- |
   | `.github/ISSUE_TEMPLATE/feat.md` | 기능 구현, 디자인 구현, 서버 API 연동 |
   | `.github/ISSUE_TEMPLATE/fix.md` | 버그 수정 |
   | `.github/ISSUE_TEMPLATE/refactor.md` | 동작을 유지하는 구조 개선, 코드 정리 |
   | `.github/ISSUE_TEMPLATE/chore.md` | 설정, 리소스 추가, 테스트, 문서, 심사 대응 |
   | `.github/ISSUE_TEMPLATE/parent.md` | PR 여러 개로 나뉘는 큰 작업(상위 이슈). 유형과 라벨은 작업 성격에 맞는 것을 고릅니다 |

2. 템플릿의 항목을 채웁니다.
   - `(선택)` 항목은 쓸 내용이 없으면 제목째 지웁니다. 남길 때는 제목에서 `(선택)`을 뺍니다.
   - 확인하지 못한 내용은 지어내지 말고 '조사 필요'로 적습니다.
   - 체크박스 칸(구현·수정 범위, 완료 기준)은 항목마다 `- [ ]`로 쓰고, 템플릿의 빈 `- [ ]` 자리는 남기지 않습니다.
3. 유형은 `docs/agents/git.md`의 유형 표에서 작업 성격에 맞는 것을 고릅니다. 제목은 그 유형의 접두어(예: `[Feat] `, `[Design] `)로 시작합니다. 템플릿의 기본 접두어와 다르면 고른 유형으로 바꿉니다.
4. 사용자가 등록까지 요청했으면 `gh issue create`로 등록합니다. 라벨은 고른 유형의 라벨과 작성자 라벨을 `docs/agents/git.md`의 표에 적힌 이름 그대로 붙입니다(`--label`을 라벨마다 한 번씩). 목록에 없는 라벨을 새로 만들지 않습니다. 등록한 이슈 링크를 보고합니다. 본문은 파일로 써서 `--body-file`로 넘기고 제목은 작은따옴표로 감싸세요. 본문을 큰따옴표 안에 직접 넣으면 백틱이나 `$(…)`가 셸 명령으로 실행됩니다. 요청이 없으면 제목과 본문만 보여 줍니다.
5. Priority와 Effort를 `docs/agents/git.md`의 "중요도와 작업량" 기준으로 정합니다. 초안을 보여 줄 때 제안 값과 이유를 함께 적고, 사용자가 확인한 값만 등록 뒤에 설정합니다. `gh issue create`에는 이 필드의 옵션이 없어 API로 설정합니다.

   ```bash
   gh api 'orgs/{owner}/issue-fields' --jq '.[] | "\(.id) \(.name)"'
   echo '{"issue_field_values":[{"field_id":<Priority id>,"value":"High"},{"field_id":<Effort id>,"value":"Low"}]}' | gh api 'repos/{owner}/{repo}/issues/<번호>/issue-field-values' -X POST --input -
   ```

6. 큰 작업이면 `docs/agents/git.md`의 "이슈 구조"대로 상위 이슈와 하위 이슈로 나눕니다. 어디까지를 하위 이슈로 나눌지는 등록 전에 사용자에게 확인합니다. 하위 이슈는 등록한 뒤 상위 이슈에 연결합니다.

   ```bash
   gh api 'repos/{owner}/{repo}/issues/<하위 번호>' --jq .id
   gh api 'repos/{owner}/{repo}/issues/<상위 번호>/sub_issues' -X POST -F sub_issue_id=<위에서 얻은 id>
   ```

   연결한 뒤 `gh api 'repos/{owner}/{repo}/issues/<상위 번호>/sub_issues' --jq '.[].number'`로 확인합니다.
