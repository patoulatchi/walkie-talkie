import XCTest
@testable import WalkieTalkie

final class ReplyPromptTests: XCTestCase {
    private var saved: Any?

    override func setUp() {
        super.setUp()
        saved = UserDefaults.standard.object(forKey: AppDelegate.offersVoiceReplyKey)
        AppDelegate.offersVoiceReply = true
    }

    override func tearDown() {
        UserDefaults.standard.set(saved, forKey: AppDelegate.offersVoiceReplyKey)
        super.tearDown()
    }

    func testSwitchedOffNoPromptMentionsTheVoiceReply() {
        AppDelegate.offersVoiceReply = false
        for captures in [true, false] {
            let line = AppDelegate.terminalLine(message("what is the weather?", captures: captures))
            XCTAssertFalse(line.contains("walkie-reply"), line)
            XCTAssertTrue(line.hasPrefix("what is the weather?") || line.contains("what is the weather?"))
        }
        XCTAssertEqual(AppDelegate.replyAwareText("what is the weather?", isAgentPrompt: true), "what is the weather?")
    }

    func testSwitchedOffAHintAlreadyInTheWordsIsTakenOut() {
        AppDelegate.offersVoiceReply = false
        let text = "a question?\n\n" + AppDelegate.questionHint
        XCTAssertEqual(AppDelegate.replyAwareText(text, isAgentPrompt: true), "a question?")
        for captures in [true, false] {
            XCTAssertFalse(AppDelegate.terminalLine(message(text, captures: captures)).contains("walkie-reply"))
        }
    }

    private func message(_ text: String?, captures: Bool, kind: String = "dictation") -> AppDelegate.Message {
        AppDelegate.Message(kind: kind, voiceOnly: !captures, text: text, selection: nil,
                            paths: [], screen: nil, app: nil, elements: [], startedAt: nil)
    }

    func testPromptWithoutCaptureOrQuestionMarkIncludesReplyCommand() {
        let line = AppDelegate.terminalLine(message("donne moi la météo du jour", captures: false))
        XCTAssertEqual(line, "donne moi la météo du jour\n\n" + AppDelegate.questionHint)
        XCTAssertTrue(line.contains("~/.local/bin/walkie-reply"))
    }

    func testCapturedPromptDoesNotDependOnPunctuation() {
        let line = AppDelegate.terminalLine(message("explain this code", captures: true))
        XCTAssertTrue(line.contains(AppDelegate.questionHint))
    }

    func testCaretAgentPromptIncludesReplyCommandButPlainDictationDoesNot() {
        let words = "est ce que tu peux me répondre la météo du jour"
        XCTAssertEqual(AppDelegate.replyAwareText(words, isAgentPrompt: true),
                       words + "\n\n" + AppDelegate.questionHint)
        XCTAssertEqual(AppDelegate.replyAwareText(words, isAgentPrompt: false), words)
    }

    func testInstructionIsNotDuplicatedByTheCaretAndTerminalFormatters() {
        let text = "a question?\n\n" + AppDelegate.questionHint
        for captures in [true, false] {
            let line = AppDelegate.terminalLine(message(text, captures: captures))
            XCTAssertEqual(line.components(separatedBy: AppDelegate.questionHint).count - 1, 1)
            XCTAssertEqual(AppDelegate.replyAwareText(line, isAgentPrompt: true), line)
        }
    }

    func testEmptyAndNonDictationMessagesDoNotGainReplyInstructions() {
        for captures in [true, false] {
            XCTAssertFalse(AppDelegate.terminalLine(message(nil, captures: captures)).contains(AppDelegate.questionHint))
            XCTAssertFalse(AppDelegate.terminalLine(message(" ", captures: captures)).contains(AppDelegate.questionHint))
            XCTAssertFalse(AppDelegate.terminalLine(message("screenshot", captures: captures, kind: "screenshot")).contains(AppDelegate.questionHint))
        }
    }
}
