#!/bin/bash
# Public, noninteractive speech capability and compile probe.
set -eo pipefail
cd "$(dirname "$0")"
W=$(mktemp -d)
trap 'rm -f "$W"/*; rmdir "$W"' EXIT
printf '## System\n'
sw_vers
uname -m
sysctl -n machdep.cpu.brand_string hw.model 2>/dev/null || true
sysctl -n kern.hv_vmm_present 2>/dev/null || true
xcodebuild -version
swiftc --version
sdk=$(xcrun --sdk macosx --show-sdk-version)
printf 'macOS SDK %s\n' "$sdk"
sdk_major=${sdk%%.*}
flags=()
if (( sdk_major >= 26 )); then flags+=(-D HAS_SPEECH_ANALYZER_SDK); fi
if (( sdk_major >= 27 )); then flags+=(-D HAS_MACOS_27_SDK); fi
printf '## Compile-only API inventory, deployment target arm64 macOS 15\n'
printf 'SDK gates: %s\n' "${flags[*]:-none}"
swiftc -typecheck -swift-version 5 -warnings-as-errors -target arm64-apple-macos15.0 "${flags[@]}" api-compile.swift capture-compile.swift
printf 'API inventory typecheck passed for enabled SDK gates\n'
if [[ $(uname -m) == x86_64 ]]; then
  printf '## Native Intel API typecheck, deployment target macOS 15\n'
  swiftc -typecheck -swift-version 5 -warnings-as-errors -target x86_64-apple-macos15.0 "${flags[@]}" api-compile.swift capture-compile.swift
fi
printf '## Voices\n'
say -v '?' | grep -E 'ru_RU|he_IL|en_US|de_DE' | cut -c1-60 || true
swiftc -O old.swift -o "$W/old"
"$W/old"
if (( $(sw_vers -productVersion | cut -d. -f1) >= 26 )); then
  if (( sdk_major < 26 )); then echo 'ERROR: SDK 26 or newer required on this host' >&2; exit 1; fi
  voice() {
    local v
    v=$(say -v '?' | grep "$1" | grep -E "$2" | head -1 | sed -E 's/ +[a-z]{2,3}_[A-Z0-9]{2,3} .*//' || true)
    if [[ -z "$v" ]]; then printf '%s voice unavailable; skipped\n' "$1"; return; fi
    say -v "$v" -o "$W/$1.aiff" "$3"
    afconvert -f WAVE -d LEI16@44100 -c 1 "$W/$1.aiff" "$W/$1.wav"
    printf '%s read by %s\n' "$1" "$v"
  }
  voice en_US 'Samantha|Fred|Alex' 'Please send a note about the heating.'
  voice ru_RU '.' 'Пожалуйста, напиши письмо об отоплении.'
  voice de_DE 'Anna' 'Bitte schreibe eine Nachricht über die Heizung.'
  voice he_IL '.' 'כתוב הודעה על החימום.'
  swiftc -O -parse-as-library -swift-version 5 new.swift -o "$W/new"
  files=(); for l in en_US ru_RU de_DE he_IL; do [[ -s "$W/$l.wav" ]] && files+=("$l=$W/$l.wav"); done
  if (( ${#files[@]} == 0 )); then echo 'No synthetic audio available; transcription skipped'; fi
  "$W/new" "${files[@]}" & p=$!
  ( sleep 480; echo 'ERROR: probe timed out after eight minutes' >&2; kill "$p" 2>/dev/null || true ) & k=$!
  status=0
  wait "$p" || status=$?
  kill "$k" 2>/dev/null || true
  wait "$k" 2>/dev/null || true
  if (( status != 0 )); then echo "ERROR: transcription probe exited $status" >&2; exit "$status"; fi
fi
