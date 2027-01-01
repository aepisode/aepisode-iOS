//
//  StoryCreationTests.swift
//  aepisodeTests
//
//  Created by sieon on 12/29/26.
//

@testable import aepisode
import Testing

struct WorryIssueTests {
    @Test(arguments: ["", "   ", "\n \t"])
    func 빈칸이면_내용을_요청한다(text: String) {
        #expect(WorryIssue(in: text) == .empty)
    }

    @Test(arguments: ["양치", "가나다라", "가 나 다 라 "])
    func 공백을_빼고_5자보다_짧으면_부족하다(text: String) {
        #expect(WorryIssue(in: text) == .tooShort)
    }

    @Test func 공백을_빼고_5자면_충분하다() {
        #expect(WorryIssue(in: "가 나 다 라 마") == nil)
    }

    @Test func 앞뒤_공백을_빼고_300자까지_쓸_수_있다() {
        let text = String(repeating: "가", count: 300)

        #expect(WorryIssue(in: text) == nil)
        #expect(WorryIssue(in: " \(text)\n") == nil)
        #expect(WorryIssue(in: text + "나") == .tooLong(excess: 1))
        #expect(WorryIssue(in: text + "나다") == .tooLong(excess: 2))
    }

    @Test(arguments: [
        "010-0000-0000", "01000000000", "010 0000 0000", "010.0000.0000", "010 - 0000 - 0000", "011-000-0000",
        "02-000-0000", "0200000000", "(02) 0000-0000", "031-000-0000", "064)000-0000", "070-0000-0000",
        "+82 10-0000-0000", "+821000000000", "+82 (0)10-0000-0000", "+82-2-000-0000",
        "(+82) 10-0000-0000", "+82 (0) 10-0000-0000", "0507-0000-0000", "0505-000-0000", "050700000000",
        "010\u{2013}0000\u{2013}0000", "010\u{2011}0000\u{2011}0000", "010\u{2014}0000\u{2014}0000",
        "010(0000)0000", "010 (0000) 0000", "010    0000    0000", "010    -    0000-0000",
    ])
    func 전화번호가_있으면_앞뒤_글자와_상관없이_막는다(phoneNumber: String) {
        #expect(WorryIssue(in: phoneNumber) == .containsPhoneNumber)
        #expect(WorryIssue(in: "이를 안 닦아요. 연락은\(phoneNumber)로 주세요") == .containsPhoneNumber)
    }

    @Test(arguments: [
        "2026-12-31에 이를 안 닦았어요", "2026.02.03 10:30에 잤어요", "밤 10시 30분에도 안 자요",
        "과자를 1000개나 먹고 싶대요", "블록 0100000을 만들었어요", "숫자 9901000000000을 외워요",
        "숫자 010000000000000을 외워요", "1588-0000 광고를 따라 해요",
        "학습지 02. 1000-1000을 못 풀어요",
    ])
    func 전화번호가_아닌_숫자는_막지_않는다(text: String) {
        #expect(WorryIssue(in: text) == nil)
    }

    @Test func 전화번호가_있는_긴_고민은_전화번호부터_안내한다() {
        let text = String(repeating: "가", count: 300) + "010-0000-0000"

        #expect(WorryIssue(in: text) == .containsPhoneNumber)
    }
}

struct StoryCreationFlowTests {
    private let script = StoryScript.preview

    private func reviewingFlow() -> StoryCreationFlow {
        var flow = StoryCreationFlow()
        flow.worry = "이를 닦지 않아요"
        flow.submitWorry()
        flow.finishDrafting(script)
        return flow
    }

    @Test func 고민이_부족하면_입력_오류로_가고_돌아와도_내용이_남는다() {
        var flow = StoryCreationFlow()
        flow.worry = "양치"

        flow.submitWorry()
        #expect(flow.step == .fixingWorry)

        flow.returnToWorry()
        #expect(flow.step == .writingWorry)
        #expect(flow.worry == "양치")
    }

