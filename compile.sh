#!/bin/bash
# Declaration checks only: this script never runs a compiled program.
set -eo pipefail
cd "$(dirname "$0")"
sw_vers
uname -m
xcodebuild -version
swiftc --version
sdk=$(xcrun --sdk macosx --show-sdk-version)
sdk_major=${sdk%%.*}
if ! [[ "$sdk_major" =~ ^[0-9]+$ ]]; then
  echo 'Invalid SDK version' >&2
  exit 2
fi
flags=()
if (( sdk_major >= 26 )); then flags+=(-D HAS_SPEECH_ANALYZER_SDK); fi
if (( sdk_major >= 27 )); then flags+=(-D HAS_MACOS_27_SDK); fi
printf 'SDK: %s; declaration gates: %s\n' "$sdk" "${flags[*]:-none}"
for architecture in arm64 x86_64; do
  printf 'Typechecking %s, deployment target macOS 15\n' "$architecture"
  swiftc -typecheck -swift-version 5 -warnings-as-errors \
    -target "${architecture}-apple-macos15.0" "${flags[@]}" \
    api-compile.swift capture-compile.swift sdk-coverage.swift
done
printf 'All enabled declarations typechecked; no runtime claim.\n'
