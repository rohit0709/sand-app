// The lock screen card for an open strength session (docs/design/session-logging.md §9).
// Compiled into both the app and the SandWidgets extension.

import ActivityKit
import AppIntents
import Foundation

@available(iOS 16.2, *)
struct SessionActivityAttributes: ActivityAttributes {
  let sessionId: Int
  let exercise: String

  struct ContentState: Codable, Hashable {
    /// "strength" or "bjj". An old payload without it is strength.
    var kind: String = "strength"
    var exercise: String = ""
    var setIndex: Int = 0
    var setsPlanned: Int = 1
    var setsDone: Int = 0
    var kg: Double = 0
    /// "kg" or "kg each".
    var unit: String = "kg"
    var bar: Double = 20
    /// Plates on one side, inner to outer.
    var perSide: [Double] = []
    /// Set while resting; the countdown runs on its own between updates.
    var restEnd: Date?
    var restTotal: Int = 0
    var feedbackTitle: String?
    /// "best", "better" or "same".
    var feedbackTone: String?
    var nextText: String?
    var targetReps: Int = 5
    var prReps: [Int] = []
    var bpm: Int?

    // BJJ (docs/design/bjj-session.md §6).
    /// "before", "round" or "rest".
    var bjjPhase: String?
    /// End of the round or rest; the countdown runs on its own.
    var phaseEnd: Date?
    var phaseTotal: Int = 0
    var roundIndex: Int = 0
    /// nil = open-ended.
    var roundsPlanned: Int?
    var roundsDone: Int = 0
    /// "subs", "pick:me", "pick:them", "another", "place", "effort" or "logged".
    var restStep: String?
    var usualGot: [String] = []
    var usualCaught: [String] = []
    var goalText: String?
    var sitOutNext: Bool = false
  }
}

@available(iOS 16.2, *)
extension SessionActivityAttributes.ContentState {
  /// Every key is optional, so an old strength payload still decodes.
  init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: Keys.self)
    var s = SessionActivityAttributes.ContentState()
    s.kind = try c.decodeIfPresent(String.self, forKey: .kind) ?? s.kind
    s.exercise = try c.decodeIfPresent(String.self, forKey: .exercise) ?? s.exercise
    s.setIndex = try c.decodeIfPresent(Int.self, forKey: .setIndex) ?? s.setIndex
    s.setsPlanned = try c.decodeIfPresent(Int.self, forKey: .setsPlanned) ?? s.setsPlanned
    s.setsDone = try c.decodeIfPresent(Int.self, forKey: .setsDone) ?? s.setsDone
    s.kg = try c.decodeIfPresent(Double.self, forKey: .kg) ?? s.kg
    s.unit = try c.decodeIfPresent(String.self, forKey: .unit) ?? s.unit
    s.bar = try c.decodeIfPresent(Double.self, forKey: .bar) ?? s.bar
    s.perSide = try c.decodeIfPresent([Double].self, forKey: .perSide) ?? s.perSide
    s.restEnd = try c.decodeIfPresent(Date.self, forKey: .restEnd)
    s.restTotal = try c.decodeIfPresent(Int.self, forKey: .restTotal) ?? s.restTotal
    s.feedbackTitle = try c.decodeIfPresent(String.self, forKey: .feedbackTitle)
    s.feedbackTone = try c.decodeIfPresent(String.self, forKey: .feedbackTone)
    s.nextText = try c.decodeIfPresent(String.self, forKey: .nextText)
    s.targetReps = try c.decodeIfPresent(Int.self, forKey: .targetReps) ?? s.targetReps
    s.prReps = try c.decodeIfPresent([Int].self, forKey: .prReps) ?? s.prReps
    s.bpm = try c.decodeIfPresent(Int.self, forKey: .bpm)
    s.bjjPhase = try c.decodeIfPresent(String.self, forKey: .bjjPhase)
    s.phaseEnd = try c.decodeIfPresent(Date.self, forKey: .phaseEnd)
    s.phaseTotal = try c.decodeIfPresent(Int.self, forKey: .phaseTotal) ?? s.phaseTotal
    s.roundIndex = try c.decodeIfPresent(Int.self, forKey: .roundIndex) ?? s.roundIndex
    s.roundsPlanned = try c.decodeIfPresent(Int.self, forKey: .roundsPlanned)
    s.roundsDone = try c.decodeIfPresent(Int.self, forKey: .roundsDone) ?? s.roundsDone
    s.restStep = try c.decodeIfPresent(String.self, forKey: .restStep)
    s.usualGot = try c.decodeIfPresent([String].self, forKey: .usualGot) ?? s.usualGot
    s.usualCaught = try c.decodeIfPresent([String].self, forKey: .usualCaught) ?? s.usualCaught
    s.goalText = try c.decodeIfPresent(String.self, forKey: .goalText)
    s.sitOutNext = try c.decodeIfPresent(Bool.self, forKey: .sitOutNext) ?? s.sitOutNext
    self = s
  }

  private enum Keys: String, CodingKey {
    case kind, exercise, setIndex, setsPlanned, setsDone, kg, unit, bar, perSide, restEnd, restTotal
    case feedbackTitle, feedbackTone, nextText, targetReps, prReps, bpm
    case bjjPhase, phaseEnd, phaseTotal, roundIndex, roundsPlanned, roundsDone, restStep
    case usualGot, usualCaught, goalText, sitOutNext
  }
}

