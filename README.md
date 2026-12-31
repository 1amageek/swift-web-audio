# SwiftWebAudio

Swift 6.4 からブラウザの Web Audio API を呼び出す Swift Package です。SwiftMusic、譜面、楽器のプリセット、通信、UI に依存しません。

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
.package(url: "https://github.com/1amageek/swift-web-audio.git", exact: "0.1.0")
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

`JS` と各ノードの参照は、現在の同期呼び出しの間だけ有効です。複数回使うオブジェクトはホスト側に保持し、呼び出しごとに借り直します。Promise はホストに返して完了を待ちます。ブラウザ API にアクセスできるため、信頼できるアプリのモジュールにだけインポートを渡してください。


## 検証

Swift SDK でのビルドに加え、Node.js 24 で `node --test Tests/*.test.mjs` を実行すると、ホストの参照と音声データの受け渡しを確認できます。
