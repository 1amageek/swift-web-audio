# Swift Web Audio

Build audio graphs in Swift 6.4 for real-time playback and offline rendering in the browser. Swift Web Audio uses [JavaScriptKit 0.66.0](https://github.com/swiftwasm/JavaScriptKit/tree/0.66.0) and JavaScriptEventLoop to access the Web Audio API from WebAssembly.

## Installation

Use Swift 6.4.0 and the matching Swift SDK for WebAssembly. Add the package and its `WebAudio` product to your SwiftPM manifest.

```swift
// Add to the package dependencies in Package.swift
.package(url: "https://github.com/1amageek/swift-web-audio.git", exact: "0.4.0")

// Add to the dependencies of your app target
.product(name: "WebAudio", package: "swift-web-audio")
```

Use the `SwiftRuntime` from the same JavaScriptKit release to load your app's WASI reactor. Before starting asynchronous work, call `JavaScriptEventLoop.installGlobalExecutor()` once. If you configure the host manually, also add `JavaScriptKit` and `JavaScriptEventLoop` as dependencies of your app target.

- [JavaScriptKit documentation](https://swiftwasm.github.io/JavaScriptKit/)
- [SwiftPM configuration](Package.swift) and [browser initialization](Tests/suite.js)
- [Example client that imports only WebAudio](Tests/Client.swift)

## Real-time playback

Call `playTone` from a user interaction, such as a button click, so the browser can allow playback. Keep the context alive between calls and use `try await context.close()` when you finish using it.

```swift
import WebAudio

@MainActor
func playTone(in context: AudioContext, frequency: Double) async throws {
    try await context.resume()
    let oscillator = try context.createOscillator()
    let gain = try context.createGain()
    try oscillator.connect(gain).connect(context.destination)
    let start = context.currentTime + 0.02
    try oscillator.setWaveform(.sine)
    try oscillator.frequency.setValueAtTime(frequency, at: start)
    let envelope = try AudioEnvelope(initial: 0, segments: [
        .linear(to: 0.12, seconds: 0.01),
        .hold(seconds: 0.08),
        .linear(to: 0, seconds: 0.15)
    ])
    let end = try envelope.schedule(on: gain.gain, at: start)
    try oscillator.start(at: start)
    try oscillator.stop(at: end)
}
```

Schedule events in seconds on the audio context's clock. The envelope validates each segment and checks timing precision before scheduling. Your app must handle overlaps with existing automation. Create a new source for each playback because a source can start only once.

## Offline rendering

This example decodes audio and renders one second of stereo sound at 48 kHz. It returns the result as a 16-bit PCM WAV file.

```swift
import WebAudio

@MainActor
func render(_ encodedAudio: [UInt8]) async throws -> [UInt8] {
    let context = try OfflineAudioContext(channels: 2, length: 48_000, sampleRate: 48_000)
    let buffer = try await context.decodeAudioData(encodedAudio)
    let source = try context.createBufferSource()
    try source.setBuffer(buffer)
    try source.connect(context.destination)
    try source.start()
    let rendered = try await context.startRendering()
    return try rendered.wavePCM16()
}
```

The WAV encoder supports mono and stereo buffers with integer sample rates. It clamps out-of-range samples and replaces nonfinite values with silence.

## API overview

| Area | Features |
| --- | --- |
| [Contexts and automation](Sources/WebAudio/WebAudio.swift) | `AudioContext`, `OfflineAudioContext`, `AudioParam`, `AudioError` |
| [Audio graph](Sources/WebAudio/Graph.swift) | Connections, oscillators, gain, channels, and wave shaping |
| [Envelopes](Sources/WebAudio/Envelope.swift) | Segment validation and parameter scheduling |
| [Processing nodes](Sources/WebAudio/Nodes.swift) | Delay, convolution, IIR filters, compression, spatial audio, and channel splitting and merging |
| [Buffers and analysis](Sources/WebAudio/PCM.swift) | PCM samples, FFT analysis, frequency response, and looping |
| [WAV export](Sources/WebAudio/Wave.swift) | 16-bit PCM encoding |
| [Browser integration](Sources/WebAudio/Media.swift) | Media elements, streams, tracks, and AudioWorklet |

## Events and browser support

- **Event handlers.** `onEnded` and `onProcessorError` fire once per registration. Registering a new handler replaces the previous one. If you stop waiting for an event, call `try source.cancelOnEnded()` or `try node.cancelOnProcessorError()` to release the handler.
- **Automation rates.** Check `param.supportsAutomationRate` before changing the rate. If the property is missing, `try param.setAutomationRate(.control)` throws `AudioError.unsupported("automationRate")`. Even when the browser supports the property, some parameters have a fixed rate.
- **Media playback.** Use `try await element.play()`, `try element.pause()`, `try element.seek(to: seconds)`, and `try element.setPlaybackRate(0.75)` with a `MediaElement`. Handle errors when the browser denies playback.
- **Worklet messages.** Use `try node.port.onMessage { message in print(message) }` to receive string messages. Call `try node.port.cancelOnMessage()` to unsubscribe or `try node.port.close()` to close the port.

## Migrating from 0.2

- Remove the old WebBindings dependency and `Runtime/web-api.js`. For audio operations, you only need `import WebAudio`.
- Use `AudioObject` and its subclasses on `@MainActor`. Keep ordinary Swift references across calls and suspension points. You can remove calls to `retain()` and `borrow()`. Manage node disconnection, source playback, and context shutdown separately from ARC.
- Replace `gain.gain.value = 0.5` with `try gain.gain.setValue(0.5)`. Replace `buffer.copyToChannel` with `try buffer.write(samples, channel: 0, offset: 0)`.
- Use `try await` for context operations such as `resume`, `suspend`, `close`, `startRendering`, and `decodeAudioData`, and for `audioWorklet.addModule`. Catch `AudioError.browser(name:message:)` for browser exceptions and rejected promises, and `AudioError.unsupported` for missing methods.
- The host-only `Interop` SPI wraps existing JavaScript objects. It falls outside the stable API. Passing an object of the wrong type can cause a runtime error.
- Load AudioWorklet modules in a secure context before using them. Your app manages microphone and camera permissions.

## Running the tests

Install Node.js 24, Chromium, Firefox, and the Swift toolchain and SDK listed above. If you installed the SDK in a custom directory, set `SWIFT_SDKS_PATH` to the parent directory of the `.artifactbundle`.

```sh
npm ci
export CHROME=/path/to/chromium
export FIREFOX=/path/to/firefox
npm test
```

SwiftPM builds the WebAssembly module. The test suite runs it in both browsers and checks PCM samples, playback timing, object lifetimes, error recovery, and asynchronous rendering. Only the tests require npm dependencies.

The first build may compile SwiftSyntax on the host for JavaScriptKit macros. To speed up subsequent CI runs, cache the SwiftPM build directory using the Swift version and `Package.resolved` as the cache key.