/// Where a lock-screen button's tap goes. The app sets `handler` when Flutter
/// is up; until then taps wait in the App Group and Dart takes them at
/// start-up as `[{"action","value","at","session"}]`. The rep buttons are
/// action "reps" with the count as the value.
enum LogRepsRelay {
  static let group = "group.dev.trainingos.trainingOs"
  static let pendingKey = "liveActivity.pendingTaps"
  static var handler: ((String, String) -> Bool)?

  static func deliver(_ reps: Int) { deliver(action: "reps", value: String(reps)) }

  static func deliver(action: String, value: String) {
    if let h = handler, h(action, value) { return }
    let defaults = UserDefaults(suiteName: group)
    var taps = pending(defaults)
    var tap: [String: Any] = ["action": action, "value": value, "at": Date().timeIntervalSince1970]
    if #available(iOS 16.2, *),
       let id = Activity<SessionActivityAttributes>.activities.first?.attributes.sessionId {
      tap["session"] = id
    }
    taps.append(tap)
    // Keep the last 20; a locked phone in a bag cannot make more than that.
    defaults?.set(Array(taps.suffix(20)), forKey: pendingKey)
  }

  static func pending(_ defaults: UserDefaults?) -> [[String: Any]] {
    defaults?.array(forKey: pendingKey) as? [[String: Any]] ?? []
  }

  /// Returns the waiting taps and forgets them.
  static func take() -> [[String: Any]] {
    let defaults = UserDefaults(suiteName: group)
    let taps = pending(defaults)
    defaults?.removeObject(forKey: pendingKey)
    return taps
  }
}

@available(iOS 17.0, *)
struct LogRepsIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Log set"
  static var openAppWhenRun = false

  @Parameter(title: "Reps") var reps: Int

  init() {}
  init(reps: Int) { self.reps = reps }

  func perform() async throws -> some IntentResult {
    await MainActor.run { LogRepsRelay.deliver(reps) }
    return .result()
  }
}

/// A BJJ lock-screen button (docs/design/bjj-session.md §6): `action` is
/// noSubs, gotOne, gotCaught, sub, another, place, effort, sitOut or endRound;
/// `value` is its choice ("" when it has none).
@available(iOS 17.0, *)
struct SessionActionIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Log round"
  static var openAppWhenRun = false

  @Parameter(title: "Action") var action: String
  @Parameter(title: "Value") var value: String

  init() {}
  init(action: String, value: String = "") {
    self.action = action
    self.value = value
  }

  func perform() async throws -> some IntentResult {
    await MainActor.run { LogRepsRelay.deliver(action: action, value: value) }
    return .result()
  }
}
