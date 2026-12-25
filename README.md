# Speech API probe

A noninteractive Apple Speech capability and compile probe for Talkify. The compile-only inventory targets arm64 macOS 15; APIs introduced in macOS 26 and 27 are enabled only when the installed SDK includes them. The log states which SDK gates ran. Runtime checks report device-specific support; generated voices are not a substitute for microphone or human-speech testing. No app code is executed by the compile-only inventory.

The Core Audio capture inventory is typechecked only and is never invoked. A signed app needs appropriate NSAudioCaptureUsageDescription metadata; compilation does not test TCC or permission behavior. Intel runtime results describe Intel only; arm64 cross-compilation does not establish Apple Silicon runtime behavior.
