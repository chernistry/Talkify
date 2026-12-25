import AVFoundation
import Foundation
import Speech

@main struct Languages {
  static func say(_ words: String) { print(words); fflush(stdout) }
  static func names(_ locales: [Locale]) -> String { "(\(locales.count)) " + locales.map(\.identifier).sorted().joined(separator: " ") }

  static func main() async {
    setvbuf(stdout, nil, _IOLBF, 0)
    say("## SpeechAnalyzer classes")
    say("SpeechTranscriber.isAvailable \(SpeechTranscriber.isAvailable)")
    say("SpeechTranscriber supported \(names(await SpeechTranscriber.supportedLocales))")
    say("SpeechTranscriber installed \(names(await SpeechTranscriber.installedLocales))")
    say("DictationTranscriber supported \(names(await DictationTranscriber.supportedLocales))")
    say("DictationTranscriber installed \(names(await DictationTranscriber.installedLocales))")
    say("reservations at most \(AssetInventory.maximumReservedLocales), now \(names(await AssetInventory.reservedLocales))")
    say("speech authorization \(SFSpeechRecognizer.authorizationStatus().rawValue) (0 = nobody asked)")
    var failed = false
    for word in CommandLine.arguments.dropFirst() {
      let parts = word.split(separator: "=", maxSplits: 1).map(String.init)
      do { try await hear(parts[0], URL(fileURLWithPath: parts[1])) } catch { failed = true; say("\(parts[0]): FAILED \(error)") }
    }
    say("speech authorization at the end \(SFSpeechRecognizer.authorizationStatus().rawValue)")
    if failed { exit(1) }
  }

  static func hear(_ language: String, _ file: URL) async throws {
    say("## \(language) from \(file.lastPathComponent)")
    let wanted = Locale(identifier: language)
    guard let locale = await DictationTranscriber.supportedLocales.first(where: { $0.identifier(.bcp47) == wanted.identifier(.bcp47) }) else {
      return say("\(language): not in the list of DictationTranscriber")
    }
    let transcriber = DictationTranscriber(locale: locale, preset: .progressiveLongDictation)
    say("status \(await AssetInventory.status(forModules: [transcriber]))")
    let clock = ContinuousClock(), begin = clock.now
    if let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
      say("download needed, \(request.progress.totalUnitCount) units")
      try await request.downloadAndInstall()
      say("downloaded after \(begin.duration(to: clock.now))")
    }
    say("status \(await AssetInventory.status(forModules: [transcriber])), reserved \(names(await AssetInventory.reservedLocales))")
    guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else { return say("no format") }
    say("format \(format)")
    let analyzer = SpeechAnalyzer(modules: [transcriber])
    try await analyzer.prepareToAnalyze(in: format)
    let (stream, input) = AsyncStream.makeStream(of: AnalyzerInput.self)
    let start = clock.now
    let results = Task {
      var whole = ""
      for try await result in transcriber.results {
        let text = String(result.text.characters)
        say("\(start.duration(to: clock.now)) \(result.isFinal ? "FINAL" : "so far") “\(text)”")
        if result.isFinal { whole += text }
      }
      return whole
    }
    try await analyzer.start(inputSequence: stream)
    let audio = try AVAudioFile(forReading: file)
    guard let converter = AVAudioConverter(from: audio.processingFormat, to: format) else { return say("no converter") }
    let step = AVAudioFrameCount(audio.processingFormat.sampleRate / 10)
    // Half a second of silence first and last, because the class drops what comes at the very beginning.
    let quiet = AVAudioPCMBuffer(pcmFormat: audio.processingFormat, frameCapacity: step)!
    quiet.frameLength = step
    for channel in 0 ..< Int(audio.processingFormat.channelCount) { quiet.floatChannelData![channel].update(repeating: 0, count: Int(step)) }
    func give(_ piece: AVAudioPCMBuffer) async throws {
      let room = AVAudioFrameCount(Double(piece.frameLength) * format.sampleRate / piece.format.sampleRate) + 32
      let out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: room)!
      var given = false, trouble: NSError?
      converter.convert(to: out, error: &trouble) { _, status in
        if given { status.pointee = .noDataNow; return nil }
        given = true; status.pointee = .haveData; return piece
      }
      if let trouble { throw trouble }
      if out.frameLength > 0 { input.yield(AnalyzerInput(buffer: out)) }
      // As fast as somebody speaks.
      try await Task.sleep(for: .milliseconds(100))
    }
    for _ in 0 ..< 5 { try await give(quiet) }
    while audio.framePosition < audio.length {
      let piece = AVAudioPCMBuffer(pcmFormat: audio.processingFormat, frameCapacity: step)!
      try audio.read(into: piece, frameCount: min(step, AVAudioFrameCount(audio.length - audio.framePosition)))
      try await give(piece)
    }
    let spoken = clock.now
    say("\(start.duration(to: spoken)) end of the speech")
    input.finish()
    try await analyzer.finalizeAndFinishThroughEndOfInput()
    let whole = try await results.value
    say("RESULT \(language) \(spoken.duration(to: clock.now)) after the end: “\(whole)”")
  }
}