    @Test(arguments: ["", "   ", "양치", "이를 안 닦아요 010-0000-0000", String(repeating: "가", count: 301)])
    func 고칠_것이_있는_고민으로는_대본을_만들지_않는다(worry: String) {
        var flow = StoryCreationFlow()
        flow.worry = worry

        flow.submitWorry()
        flow.submitWorry()

        #expect(flow.step == .fixingWorry)
        #expect(flow.worry == worry)
    }

    @Test func 고민_입력부터_완성까지_차례로_넘어간다() {
        var flow = reviewingFlow()
        #expect(flow.step == .reviewingScript)
        #expect(flow.script == script)

        flow.startProduction()
        #expect(flow.step == .producing(.started))
        flow.updateProduction(.delayed)
        #expect(flow.step == .producing(.delayed))
        flow.completeProduction()
        #expect(flow.step == .completed)
    }

    @Test func 무료로_다시_쓰기는_한_번만_된다() {
        var flow = reviewingFlow()

        flow.rewriteScript()
        #expect(flow.step == .draftingScript)
        flow.finishDrafting(script)

        flow.rewriteScript()
        #expect(flow.step == .reviewingScript)
        #expect(flow.hasUsedFreeRewrite)
    }

    @Test func 수정을_저장하면_제목과_본문만_바뀐다() {
        var flow = reviewingFlow()

        flow.startEditing()
        flow.saveEditing(title: "새 제목", body: "새 본문")

        #expect(flow.step == .reviewingScript)
        #expect(flow.script?.title == "새 제목")
        #expect(flow.script?.body == "새 본문")
        #expect(flow.script?.desirableEnding == script.desirableEnding)
        #expect(flow.script?.undesirableEnding == script.undesirableEnding)
    }

    @Test func 수정을_취소하면_대본이_그대로다() {
        var flow = reviewingFlow()

        flow.startEditing()
        flow.cancelEditing()

        #expect(flow.step == .reviewingScript)
        #expect(flow.script == script)
    }

    @Test(arguments: [("", "본문"), ("제목", ""), (" \n", "본문"), ("제목", " \t")])
    func 제목이나_본문이_비면_수정을_저장하지_않는다(title: String, body: String) {
        var flow = reviewingFlow()
        flow.startEditing()

        flow.saveEditing(title: title, body: body)

        #expect(!StoryScript.canSave(title: title, body: body))
        #expect(flow.step == .editingScript)
        #expect(flow.script == script)
    }

    @Test(arguments: ["", " ", "\n"])
    func 고민이_그대로면_수정한_대본과_다시_쓰기_사용_여부를_지킨다(trailingSpace: String) {
        var flow = reviewingFlow()
        flow.rewriteScript()
        flow.finishDrafting(script)
        flow.startEditing()
        flow.saveEditing(title: "새 제목", body: "새 본문")

        flow.returnToWorry()
        flow.worry += trailingSpace
        flow.submitWorry()

        #expect(flow.step == .reviewingScript)
        #expect(flow.script?.title == "새 제목")
        #expect(flow.hasUsedFreeRewrite)
    }

    @Test func 제작에_실패한_뒤에도_고민이_그대로면_대본을_지킨다() {
        var flow = reviewingFlow()
        flow.startProduction()
        flow.failProduction()
        flow.retryAfterFailure()

        flow.returnToWorry()
        flow.submitWorry()

        #expect(flow.step == .reviewingScript)
        #expect(flow.script == script)
    }

    @Test func 고민을_바꾸면_성공할_때까지_이전_대본을_유지하고_새_대본으로_교체한다() {
        var flow = reviewingFlow()
        flow.rewriteScript()
        flow.finishDrafting(script)

        flow.returnToWorry()
        flow.worry = "잠들기 전에 더 놀고 싶어 해요"
        flow.submitWorry()

        #expect(flow.step == .draftingScript)
        #expect(!flow.isDraftingRewrite)
        #expect(flow.script == script)

        flow.finishDrafting(.previewRewritten)

        #expect(flow.step == .reviewingScript)
        #expect(flow.script == .previewRewritten)
        #expect(!flow.hasUsedFreeRewrite)
    }

