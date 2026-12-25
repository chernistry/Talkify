// Generic declaration inventory. This file is typechecked, never executed.
// No capture, recognition, permission, asset installation or playback is run.
import Foundation
import AppKit
import AVFoundation
import CoreAudio
import CoreAudioTypes
import CoreMedia
import AudioToolbox
import NaturalLanguage
import Speech
import Synchronization

final class ExampleAudioDelegate: NSObject, AVCaptureAudioDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {}
}

func deviceDeclarations(identifier: String, delegate: ExampleAudioDelegate,
                        session: AVCaptureSession, output: AVCaptureAudioDataOutput) {
    let discovery = AVCaptureDevice.DiscoverySession(
        deviceTypes: [.microphone, .external, .continuityCamera],
        mediaType: .audio, position: .unspecified)
    _ = discovery.devices
    if let device = AVCaptureDevice(uniqueID: identifier) {
        _ = device.hasMediaType(.audio)
        _ = device.isConnected
        _ = device.deviceType
        _ = device.activeFormat.formatDescription
    }
    session.beginConfiguration()
    session.commitConfiguration()
    _ = session.isRunning
    _ = session.synchronizationClock
    output.setSampleBufferDelegate(delegate, queue: DispatchQueue(label: "example.audio"))
    output.audioSettings = nil
}

func bufferDeclarations(sample: CMSampleBuffer, buffer: AVAudioPCMBuffer,
                        range: CMTimeRange, session: AVCaptureSession) {
    _ = CMSampleBufferDataIsReady(sample)
    _ = CMSampleBufferGetNumSamples(sample)
    let timestamp = CMSampleBufferGetPresentationTimeStamp(sample)
    if let description = CMSampleBufferGetFormatDescription(sample) {
        if let stream = CMAudioFormatDescriptionGetStreamBasicDescription(description) {
            _ = AVAudioFormat(streamDescription: stream)
            let layout = CMAudioFormatDescriptionGetChannelLayout(description, sizeOut: nil)
                .map { AVAudioChannelLayout(layout: $0) }
            _ = AVAudioFormat(streamDescription: stream, channelLayout: layout)
        }
    }
    _ = AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1)
    _ = AVAudioPCMBuffer(pcmFormat: buffer.format, frameCapacity: 32)
    _ = buffer.frameCapacity
    _ = UnsafeMutableAudioBufferListPointer(buffer.mutableAudioBufferList)
    _ = CMSampleBufferCopyPCMDataIntoAudioBufferList(
        sample, at: Int32(0), frameCount: Int32(1), into: buffer.mutableAudioBufferList)
    let host = CMClockGetHostTimeClock()
    _ = CMClockGetTime(host)
    _ = CMClockMakeHostTimeFromSystemUnits(0)
    if let source = session.synchronizationClock {
        _ = source.convertTime(timestamp, to: host)
    }
    _ = timestamp.isNumeric
    _ = timestamp.seconds
    _ = CMTimeGetSeconds(timestamp)
    _ = CMTimeRangeGetEnd(range)
    _ = CMTimeConvertScale(timestamp, timescale: 16_000, method: .roundTowardZero)
    _ = CMTimeConvertScale(timestamp, timescale: 16_000, method: .roundHalfAwayFromZero)
}

func converterDeclarations(converter: AVAudioConverter, input: AVAudioPCMBuffer,
                           output: AVAudioPCMBuffer) {
    converter.primeMethod = .none
    converter.downmix = true
    var error: NSError?
    let result = converter.convert(to: output, error: &error) { _, status in
        status.pointee = .haveData
        return input
    }
    switch result {
    case .haveData, .inputRanDry, .endOfStream, .error: break
    @unknown default: break
    }
    let temporary: AVAudioConverterInputStatus = .noDataNow
    let ended: AVAudioConverterInputStatus = .endOfStream
    _ = (temporary, ended)
}

func atomicDeclarations() {
    let state = Atomic<Int>(0)
    _ = state.compareExchange(expected: 0, desired: 1, ordering: .relaxed)
    _ = state.load(ordering: .relaxed)
    state.store(0, ordering: .relaxed)
}

@MainActor
func applicationDeclarations(pid: pid_t, notification: Notification) {
    if let app = NSRunningApplication(processIdentifier: pid) {
        _ = app.isTerminated
        _ = app.activationPolicy
        _ = app.localizedName
        _ = app.bundleIdentifier
        _ = app.launchDate
    }
    _ = NSWorkspace.didTerminateApplicationNotification
    _ = notification.userInfo?[NSWorkspace.applicationUserInfoKey]
}

