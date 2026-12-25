// Compile-only declarations: these functions are never called by the probe.
// https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps
import Foundation
import AppKit
import CoreAudio
import CoreAudioTypes
import AudioToolbox

@MainActor
func applicationInventorySurface() {
    for app in NSWorkspace.shared.runningApplications {
        _ = app.bundleIdentifier
        _ = app.processIdentifier
        _ = app.launchDate
    }
}

func captureAPISurface(processes: [AudioObjectID], pid: pid_t, device: AudioObjectID) {
    let description = CATapDescription(monoMixdownOfProcesses: processes)
    description.uuid = UUID()
    description.isPrivate = true
    description.isExclusive = false
    description.muteBehavior = .unmuted
    #if HAS_SPEECH_ANALYZER_SDK
    if #available(macOS 26.0, *) { description.isProcessRestoreEnabled = false }
    #endif
    var tap = AudioObjectID(kAudioObjectUnknown)
    _ = AudioHardwareCreateProcessTap(description, &tap)
    var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyTranslatePIDToProcessObject,
        mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    var pidValue = pid
    var object = AudioObjectID(kAudioObjectUnknown)
    var size = UInt32(MemoryLayout<AudioObjectID>.size)
    _ = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address,
        UInt32(MemoryLayout<pid_t>.size), &pidValue, &size, &object)
    address.mSelector = kAudioHardwarePropertyProcessObjectList
    _ = AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size)
    _ = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &object)
    address.mSelector = kAudioProcessPropertyPID
    _ = AudioObjectGetPropertyData(object, &address, 0, nil, &size, &pidValue)
    address.mSelector = kAudioProcessPropertyBundleID
    var bundle: CFString = "" as CFString
    size = UInt32(MemoryLayout<CFString>.size)
    _ = AudioObjectGetPropertyData(object, &address, 0, nil, &size, &bundle)
    address.mSelector = kAudioTapPropertyFormat
    var format = AudioStreamBasicDescription()
    size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
    _ = AudioObjectGetPropertyData(tap, &address, 0, nil, &size, &format)
    address.mSelector = kAudioTapPropertyUID
    var uid: CFString = "" as CFString
    size = UInt32(MemoryLayout<CFString>.size)
    _ = AudioObjectGetPropertyData(tap, &address, 0, nil, &size, &uid)
    let config: [String: Any] = [
        kAudioAggregateDeviceUIDKey: "example.aggregate",
        kAudioAggregateDeviceNameKey: "Example",
        kAudioAggregateDeviceIsPrivateKey: true,
        kAudioAggregateDeviceTapAutoStartKey: true,
        kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: uid,
                                           kAudioSubTapDriftCompensationKey: true]]
    ]
    var aggregate = AudioObjectID(kAudioObjectUnknown)
    _ = AudioHardwareCreateAggregateDevice(config as CFDictionary, &aggregate)
    address.mSelector = kAudioAggregateDevicePropertyTapList
    var list: CFArray = [] as CFArray
    size = UInt32(MemoryLayout<CFArray>.size)
    _ = AudioObjectGetPropertyData(aggregate, &address, 0, nil, &size, &list)
    _ = AudioObjectSetPropertyData(aggregate, &address, 0, nil, size, &list)
    let listener: AudioObjectPropertyListenerBlock = { _, _ in }
    _ = AudioObjectAddPropertyListenerBlock(device, &address, nil, listener)
    _ = AudioObjectRemovePropertyListenerBlock(device, &address, nil, listener)
    var io: AudioDeviceIOProcID?
    _ = AudioDeviceCreateIOProcIDWithBlock(&io, aggregate, nil) { _, _, _, _, _ in }
    if let io {
        _ = AudioDeviceStart(aggregate, io)
        _ = AudioDeviceStop(aggregate, io)
        _ = AudioDeviceDestroyIOProcID(aggregate, io)
    }
    _ = AudioHardwareDestroyAggregateDevice(aggregate)
    _ = AudioHardwareDestroyProcessTap(tap)
}