    @Test func 고민을_바꾼_뒤_생성에_실패하면_이전_대본과_다시_쓰기_여부를_유지한다() {
        var flow = reviewingFlow()
        flow.rewriteScript()
        flow.finishDrafting(script)
        flow.startEditing()
        flow.saveEditing(title: "수정한 제목", body: "수정한 본문")

        flow.returnToWorry()
        flow.worry = "잠들기 전에 더 놀고 싶어 해요"
        flow.submitWorry()
        flow.failDrafting()
        #expect(flow.step == .failed)

        flow.retryAfterFailure()
        #expect(flow.step == .writingWorry)
        #expect(flow.worry == "잠들기 전에 더 놀고 싶어 해요")
        #expect(flow.script?.title == "수정한 제목")
        #expect(flow.hasUsedFreeRewrite)

        flow.worry = "이를 닦지 않아요"
        flow.submitWorry()
        #expect(flow.step == .reviewingScript)
        #expect(flow.script?.title == "수정한 제목")
    }

    @Test func 제작에_실패하면_대본을_유지한_채_대본_확인으로_돌아간다() {
        var flow = reviewingFlow()
        flow.startProduction()

        flow.failProduction()
        #expect(flow.step == .failed)

        flow.retryAfterFailure()
        #expect(flow.step == .reviewingScript)
        #expect(flow.script == script)
    }

    @Test func 작성_취소에서_계속_작성을_누르면_하던_단계로_돌아온다() {
        var flow = StoryCreationFlow()
        flow.worry = "이를 닦지 않아요"
        flow.submitWorry()

        flow.requestCancel()
        #expect(flow.isConfirmingCancel)

        flow.continueWriting()
        #expect(!flow.isConfirmingCancel)
        #expect(flow.step == .draftingScript)
    }

    @Test func 제작을_시작하기_전에는_어느_단계에서나_작성을_취소할_수_있다() {
        var flow = StoryCreationFlow()
        expectCancelConfirmation(from: flow, at: .writingWorry)

        flow.submitWorry()
        expectCancelConfirmation(from: flow, at: .fixingWorry)

        flow.worry = "이를 닦지 않아요"
        flow.submitWorry()
        expectCancelConfirmation(from: flow, at: .draftingScript)

        flow.finishDrafting(script)
        expectCancelConfirmation(from: flow, at: .reviewingScript)

        flow.startEditing()
        expectCancelConfirmation(from: flow, at: .editingScript)
    }

    private func expectCancelConfirmation(
        from flow: StoryCreationFlow,
        at step: StoryCreationFlow.Step,
        sourceLocation: SourceLocation = #_sourceLocation,
    ) {
        #expect(flow.step == step, sourceLocation: sourceLocation)
        var cancelling = flow
        cancelling.requestCancel()
        #expect(cancelling.isConfirmingCancel, sourceLocation: sourceLocation)
    }

    @Test func 제작을_시작하면_작성을_취소할_수_없다() {
        var producing = reviewingFlow()
        producing.startProduction()
        var completed = producing
        completed.completeProduction()
        var failed = producing
        failed.failProduction()

        for var flow in [producing, completed, failed] {
            flow.requestCancel()
            #expect(!flow.isConfirmingCancel)
        }
    }

    @Test func 다시_쓰는_중에_취소해도_만든_대본이_남아_있다() {
        var flow = reviewingFlow()
        flow.rewriteScript()

        flow.requestCancel()

        #expect(flow.isConfirmingCancel)
        #expect(flow.script == script)
    }

    @Test func 제작_중이_아니면_완성이나_실패로_넘어가지_않는다() {
        var flow = reviewingFlow()

        flow.completeProduction()
        flow.failProduction()

        #expect(flow.step == .reviewingScript)
    }

