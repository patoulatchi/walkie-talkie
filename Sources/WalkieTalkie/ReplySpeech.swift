import AppKit
import AVFoundation
import NaturalLanguage

protocol ReplySpeechOutput: AnyObject {
    var isSpeaking: Bool { get }
    func speak(_ text: String, voice: String?)
    func stop()
}

private final class NativeReplySpeech: NSObject, ReplySpeechOutput, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    override init() {
        super.init()
        synthesizer.delegate = self
    }
    var isSpeaking: Bool { synthesizer.isSpeaking }
    func speak(_ text: String, voice: String?) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice.flatMap(AVSpeechSynthesisVoice.init(identifier:))
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.94
        synthesizer.speak(utterance)
    }
    func stop() { synthesizer.stopSpeaking(at: .immediate) }
}

/// Local speech for agent answers. All calls arrive on the main thread.
final class ReplySpeech {
    struct Voice: Equatable {
        let id: String
        let name: String
        let language: String
        let quality: Int

        var title: String {
            name + (quality >= 3 ? " — Premium" : quality == 2 ? " — Enhanced" : "")
        }
        var rank: Int {
            quality * 100 + (id.contains("siri_") ? 20 : 0)
                + (["Nicky", "Marie"].contains(name) ? 2 : 0)
        }
    }

    static let shared = ReplySpeech()
    static let enabledKey = "replySpeech.enabled"
    static let voiceKey = "replySpeech.voice"
    private let defaults: UserDefaults
    private let output: ReplySpeechOutput
    private let availableVoices: () -> [Voice]
    private(set) var isDictating = false
    private(set) var lastReply = ""

    init(defaults: UserDefaults = .standard, output: ReplySpeechOutput = NativeReplySpeech(),
         voices: @escaping () -> [Voice] = ReplySpeech.installedVoices) {
        self.defaults = defaults
        self.output = output
        self.availableVoices = voices
    }

    var isEnabled: Bool { defaults.object(forKey: Self.enabledKey) as? Bool ?? true }
    var selectedVoice: String? { defaults.string(forKey: Self.voiceKey) }
    var isSpeaking: Bool { output.isSpeaking }
    var voices: [Voice] { availableVoices() }
    var canReplay: Bool { !lastReply.isEmpty && !isDictating }

    func setEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: Self.enabledKey)
        if !enabled { stop() }
    }
    func selectVoice(_ id: String?) {
        if let id { defaults.set(id, forKey: Self.voiceKey) }
        else { defaults.removeObject(forKey: Self.voiceKey) }
        stop()
    }
    func setDictating(_ active: Bool) {
        isDictating = active
        if active { stop() }
    }
    func stop() { output.stop() }

    func receive(_ text: String) {
        lastReply = Self.spokenText(text)
        guard isEnabled else { return }
        play(lastReply)
    }
    func replay() { play(lastReply) }
    func preview() {
        let voice = selectedVoice.flatMap { id in voices.first { $0.id == id } }
        let sample = voice?.language.hasPrefix("fr") == true
            ? "Bonjour Nicolas. Voici un aperçu de ma voix pour les réponses."
            : "Hello Nicolas. Here is how I will read your replies."
        play(sample)
    }
    private func play(_ text: String) {
        guard !isDictating, !text.isEmpty else { return }
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        let language = recognizer.dominantLanguage?.rawValue ?? "en"
        let voice = Self.chooseVoice(from: voices, selected: selectedVoice, language: language)
        output.stop()
        Log.info("🔊 Speaking reply (\(text.count) characters, \(voice?.name ?? "system voice"))")
        output.speak(text, voice: voice?.id)
    }

    static func chooseVoice(from voices: [Voice], selected: String?, language: String) -> Voice? {
        if let selected, let voice = voices.first(where: { $0.id == selected }) { return voice }
        let matching = voices.filter { $0.language.split(separator: "-").first.map(String.init) == language }
        return matching.sorted {
            $0.rank == $1.rank ? $0.id < $1.id : $0.rank > $1.rank
        }.first
    }

    static func installedVoices() -> [Voice] {
        AVSpeechSynthesisVoice.speechVoices().filter {
            $0.identifier.hasPrefix("com.apple.voice.") || $0.identifier.contains("siri_")
        }.map { Voice(id: $0.identifier, name: $0.name, language: $0.language, quality: $0.quality.rawValue) }
        .sorted { ($0.language, $0.name, -$0.quality) < ($1.language, $1.name, -$1.quality) }
    }

    static func spokenText(_ raw: String) -> String {
        var text = raw.replacingOccurrences(of: "(?s)```.*?```", with: " Code omitted. ", options: .regularExpression)
        text = text.replacingOccurrences(of: #"\[([^\]]+)\]\([^)]+\)"#, with: "$1", options: .regularExpression)
        text = text.replacingOccurrences(of: #"https?://\S+"#, with: "", options: .regularExpression)
        text = text.replacingOccurrences(of: #"(?m)^\s*[#>*-]+\s*"#, with: "", options: .regularExpression)
        text = text.replacingOccurrences(of: "[*`]", with: "", options: .regularExpression)
        text = text.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        return String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1200))
    }

    func describe() -> [String: Any] {
        ["enabled": isEnabled, "speaking": isSpeaking, "dictating": isDictating,
         "voice": selectedVoice ?? "automatic", "canReplay": canReplay,
         "voices": voices.map { ["id": $0.id, "name": $0.name, "language": $0.language, "quality": $0.quality] as [String: Any] }]
    }
}