func halDeclarations(device: AudioObjectID, input: UnsafePointer<AudioBufferList>,
                     timestamp: UnsafePointer<AudioTimeStamp>) {
    var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultInputDevice,
        mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    _ = AudioObjectHasProperty(device, &address)
    address.mSelector = kAudioHardwarePropertyDefaultOutputDevice
    address.mSelector = kAudioProcessPropertyDevices
    address.mScope = kAudioObjectPropertyScopeOutput
    let queue = DispatchQueue(label: "example.properties")
    let listener: AudioObjectPropertyListenerBlock = { _, _ in }
    _ = AudioObjectAddPropertyListenerBlock(device, &address, queue, listener)
    _ = AudioObjectRemovePropertyListenerBlock(device, &address, queue, listener)
    _ = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
    _ = timestamp.pointee.mFlags.contains(.hostTimeValid)
    let io: AudioDeviceIOBlock = { _, inputData, inputTime, _, _ in
        _ = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inputData))
        _ = inputTime.pointee.mFlags.contains(.hostTimeValid)
    }
    var identifier: AudioDeviceIOProcID?
    _ = AudioDeviceCreateIOProcIDWithBlock(&identifier, device, queue, io)
    let statuses: [OSStatus] = [kAudioDevicePermissionsError,
                               kAudioHardwareNotRunningError, kAudioHardwareBadObjectError]
    _ = statuses
}

final class ExampleSpeechDelegate: NSObject, AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {}
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {}
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {}
}

func readerDeclarations(delegate: ExampleSpeechDelegate, voiceID: String) {
    let synthesizer = AVSpeechSynthesizer()
    synthesizer.delegate = delegate
    let utterance = AVSpeechUtterance(string: "Example.")
    utterance.voice = AVSpeechSynthesisVoice(identifier: voiceID)
    synthesizer.speak(utterance)
    _ = synthesizer.stopSpeaking(at: .immediate)
    for voice in AVSpeechSynthesisVoice.speechVoices() {
        _ = voice.identifier
        _ = voice.language
        _ = voice.name
        _ = voice.voiceTraits.contains(.isPersonalVoice)
        _ = voice.voiceTraits.contains(.isNoveltyVoice)
    }
    let recognizer = NLLanguageRecognizer()
    recognizer.processString("Example.")
    _ = recognizer.languageHypotheses(withMaximum: 3)
    _ = NLLanguage.undetermined
}

#if HAS_SPEECH_ANALYZER_SDK
@available(macOS 26.0, *)
struct ExampleInputSequence: AsyncSequence {
    typealias Element = AnalyzerInput
    struct AsyncIterator: AsyncIteratorProtocol {
        mutating func next() async throws -> AnalyzerInput? { nil }
    }
    func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
}

@available(macOS 26.0, *)
func analyzerDeclarations(locale: Locale, buffer: AVAudioPCMBuffer) async throws {
    let speechPreset = SpeechTranscriber.Preset.progressiveTranscription
    let speech = SpeechTranscriber(locale: locale,
        transcriptionOptions: speechPreset.transcriptionOptions,
        reportingOptions: speechPreset.reportingOptions,
        attributeOptions: speechPreset.attributeOptions.union([.audioTimeRange]))
    let dictationPreset = DictationTranscriber.Preset.progressiveLongDictation
    let dictation = DictationTranscriber(locale: locale,
        contentHints: dictationPreset.contentHints,
        transcriptionOptions: dictationPreset.transcriptionOptions,
        reportingOptions: dictationPreset.reportingOptions,
        attributeOptions: dictationPreset.attributeOptions.union([.audioTimeRange]))
    let modules: [any SpeechModule] = [speech, dictation]
    let analyzer = SpeechAnalyzer(modules: modules)
    _ = AnalyzerInput(buffer: buffer, bufferStartTime: nil)
    try await analyzer.start(inputSequence: ExampleInputSequence())
    for try await result in speech.results {
        let generic: any SpeechModuleResult = result
        _ = generic.resultsFinalizationTime
        for run in result.text.runs { _ = run.audioTimeRange }
    }
    for try await result in dictation.results {
        let generic: any SpeechModuleResult = result
        _ = generic.resultsFinalizationTime
        for run in result.text.runs { _ = run.audioTimeRange }
    }
    switch await AssetInventory.status(forModules: modules) {
    case .installed, .downloading, .supported, .unsupported: break
    @unknown default: break
    }
    if let installation = try await AssetInventory.assetInstallationRequest(supporting: modules) {
        _ = installation.progress.isIndeterminate
        _ = installation.progress.fractionCompleted
    }
}
#endif