    @Test func 대본_생성에_실패하면_공통_실패_화면을_거쳐_고민을_유지한_채_고민_입력으로_돌아간다() {
        var flow = StoryCreationFlow()
        flow.worry = "이를 닦지 않아요"
        flow.submitWorry()

        flow.failDrafting()
        #expect(flow.step == .failed)

        flow.retryAfterFailure()
        #expect(flow.step == .writingWorry)
        #expect(flow.worry == "이를 닦지 않아요")
        #expect(flow.script == nil)
    }

    @Test func 다시_쓰기에_실패하면_공통_실패_화면을_거쳐_기존_대본과_무료_기회를_유지한다() {
        var flow = reviewingFlow()
        flow.rewriteScript()
        #expect(flow.isDraftingRewrite)
        #expect(!flow.hasUsedFreeRewrite)

        flow.failDrafting()
        #expect(flow.step == .failed)

        flow.retryAfterFailure()
        #expect(flow.step == .reviewingScript)
        #expect(flow.script == script)
        #expect(!flow.hasUsedFreeRewrite)
        #expect(!flow.isDraftingRewrite)
    }

    @Test func 직접_수정한_뒤_다시_쓰기에_실패하면_수정본이_남는다() {
        var flow = reviewingFlow()
        flow.startEditing()
        flow.saveEditing(title: "새 제목", body: "새 본문")
        let editedScript = flow.script

        flow.rewriteScript()
        flow.failDrafting()
        flow.retryAfterFailure()

        #expect(flow.step == .reviewingScript)
        #expect(flow.script == editedScript)
        #expect(flow.script?.title == "새 제목")
        #expect(flow.script?.body == "새 본문")
        #expect(!flow.hasUsedFreeRewrite)
    }

    @Test func 대본_작성_중이_아니면_생성에_실패해도_상태가_바뀌지_않는다() {
        var flow = reviewingFlow()
        flow.startEditing()
        let before = flow

        flow.failDrafting()

        #expect(flow == before)
    }
}

@MainActor
struct StoryCreationViewModelTests {
    private let script = StoryScript.preview
    private let rewrittenScript = StoryScript.previewRewritten

    private func makeViewModel(
        generate: @escaping @Sendable (String, Bool) async throws -> StoryScript = { _, _ in .preview },
    ) -> StoryCreationViewModel {
        return StoryCreationViewModel(scriptRepository: FakeStoryScriptRepository(onGenerate: generate))
    }

    @Test func 추천_문장을_누르면_입력칸이_채워진다() {
        let viewModel = makeViewModel()

        viewModel.applySuggestion(.toothbrushing)

        #expect(viewModel.worry == WorrySuggestion.toothbrushing.worry)
        #expect(viewModel.worryIssue == nil)
        #expect(viewModel.showsSuggestions)
    }

    @Test func 다른_문장으로_바꾸면_추천_목록을_접고_비우면_다시_보여_준다() {
        let viewModel = makeViewModel()

        viewModel.applySuggestion(.toothbrushing)
        viewModel.applySuggestion(.bedtime)
        #expect(!viewModel.showsSuggestions)

        viewModel.worry = ""
        #expect(viewModel.showsSuggestions)
    }

    @Test func 추천_목록을_접어도_고칠_것이_있으면_글자_수_기준을_보여_준다() {
        let viewModel = makeViewModel()
        viewModel.applySuggestion(.toothbrushing)
        viewModel.applySuggestion(.bedtime)
        #expect(!viewModel.showsLengthGuide)

        viewModel.worry = "양치"
        #expect(!viewModel.showsSuggestions)
        #expect(viewModel.showsLengthGuide)

        viewModel.worry = String(repeating: "가", count: 301)
        #expect(viewModel.showsLengthGuide)
    }

    @Test func 고민을_비워도_만든_대본이_있으면_취소할_때_확인한다() async {
        let viewModel = makeViewModel()
        #expect(!viewModel.needsCancelConfirmation)

        viewModel.worry = " \n"
        #expect(!viewModel.needsCancelConfirmation)

        viewModel.applySuggestion(.toothbrushing)
        #expect(viewModel.needsCancelConfirmation)

        viewModel.submitWorry()
        await viewModel.draftScript()
        viewModel.returnToWorry()
        viewModel.worry = ""
        #expect(viewModel.needsCancelConfirmation)
    }

