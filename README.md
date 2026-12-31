# SwiftWebAudio

Swift 6.4 からブラウザの Web Audio API を呼び出す Swift Package です。SwiftMusic、譜面、楽器のプリセット、通信、UI に依存しません。

| 領域 | API |
| --- | --- |
| コンテキスト | [AudioContext、OfflineAudioContext、状態、レイテンシ、接続、AudioParam](Sources/WebAudio/Graph.swift) |
| 音源・エフェクト | [発振器、バッファ、ゲイン、波形整形](Sources/WebAudio/WebAudio.swift)、[定数、周期波、フィルター、遅延、コンプレッサー、畳み込み、空間音響、チャンネル分割と結合](Sources/WebAudio/Nodes.swift) |
| 自動化 | [再利用可能な AudioEnvelope](Sources/WebAudio/Envelope.swift)、時刻指定、ランプ、カーブ、キャンセル |
| 解析・入出力 | [PCM 読み書き、周波数応答、FFT、波形](Sources/WebAudio/PCM.swift)、[16 bit WAV 出力](Sources/WebAudio/Wave.swift) |
| ブラウザ連携 | [MediaStream、HTMLMediaElement、AudioWorklet](Sources/WebAudio/Media.swift)、音声デコード |

## 音を予約する

```swift
import WebAudio

func playTone(in context: AudioContext, frequency: Double) {
    let oscillator = context.createOscillator()
    let envelope = context.createGain()
    let start = context.currentTime + 0.02

    oscillator.setWaveform(.sine)
    oscillator.frequency.setValueAtTime(frequency, at: start)
    envelope.gain.setValueAtTime(0, at: start)
    envelope.gain.linearRampToValueAtTime(0.12, at: start + 0.01)
    envelope.gain.linearRampToValueAtTime(0, at: start + 0.25)
    oscillator.connect(envelope).connect(context.destination)
    oscillator.start(at: start)
    oscillator.stop(at: start + 0.26)
}
```

時刻はコンテキストの音声クロックに基づく秒数です。アプリ側でユーザー操作を受けてコンテキストを作成し、再生を開始してください。

## Swift Package Manager

パッケージの `dependencies` に以下を追加します。

```swift
.package(url: "https://github.com/1amageek/swift-web-audio.git", exact: "0.2.0")
```

利用するターゲットの `dependencies` に製品を指定します。

```swift
.product(name: "WebAudio", package: "swift-web-audio")
```

[Jam](https://github.com/1amageek/jam) では、SwiftPM が取得した同じバージョンの `Runtime/web-api.js` をホスト側にバンドルします。

Swift SDK for WebAssembly をインストールした環境で、次のコマンドでパッケージ単体をビルドできます。

```sh
swift build --swift-sdk swift-6.4.0-RELEASE_wasm
```

`WebAudio` 製品には型付き API の `WebAudio` と、ホストとの境界を担う `WebBindings` が含まれます。対象はブラウザ上で動く Swift/Wasm です。

## ホストとの接続

アプリの Wasm リアクターに [Runtime/web-api.js](Runtime/web-api.js) のインポートを渡します。WASI の初期化はアプリ側が担当します。

```js
import { bindings } from './Runtime/web-api.js'

const host = bindings(() => instance.exports.memory)
const instance = new WebAssembly.Instance(module, {
  wasi_snapshot_preview1: wasi.wasiImport,
  web: host.imports,
})
wasi.initialize(instance)
const engine = {}
button.onclick = () => host.run(instance.exports.play, [engine], [440])
```

以下は上の関数を呼ぶアプリ側の例です。リンク時に `play` をエクスポートします。

```swift
import WebBindings

@_cdecl("play")
public func play(_ frequency: Double) -> Int32 {
    let engine = JS.argument(0)
    if !engine["context"].present {
        engine["context"] = AudioContext().reference
    }
    let context = AudioContext(borrowing: engine["context"])
    let resumed = context.resume()
    playTone(in: context, frequency: frequency)
    return resumed.id
}
```

`JS` と各ノードの参照は、現在の同期呼び出しの間だけ有効です。呼び出しをまたぐ場合はホスト側で保持するか、Swift で `let handle = gain.retain()` を保存し、次の呼び出しで `handle.borrow()` します。最後のハンドルを破棄するとホスト側の保持も解除されます。ハンドルは生成元のリアクター専用です。接続解除、発音停止、コンテキストの終了はそれぞれ `disconnect()`、`stop(at:)`、`close()` で明示します。

## オフライン出力

```swift
func render() throws -> JS {
    let context = try OfflineAudioContext(channels: 2, length: 48_000, sampleRate: 48_000)
    let source = context.createOscillator()
    let gain = context.createGain()
    source.connect(gain).connect(context.destination)
    let envelope = try AudioEnvelope(initial: 0, segments: [
        .linear(to: 0.2, seconds: 0.01),
        .hold(seconds: 0.2),
        .exponential(to: 0.001, seconds: 0.7)
    ])
    let end = try envelope.schedule(on: gain.gain, at: 0)
    source.start(at: 0)
    source.stop(at: end)
    return context.startRendering()
}
```

ホストが返された Promise を `await` し、結果を次の呼び出しの第 1 引数に渡します。Swift では `let buffer = AudioBuffer(borrowing: JS.argument(0))` で受け取り、`try buffer.read(channel: 0)` で浮動小数点サンプルを取得できます。`try buffer.wavePCM16()` はモノラルまたはステレオを整数サンプルレートの RIFF/WAVE に変換します。範囲外は飽和処理し、非有限値は無音にします。大きなバッファでは出力全体のメモリが必要です。

## エラーと互換性

- `AudioEnvelope` は全区間の長さ、値、指数ランプの符号、時刻の精度を予約前に検証します。既存イベントとの競合は呼び出し側で管理します。
- Swift の検証エラーは `AudioError` です。低レベルのブラウザ API が投げた例外はホスト側で処理します。Promise を返す操作には `await` と例外処理が必要です。WebAssembly からの例外脱出では Swift の後処理を保証できません。
- `audioWorklet`、`supportsSuspension`、`cancelAndHold(at:)` などで対応状況を確認してください。AudioWorklet は安全なコンテキストでプロセッサーを読み込んでから使います。プロセッサーの例は [Tests/processor.js](Tests/processor.js) にあります。
- ブラウザ API にアクセスできるため、信頼できるモジュールにだけ `web` インポートを渡してください。ホストと Swift のソースは常に同じタグを使用します。

## 検証

Swift 6.4.0 と対応する Swift SDK for WebAssembly、Node.js 24、Chrome または Chromium、Firefox を用意します。npm の依存はテスト専用です。

```sh
swift build --swift-sdk swift-6.4.0-RELEASE_wasm
npm ci
npm test
export WASM_SDK=/path/to/wasm32-unknown-wasip1  # WASI.sdk を含むディレクトリ
export CHROME=/path/to/chrome
export FIREFOX=/path/to/firefox
npm run test:browser
```

[Swift のテスト用リアクター](Tests/Integration.swift) をコンパイルし、[ブラウザのテスト](Tests/suite.js) でローカルの HTTP サーバーから実行します。オフライン PCM、ライブ状態遷移、Worklet、MediaStream、参照寿命、エラーを検証します。物理デバイスやマイク権限は不要です。
