import Testing
@testable import Talkify

struct SpeechResultAccumulatorTests {
  @Test func keepsLastVolatileResultWhenFinalizationEndsTheStream() {
    var accumulator = SpeechRecognitionService.ResultAccumulator()

    _ = accumulator.receive("Hello world", isFinal: false)

    #expect(accumulator.completedText == "Hello world")
  }

  private func brokenStream(
    _ words: [(text: String, isFinal: Bool)]
  ) -> AsyncThrowingStream<(String, Bool), any Error> {
    AsyncThrowingStream { continuation in
      for word in words {
        continuation.yield(word)
      }
      continuation.finish(throwing: CancellationError())
    }
  }

  @Test func keepsFinalizedTextAndOnlyTheLatestDraftWhenTheStreamBreaks() async throws {
    let words = try await SpeechRecognitionService.ResultAccumulator.words(
      in: brokenStream([("Hello", true), (" stale", false), (" world", false)]),
      report: { _ in },
      read: { $0 }
    )
    #expect(words == "Hello world")
  }

  @Test func aBrokenStreamWithNoWordsStillThrows() async {
    await #expect(throws: CancellationError.self) {
      try await SpeechRecognitionService.ResultAccumulator.words(
        in: brokenStream([(" ", false)]), report: { _ in }, read: { $0 }
      )
    }
  }

  @Test func replacesVolatileTextWhenAResultBecomesFinal() {
    var accumulator = SpeechRecognitionService.ResultAccumulator()

    _ = accumulator.receive("Hello", isFinal: false)
    _ = accumulator.receive("Hello", isFinal: true)
    _ = accumulator.receive(" world", isFinal: false)

    #expect(accumulator.completedText == "Hello world")
  }
}