    @Test func 입력_오류에서_추천_문장으로_채우면_고민_입력으로_돌아간다() {
        let viewModel = makeViewModel()
        viewModel.worry = "양치"
        viewModel.submitWorry()

        viewModel.fillWithSuggestion()

        #expect(viewModel.flow.step == .writingWorry)
        #expect(viewModel.worryIssue == nil)
    }

    @Test func 잠자리_고민은_첫_제작만_실패하고_다시_만들면_완성된다() async {
        let viewModel = makeViewModel()
        viewModel.applySuggestion(.bedtime)
        viewModel.submitWorry()
        await viewModel.draftScript()

        viewModel.startProduction()
        viewModel.checkProduction()
        #expect(viewModel.flow.step == .failed)

        viewModel.retryAfterFailure()
        viewModel.startProduction()
        viewModel.checkProduction()
        viewModel.checkProduction()
        viewModel.checkProduction()
        #expect(viewModel.flow.step == .completed)
    }

    @Test func 컨테이너에_넣은_StoryScriptRepository로_대본을_생성한다() async {
        let container = DIContainer(storyScriptRepository: FakeStoryScriptRepository { _, _ in rewrittenScript })
        let viewModel = container.makeStoryCreationViewModel()
        viewModel.applySuggestion(.toothbrushing)
        viewModel.submitWorry()

        await viewModel.draftScript()

        #expect(viewModel.flow.step == .reviewingScript)
        #expect(viewModel.flow.script == rewrittenScript)
    }

    @Test func 대본_생성에_성공하면_입력한_고민으로_요청하고_대본_확인으로_넘어간다() async {
        let recorder = ScriptRequestRecorder()
        let viewModel = makeViewModel { worry, isRewrite in
            await recorder.record(worry: worry, isRewrite: isRewrite)
            return script
        }
        viewModel.applySuggestion(.toothbrushing)
        viewModel.submitWorry()

        await viewModel.draftScript()

        #expect(await recorder.requests == [.init(worry: WorrySuggestion.toothbrushing.worry, isRewrite: false)])
        #expect(viewModel.flow.step == .reviewingScript)
        #expect(viewModel.flow.script == script)
    }

    @Test func 대본_생성에_실패하면_실패_화면을_거쳐_고민을_유지한_채_다시_시도할_수_있다() async {
        let responses = ScriptResponseQueue([.failure(FakeError()), .success(script)])
        let viewModel = makeViewModel { _, _ in
            return try await responses.next()
        }
        viewModel.applySuggestion(.toothbrushing)
        viewModel.submitWorry()

        await viewModel.draftScript()
        #expect(viewModel.flow.step == .failed)
        #expect(viewModel.worry == WorrySuggestion.toothbrushing.worry)
        #expect(viewModel.flow.script == nil)

        viewModel.retryAfterFailure()
        #expect(viewModel.flow.step == .writingWorry)
        #expect(viewModel.worry == WorrySuggestion.toothbrushing.worry)

        viewModel.submitWorry()
        await viewModel.draftScript()
        #expect(viewModel.flow.step == .reviewingScript)
        #expect(viewModel.flow.script == script)
    }

    @Test func 다시_쓰기에_실패하면_실패_화면을_거쳐_기존_대본과_무료_기회를_유지하고_다시_시도할_수_있다() async {
        let recorder = ScriptRequestRecorder()
        let responses = ScriptResponseQueue([.success(script), .failure(FakeError()), .success(rewrittenScript)])
        let viewModel = makeViewModel { worry, isRewrite in
            await recorder.record(worry: worry, isRewrite: isRewrite)
            return try await responses.next()
        }
        viewModel.applySuggestion(.toothbrushing)
        viewModel.submitWorry()
        await viewModel.draftScript()

        viewModel.rewriteScript()
        await viewModel.draftScript()
        #expect(viewModel.flow.step == .failed)
        #expect(viewModel.flow.script == script)
        #expect(!viewModel.flow.hasUsedFreeRewrite)

        viewModel.retryAfterFailure()
        #expect(viewModel.flow.step == .reviewingScript)
        #expect(viewModel.flow.script == script)
        #expect(!viewModel.flow.hasUsedFreeRewrite)

        viewModel.rewriteScript()
        await viewModel.draftScript()
        #expect(await recorder.requests.map(\.isRewrite) == [false, true, true])
        #expect(viewModel.flow.step == .reviewingScript)
        #expect(viewModel.flow.script == rewrittenScript)
        #expect(viewModel.flow.hasUsedFreeRewrite)
    }

