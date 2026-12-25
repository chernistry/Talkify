// Compile-only API inventory; none of these functions is run.
// Apple references: developer.apple.com/documentation/speech,
// developer.apple.com/documentation/avfaudio, /avfoundation and /appkit.
import Foundation
import Speech
import AVFoundation
import AppKit
import CoreMedia

@MainActor
func appKitSurface() {
    _ = NSEvent.modifierFlags.contains(.command)
    _ = NSWorkspace.shared.isVoiceOverEnabled
    _ = NSWorkspace.willSleepNotification
    _ = NSWorkspace.didWakeNotification
}

func audioSurface(buffer: AVAudioPCMBuffer, output: AVAudioPCMBuffer) throws {
    let engine = AVAudioEngine()
    let node = engine.inputNode
    let inputFormat = node.outputFormat(forBus: 0)
    _ = node.inputFormat(forBus: 0)
    node.installTap(onBus: 0, bufferSize: 1024, format: inputFormat) { _, _ in }
    node.removeTap(onBus: 0)
    engine.prepare()
    try engine.start()
    engine.stop()
    _ = Notification.Name.AVAudioEngineConfigurationChange
    _ = AVCaptureSession.runtimeErrorNotification
    _ = AVCaptureSession.wasInterruptedNotification
    _ = AVCaptureDevice.wasDisconnectedNotification
    _ = buffer.frameLength
    _ = buffer.floatChannelData
    if let converter = AVAudioConverter(from: inputFormat, to: output.format) {
        var error: NSError?
        _ = converter.convert(to: output, error: &error) { _, status in
            status.pointee = .haveData
            return buffer
        }
    }
    _ = AVCaptureDevice.authorizationStatus(for: .audio)
    AVCaptureDevice.requestAccess(for: .audio) { _ in }
    if let device = AVCaptureDevice.default(for: .audio) {
        let session = AVCaptureSession()
        let input = try AVCaptureDeviceInput(device: device)
        let captureOutput = AVCaptureAudioDataOutput()
        if session.canAddInput(input) { session.addInput(input) }
        if session.canAddOutput(captureOutput) { session.addOutput(captureOutput) }
        captureOutput.setSampleBufferDelegate(nil, queue: nil)
        _ = captureOutput.audioSettings
        session.startRunning()
        session.stopRunning()
    }
}

func legacySpeechSurface(locale: Locale, buffer: AVAudioPCMBuffer) {
    _ = SFSpeechRecognizer.authorizationStatus()
    SFSpeechRecognizer.requestAuthorization { _ in }
    _ = SFSpeechRecognizer.supportedLocales()
    guard let recognizer = SFSpeechRecognizer(locale: locale) else { return }
    _ = recognizer.isAvailable
    _ = recognizer.supportsOnDeviceRecognition
    let request = SFSpeechAudioBufferRecognitionRequest()
    request.requiresOnDeviceRecognition = true
    request.shouldReportPartialResults = true
    request.contextualStrings = ["sample"]
    request.append(buffer)
    request.endAudio()
    let task = recognizer.recognitionTask(with: request) { result, error in
        _ = result?.bestTranscription.formattedString
        _ = result?.isFinal
        _ = error
    }
    task.finish()
    task.cancel()
}

#if HAS_SPEECH_ANALYZER_SDK
@available(macOS 26.0, *)
func modernSpeechSurface(locale: Locale, buffer: AVAudioPCMBuffer) async throws {
    _ = SpeechTranscriber.isAvailable
    _ = await SpeechTranscriber.supportedLocales
    _ = await SpeechTranscriber.installedLocales
    _ = await SpeechTranscriber.supportedLocale(equivalentTo: locale)
    _ = await DictationTranscriber.supportedLocales
    _ = await DictationTranscriber.installedLocales
    _ = await DictationTranscriber.supportedLocale(equivalentTo: locale)
    let speech = SpeechTranscriber(locale: locale, preset: .progressiveTranscription)
    let dictation = DictationTranscriber(
        locale: locale,
        contentHints: [],
        transcriptionOptions: [.punctuation],
        reportingOptions: [.volatileResults],
        attributeOptions: [.audioTimeRange]
    )
    let context = AnalysisContext()
    context.contextualStrings[.general] = ["sample"]
    let options = SpeechAnalyzer.Options(priority: .userInitiated, modelRetention: .lingering)
    let analyzer = SpeechAnalyzer(modules: [dictation], options: options)
    try await analyzer.setContext(context)
    _ = await AssetInventory.status(forModules: [dictation])
    _ = AssetInventory.maximumReservedLocales
    _ = await AssetInventory.reservedLocales
    _ = try await AssetInventory.reserve(locale: locale)
    _ = await AssetInventory.release(reservedLocale: locale)
    if let request = try await AssetInventory.assetInstallationRequest(supporting: [dictation]) {
        _ = request.progress
        try await request.downloadAndInstall()
    }
    let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [dictation])
    try await analyzer.prepareToAnalyze(in: format)
    let (sequence, continuation) = AsyncStream.makeStream(of: AnalyzerInput.self)
    continuation.yield(AnalyzerInput(buffer: buffer))
    continuation.finish()
    try await analyzer.start(inputSequence: sequence)
    try await analyzer.finalizeAndFinishThroughEndOfInput()
    await analyzer.cancelAndFinishNow()
    for try await result in dictation.results {
        _ = String(result.text.characters)
        _ = result.isFinal
        _ = result.range
    }
    for try await result in speech.results {
        _ = String(result.text.characters)
        _ = result.isFinal
        _ = result.range
    }
}
#endif

#if HAS_MACOS_27_SDK
@available(macOS 27.0, *)
func captureSequenceSurface(device: AVCaptureDevice, format: AVAudioFormat,
                            buffer: AVAudioPCMBuffer, locale: Locale) async throws {
    let node = AVAudioEngine().inputNode
    try node.installAudioTap(onBus: 0, bufferSize: 4096, format: nil) { _, _ in }
    node.removeTap(onBus: 0)
    let transcriber = DictationTranscriber(locale: locale, preset: .progressiveLongDictation)
    let provider = try await CaptureInputSequenceProvider.providerWithSession(
        from: device, compatibleWith: [transcriber], priority: .userInitiated)
    _ = provider.captureSession
    _ = provider.captureAudioDataOutput
    let analyzer = SpeechAnalyzer(modules: [transcriber])
    try await analyzer.start(inputSequence: provider.analyzerInputs)
    let converter = AnalyzerInputConverter(analyzerFormat: format, configurationHandler: nil)
    _ = try converter.convert(buffer, at: nil)
    _ = try converter.flush()
    await analyzer.cancelAndFinishNow()
}
#endif
