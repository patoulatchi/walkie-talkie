import XCTest
@testable import WalkieTalkie

final class ReplySpeechTests: XCTestCase {
    final class Output: ReplySpeechOutput {
        var isSpeaking = false
        var spoken: [String] = []
        var voice: String?
        func speak(_ text: String, voice: String?) { spoken.append(text); self.voice = voice; isSpeaking = true }
        func stop() { isSpeaking = false }
    }
    private var suite: String!
    private var defaults: UserDefaults!
    override func setUp() {
        suite = "ReplySpeechTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }
    override func tearDown() { defaults.removePersistentDomain(forName: suite) }

    func testMuteStopsSpeechAndPersistsAcrossInstances() {
        let output = Output()
        let speech = ReplySpeech(defaults: defaults, output: output, voices: { [] })
        speech.receive("Hello Nicolas.")
        XCTAssertTrue(output.isSpeaking)
        speech.setEnabled(false)
        XCTAssertFalse(output.isSpeaking)
        speech.receive("This is silent.")
        XCTAssertEqual(output.spoken.count, 1)
        XCTAssertFalse(ReplySpeech(defaults: defaults, output: Output(), voices: { [] }).isEnabled)
        speech.replay()
        XCTAssertEqual(output.spoken.last, "This is silent.", "Explicit replay works while automatic speech is off")
    }
    func testDictationInterruptsAndDoesNotQueueRepliesIntoTheMicrophone() {
        let output = Output()
        let speech = ReplySpeech(defaults: defaults, output: output, voices: { [] })
        speech.receive("First reply")
        speech.setDictating(true)
        XCTAssertFalse(output.isSpeaking)
        speech.receive("Reply while recording")
        speech.preview()
        XCTAssertEqual(output.spoken.count, 1)
        speech.setDictating(false)
        XCTAssertEqual(output.spoken.count, 1)
        speech.replay()
        XCTAssertEqual(output.spoken.last, "Reply while recording")
    }
    func testAutomaticVoiceMatchesLanguageThenPrefersQuality() {
        let compact = ReplySpeech.Voice(id: "compact", name: "Samantha", language: "en-US", quality: 1)
        let siri = ReplySpeech.Voice(id: "siri_Nicky", name: "Nicky", language: "en-US", quality: 1)
        let enhanced = ReplySpeech.Voice(id: "enhanced", name: "Samantha", language: "en-US", quality: 2)
        let french = ReplySpeech.Voice(id: "fr", name: "Thomas", language: "fr-FR", quality: 3)
        let voices = [compact, siri, enhanced, french]
        XCTAssertEqual(ReplySpeech.chooseVoice(from: voices, selected: nil, language: "en"), enhanced)
        XCTAssertEqual(ReplySpeech.chooseVoice(from: [compact, siri], selected: nil, language: "en"), siri)
        XCTAssertEqual(ReplySpeech.chooseVoice(from: voices, selected: nil, language: "fr"), french)
        XCTAssertEqual(ReplySpeech.chooseVoice(from: voices, selected: "compact", language: "fr"), compact)
        XCTAssertEqual(ReplySpeech.chooseVoice(from: voices, selected: "removed", language: "en"), enhanced)
    }
    func testSpeechRemovesMarkdownAndURLs() {
        XCTAssertEqual(ReplySpeech.spokenText("## **Answer**\nSee [the guide](https://example.com).\n```swift\nprint(1)\n```"),
                       "Answer See the guide. Code omitted.")
        XCTAssertEqual(ReplySpeech.spokenText(" \n "), "")
    }
}