    @Test func 대본_생성_중_취소하면_실패로_보여_주지_않는다() async {
        let gate = DraftGate()
        let viewModel = makeViewModel { _, _ in
            await gate.signalStart()
            try await Task.sleep(for: .seconds(60))
            return script
        }
        viewModel.applySuggestion(.toothbrushing)
        viewModel.submitWorry()

        let task = Task {
            await viewModel.draftScript()
        }
        await gate.waitUntilStarted()
        task.cancel()
        await task.value

        #expect(viewModel.flow.step == .draftingScript)
        #expect(viewModel.flow.script == nil)
    }

    @Test func 취소_뒤에_늦게_돌아온_결과는_반영하지_않는다() async {
        let gate = DraftGate()
        let viewModel = makeViewModel { _, _ in
            await gate.signalStartAndWait()
            return script
        }
        viewModel.applySuggestion(.toothbrushing)
        viewModel.submitWorry()

        let task = Task {
            await viewModel.draftScript()
        }
        await gate.waitUntilStarted()
        task.cancel()
        await gate.release()
        await task.value

        #expect(viewModel.flow.step == .draftingScript)
        #expect(viewModel.flow.script == nil)
    }

    @Test func 다시_쓰는_중에_취소하면_늦게_온_결과를_반영하지_않고_기존_대본과_무료_기회가_남는다() async {
        let gate = DraftGate()
        let viewModel = makeViewModel { _, isRewrite in
            guard isRewrite else {
                return script
            }
            await gate.signalStartAndWait()
            return rewrittenScript
        }
        viewModel.applySuggestion(.toothbrushing)
        viewModel.submitWorry()
        await viewModel.draftScript()
        viewModel.rewriteScript()

        let task = Task {
            await viewModel.draftScript()
        }
        await gate.waitUntilStarted()
        task.cancel()
        await gate.release()
        await task.value

        #expect(viewModel.flow.step == .draftingScript)
        #expect(viewModel.flow.script == script)
        #expect(!viewModel.flow.hasUsedFreeRewrite)
    }

    @Test func 다시_쓴_대본을_수정하고_고민_입력에_다녀와도_수정본과_사용_여부가_남는다() async {
        let recorder = ScriptRequestRecorder()
        let viewModel = makeViewModel { worry, isRewrite in
            await recorder.record(worry: worry, isRewrite: isRewrite)
            return isRewrite ? rewrittenScript : script
        }
        viewModel.applySuggestion(.toothbrushing)
        viewModel.submitWorry()
        await viewModel.draftScript()
        viewModel.rewriteScript()
        await viewModel.draftScript()

        viewModel.startEditing()
        viewModel.saveEditing(title: "새 제목", body: "새 본문")
        viewModel.returnToWorry()
        #expect(viewModel.worry == WorrySuggestion.toothbrushing.worry)
        viewModel.submitWorry()

        #expect(viewModel.flow.step == .reviewingScript)
        #expect(viewModel.flow.script?.title == "새 제목")
        #expect(viewModel.flow.script?.body == "새 본문")
        #expect(viewModel.flow.script?.desirableEnding == rewrittenScript.desirableEnding)
        #expect(viewModel.flow.script?.undesirableEnding == rewrittenScript.undesirableEnding)
        #expect(viewModel.flow.hasUsedFreeRewrite)
        #expect(await recorder.requests.map(\.isRewrite) == [false, true])
    }

