# Swift Web Audio

- Follow the [Web Audio specification](https://www.w3.org/TR/webaudio/) and [current editor's draft](https://webaudio.github.io/web-audio-api/). Check browser support against [MDN](https://developer.mozilla.org/en-US/docs/Web/API/Web_Audio_API) and [Web Platform Tests](https://github.com/web-platform-tests/wpt/tree/master/webaudio).
- Keep graph construction, scheduling, validation and typed audio operations in Swift. WebBindings and Runtime only bridge browser values. No application, music DSL, UI, or networking dependencies.
- Borrowed references expire at the end of a host call. Do not cache them. Explicitly test ownership across calls. Do not grant untrusted modules browser imports.
- Test actual Swift/Wasm in Chromium and Firefox. Assert PCM and timing as well as graph properties, error paths, cleanup and browser-specific capabilities. Update README and tests with public API changes.
