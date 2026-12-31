#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${WASM_SDK:?Set WASM_SDK to the SDK directory containing WASI.sdk}"
out=.build/integration
mkdir -p "$out"
flags=(-Osize -whole-module-optimization -module-cache-path "$out/cache"
  -enable-experimental-feature Extern -target wasm32-unknown-wasip1 -sdk "$WASM_SDK/WASI.sdk"
  -resource-dir "$WASM_SDK/swift.xctoolchain/usr/lib/swift_static" -static-stdlib
  -swift-version 6 -parse-as-library -I "$out")
for target in WebBindings WebAudio; do
  swiftc "${flags[@]}" -module-name "$target" -emit-module -emit-module-path "$out/$target.swiftmodule" \
    -emit-object -o "$out/$target.o" Sources/"$target"/*.swift
done
swiftc "${flags[@]}" -module-name Integration -Xclang-linker "-resource-dir=$WASM_SDK/swift.xctoolchain/usr/lib/clang" \
  -Xclang-linker -mexec-model=reactor -Xlinker --strip-all -Xlinker --export=exercise \
  Tests/Integration.swift "$out/WebAudio.o" "$out/WebBindings.o" -o "$out/Integration.wasm"
