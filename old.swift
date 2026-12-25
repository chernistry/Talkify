import Foundation
import Speech

setvbuf(stdout, nil, _IOLBF, 0)
print("## SFSpeechRecognizer")
print("authorization \(SFSpeechRecognizer.authorizationStatus().rawValue) (0 = nobody asked)")
let all = SFSpeechRecognizer.supportedLocales().map(\.identifier).sorted()
print("supported (\(all.count)) \(all.joined(separator: " "))")
var here: [String] = [], away: [String] = []
for name in all {
  guard let one = SFSpeechRecognizer(locale: Locale(identifier: name)) else { print("\(name): none"); continue }
  if one.supportsOnDeviceRecognition { here.append(name) } else { away.append(name) }
}
print("on the device (\(here.count)) \(here.joined(separator: " "))")
print("on-device support false (reason unspecified) (\(away.count)) \(away.joined(separator: " "))")
