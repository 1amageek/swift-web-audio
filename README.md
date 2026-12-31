# Swift Web Audio

ブラウザの Web Audio API を Swift 6.4 から操作する Swift Package です。リアルタイム再生とオフラインレンダリングで同じ音声グラフを使えます。ブラウザとの接続は [JavaScriptKit 0.66.0](https://github.com/swiftwasm/JavaScriptKit/tree/0.66.0) と JavaScriptEventLoop が担当します。

## 導入

```swift
// Package.swift の dependencies
.package(url: "https://github.com/1amageek/swift-web-audio.git", exact: "0.4.0")

// 利用するターゲットの dependencies
.product(name: "WebAudio", package: "swift-web-audio")
```

Swift 6.4.0 と対応する Swift SDK for WebAssembly を使用してください。アプリの WASI リアクターには JavaScriptKit の同じバージョンの SwiftRuntime を組み込み、非同期処理を始める前に JavaScriptEventLoop のグローバル実行器を一度だけインストールします。手動でホストを構成する場合はアプリからも JavaScriptKit と JavaScriptEventLoop に依存します。

- [JavaScriptKit の公式ガイド](https://swiftwasm.github.io/JavaScriptKit/)
- [SwiftPM の設定例](Package.swift) と [ブラウザ側の初期化](Tests/suite.js)
- [WebAudio だけを import するクライアント](Tests/Client.swift)

## リアルタイム再生

ユーザー操作を受けてコンテキストを開始します。アプリでコンテキストを保持し、使用後は `try await context.close()` で終了してください。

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

発音時刻はコンテキストの音声クロックに基づく秒数です。エンベロープは区間と時刻精度を予約前に検証します。既存の予約との重複は呼び出し側で管理してください。発音済みの音源は再利用できません。

## オフラインレンダリング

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

この例の出力は固定長の1秒です。WAV 出力はモノラルとステレオの整数サンプルレートに対応し、範囲外の値を飽和処理します。非有限値は無音になります。

| 領域 | 主な API |
| --- | --- |
| [コンテキストと自動化](Sources/WebAudio/WebAudio.swift) | AudioContext、OfflineAudioContext、AudioParam、AudioError |
| [グラフ](Sources/WebAudio/Graph.swift) | 接続、切断、発振器、ゲイン、チャンネル、波形整形 |
| [処理ノード](Sources/WebAudio/Nodes.swift) | 遅延、畳み込み、IIR、圧縮、空間音響、チャンネル分割と結合 |
| [解析](Sources/WebAudio/PCM.swift) | PCM、FFT、周波数応答、ループ再生 |
| [ブラウザ連携](Sources/WebAudio/Media.swift) | メディア要素、ストリーム、トラック、AudioWorklet |

## イベントとブラウザの対応状況

- `onEnded` と `onProcessorError` は一度だけ通知します。再登録すると前の処理を置き換えます。発音や処理を中止し、イベントを待たない場合は `try source.cancelOnEnded()` または `try node.cancelOnProcessorError()` を呼んでください。
- `param.supportsAutomationRate` でプロパティの有無を確認できます。未対応の場合、`try param.setAutomationRate(.control)` は `AudioError.unsupported("automationRate")` を投げます。対応するブラウザでも、変更できるレートはパラメータによって異なります。
- `MediaElement` は `try await element.play()`、`try element.pause()`、`try element.seek(to: seconds)`、`try element.setPlaybackRate(0.75)` に対応します。再生許可の拒否も捕捉してください。
- `try node.port.onMessage { message in … }` は文字列を継続して受信します。不要になったら `cancelOnMessage()` または `close()` で購読を解除します。

## 0.2 からの移行

- `import WebAudio` だけで音声を操作できます。旧 WebBindings と Runtime/web-api.js を外してください。
- `AudioObject` とそのサブクラスは `@MainActor` で扱います。通常の Swift 参照として保持し、呼び出しや `await` をまたいで使用できます。旧 `retain()` と `borrow()` は不要です。ARC による参照の解放と、接続解除、発音停止、コンテキスト終了は別の操作です。
- `gain.gain.value = 0.5` は `try gain.gain.setValue(0.5)`、`buffer.copyToChannel` は `try buffer.write(_:channel:offset:)` に変更します。
- `resume`、`suspend`、`close`、`startRendering`、`decodeAudioData`、`addModule` は `try await` で呼びます。ブラウザの例外と Promise の拒否は `AudioError.browser(name:message:)`、未対応のメソッドは `AudioError.unsupported` として処理できます。
- ブラウザが持つ既存のオブジェクトを取り込むホスト専用の `Interop` SPI は安定 API の対象外です。異なる型の JS オブジェクトを渡すと実行時エラーになります。
- AudioWorklet は安全なコンテキストでモジュールを読み込んでから使用します。マイクやカメラの許可はアプリが管理します。

## テスト

Node.js 24、Chromium、Firefox と Swift SDK を用意します。SDK を別のディレクトリに配置した場合は `SWIFT_SDKS_PATH` に artifactbundle の親ディレクトリを指定します。

```sh
npm ci
export CHROME=/path/to/chromium
export FIREFOX=/path/to/firefox
npm test
```

テストは SwiftPM で Wasm を生成し、両ブラウザで PCM、演奏時刻、ライフサイクル、例外後の復帰、非同期レンダリングを検証します。npm の依存はテスト専用です。

初回は JavaScriptKit のマクロに必要な SwiftSyntax をホスト用にコンパイルする場合があります。時間がかかるため、継続的なテストでは Swift のバージョンと Package.resolved に合わせて SwiftPM のビルドキャッシュを保持してください。