    @Test func 취소_없이_저장소가_CancellationError를_던지면_실패_화면으로_이동한다() async {
        let viewModel = makeViewModel { _, _ in
            throw CancellationError()
        }
        viewModel.applySuggestion(.toothbrushing)
        viewModel.submitWorry()

        await viewModel.draftScript()

        #expect(viewModel.flow.step == .failed)
        #expect(viewModel.worry == WorrySuggestion.toothbrushing.worry)

        viewModel.retryAfterFailure()
        #expect(viewModel.flow.step == .writingWorry)
        #expect(viewModel.worry == WorrySuggestion.toothbrushing.worry)
    }

    @Test func 취소_뒤에_비취소_오류가_돌아와도_실패로_보여_주지_않는다() async {
        let gate = DraftGate()
        let viewModel = makeViewModel { _, _ in
            await gate.signalStartAndWait()
            throw FakeError()
        }
        viewModel.applySuggestion(.toothbrushing)
        viewModel.submitWorry()

        let task = Task {
            await viewModel.draftScript()
        }
        await gate.waitUntilStarted()
        task.cancel()
        await gate.release()
        await task.value

        #expect(viewModel.flow.step == .draftingScript)
        #expect(viewModel.flow.script == nil)
    }

    @Test func 이미_다른_단계로_바뀐_뒤에_오류가_돌아와도_실패_화면으로_바꾸지_않는다() async {
        let gate = DraftGate()
        let counter = CallCounter()
        let viewModel = makeViewModel { _, _ in
            if await counter.next() == 1 {
                await gate.signalStartAndWait()
                throw FakeError()
            }
            return script
        }
        viewModel.applySuggestion(.toothbrushing)
        viewModel.submitWorry()

        let firstTask = Task {
            await viewModel.draftScript()
        }
        await gate.waitUntilStarted()

        await viewModel.draftScript()
        #expect(viewModel.flow.step == .reviewingScript)
        #expect(viewModel.flow.script == script)

        await gate.release()
        await firstTask.value

        #expect(viewModel.flow.step == .reviewingScript)
        #expect(viewModel.flow.script == script)
    }

    @Test func 취소_확인_중_생성이_끝나도_취소_안내_기준은_바뀌지_않는다() async {
        let gate = DraftGate()
        let viewModel = makeViewModel { _, _ in
            await gate.signalStartAndWait()
            return script
        }
        viewModel.applySuggestion(.toothbrushing)
        viewModel.submitWorry()

        let task = Task {
            await viewModel.draftScript()
        }
        await gate.waitUntilStarted()
        viewModel.requestCancel()
        #expect(!viewModel.cancelPromptHasScript)

        await gate.release()
        await task.value

        #expect(viewModel.flow.isConfirmingCancel)
        #expect(viewModel.flow.script == script)
        #expect(!viewModel.cancelPromptHasScript)

        viewModel.continueWriting()
        #expect(!viewModel.flow.isConfirmingCancel)
        #expect(viewModel.flow.step == .reviewingScript)
    }

    @Test func 취소_확인_중_생성에_실패하면_계속_작성을_누른_뒤에_실패_화면을_보여_준다() async {
        let gate = DraftGate()
        let viewModel = makeViewModel { _, _ in
            await gate.signalStartAndWait()
            throw FakeError()
        }
        viewModel.applySuggestion(.toothbrushing)
        viewModel.submitWorry()

        let task = Task {
            await viewModel.draftScript()
        }
        await gate.waitUntilStarted()
        viewModel.requestCancel()

        await gate.release()
        await task.value

        #expect(viewModel.flow.isConfirmingCancel)
        #expect(viewModel.flow.step == .failed)

        viewModel.continueWriting()
        #expect(!viewModel.flow.isConfirmingCancel)
        #expect(viewModel.flow.step == .failed)

        viewModel.retryAfterFailure()
        #expect(viewModel.flow.step == .writingWorry)
        #expect(viewModel.worry == WorrySuggestion.toothbrushing.worry)
    }
}

