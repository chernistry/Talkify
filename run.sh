#!/bin/bash
# Which languages does this macOS recognise on the device, and how do the words arrive? Artificial voices read made-up sentences.
set -u
cd "$(dirname "$0")"; W=$(mktemp -d)
sw_vers; sysctl -n machdep.cpu.brand_string hw.model kern.hv_vmm_present; csrutil status; xcodebuild -version | head -1; xcrun --show-sdk-version
echo "## voices"; say -v '?' | grep -E 'ru_RU|he_IL|en_US|de_DE' | cut -c1-60
swiftc -O old.swift -o "$W/old" && "$W/old"
if [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 26 ]; then
  voice() { v=$(say -v '?' | grep "$1" | grep -E "$2" | head -1 | sed -E 's/ +[a-z]{2,3}_[A-Z0-9]{2,3} .*//'); [ -n "$v" ] && say -v "$v" -o "$W/$1.aiff" "$3" && afconvert -f WAVE -d LEI16@44100 -c 1 "$W/$1.aiff" "$W/$1.wav" && echo "$1 read by $v: $3"; }
  voice en_US 'Samantha|Fred|Alex' 'Write an email to my landlord. The heating has been broken since Monday, and I expect somebody by Thursday. It was 89 euros.'
  voice ru_RU '.' 'Напиши письмо хозяину квартиры. Отопление не работает с понедельника, и я жду мастера до четверга. Обогреватель стоил 89 евро.'
  voice de_DE 'Anna' 'Schreib meinem Vermieter eine E-Mail. Die Heizung ist seit Montag kaputt.'
  voice he_IL '.' 'כתוב מכתב לבעל הדירה. החימום לא עובד מיום שני.'
  swiftc -O -parse-as-library -swift-version 5 new.swift -o "$W/new" || exit 1
  files=(); for l in en_US ru_RU de_DE he_IL; do [ -s "$W/$l.wav" ] && files+=("$l=$W/$l.wav"); done
  "$W/new" "${files[@]}" & p=$!
  ( sleep 480; kill $p 2>/dev/null && echo "stopped after eight minutes" ) & k=$!
  wait $p; echo "exit $?"; kill $k 2>/dev/null
fi
exit 0