struct SampleStoryScriptRepositoryTests {
    @Test func 가짜_저장소는_고민에_맞는_샘플_대본을_돌려준다() async throws {
        let repository = SampleStoryScriptRepository(delay: .zero, failsGeneration: false, failsRewrite: false)

        let toothbrushing = try await repository.generateScript(worry: "아이가 과자를 먹고 이를 닦지 않아요.", isRewrite: false)
        let toothbrushingRewritten = try await repository.generateScript(
            worry: "아이가 과자를 먹고 이를 닦지 않아요.",
            isRewrite: true,
        )
        let sleepOnly = try await repository.generateScript(worry: "잠이 안 와요.", isRewrite: false)
        let playOnly = try await repository.generateScript(worry: "더 놀고 싶어 해요.", isRewrite: false)
        let bedtimeRewritten = try await repository.generateScript(worry: "잠들기 전에 더 놀고 싶어 해요.", isRewrite: true)

        #expect(toothbrushing.title == "아름이와 속삭이는 칫솔")
        #expect(toothbrushingRewritten.title == "칫솔 요정의 초대")
        #expect(sleepOnly.title == "잠나라로 가는 별 기차")
        #expect(playOnly.title == "잠나라로 가는 별 기차")
        #expect(bedtimeRewritten.title == "장난감들의 잘 자 인사")
    }

    @Test func 실패_옵션을_켜면_오류를_던진다() async {
        let repository = SampleStoryScriptRepository(delay: .zero, failsGeneration: true)

        await #expect(throws: SampleStoryScriptRepository.SampleError.failed) {
            try await repository.generateScript(worry: "이를 닦지 않아요.", isRewrite: false)
        }
    }

    @Test func 다시_쓰기_실패_옵션은_첫_생성은_성공시키고_다시_쓰기만_실패시킨다() async throws {
        let repository = SampleStoryScriptRepository(delay: .zero, failsGeneration: false, failsRewrite: true)

        let script = try await repository.generateScript(worry: "이를 닦지 않아요.", isRewrite: false)
        #expect(script.title == "아름이와 속삭이는 칫솔")

        await #expect(throws: SampleStoryScriptRepository.SampleError.failed) {
            try await repository.generateScript(worry: "이를 닦지 않아요.", isRewrite: true)
        }
    }
}

private struct FakeStoryScriptRepository: StoryScriptRepository {
    let onGenerate: @Sendable (String, Bool) async throws -> StoryScript

    func generateScript(worry: String, isRewrite: Bool) async throws -> StoryScript {
        return try await onGenerate(worry, isRewrite)
    }
}

private actor ScriptResponseQueue {
    private var responses: [Result<StoryScript, FakeError>]

    init(_ responses: [Result<StoryScript, FakeError>]) {
        self.responses = responses
    }

    func next() throws -> StoryScript {
        return try responses.removeFirst().get()
    }
}

private actor ScriptRequestRecorder {
    struct Request: Equatable, Sendable {
        let worry: String
        let isRewrite: Bool
    }

    private(set) var requests: [Request] = []

    func record(worry: String, isRewrite: Bool) {
        requests.append(Request(worry: worry, isRewrite: isRewrite))
    }
}

private actor CallCounter {
    private var count = 0

    func next() -> Int {
        count += 1
        return count
    }
}

private actor DraftGate {
    private var hasStarted = false
    private var startWaiter: CheckedContinuation<Void, Never>?
    private var releaseWaiter: CheckedContinuation<Void, Never>?
    private var isReleased = false

    func signalStart() {
        hasStarted = true
        startWaiter?.resume()
        startWaiter = nil
    }

    func signalStartAndWait() async {
        signalStart()
        if isReleased {
            return
        }
        await withCheckedContinuation { releaseWaiter = $0 }
    }

    func waitUntilStarted() async {
        if hasStarted {
            return
        }
        await withCheckedContinuation { startWaiter = $0 }
    }

    func release() {
        isReleased = true
        releaseWaiter?.resume()
        releaseWaiter = nil
    }
}
