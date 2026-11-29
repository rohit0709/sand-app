import ActivityKit
import Flutter
import UIKit

/// The app side of the lock-screen card (ios/SandWidgets/SessionLiveActivity.swift):
/// `start`, `update` and `end` drive one ActivityKit activity from JSON built in
/// lib/devices/live_activity.dart. A rep button on the card arrives as `logReps`.
final class LiveActivityBridge: NSObject {
  private var channel: FlutterMethodChannel?

  func register(_ channel: FlutterMethodChannel) {
    self.channel = channel
    LogRepsRelay.handler = { [weak self] action, value in
      guard let channel = self?.channel else { return false }
      if action == "reps", let reps = Int(value) {
        channel.invokeMethod("logReps", arguments: reps)
      } else {
        channel.invokeMethod("action", arguments: ["action": action, "value": value])
      }
      return true
    }
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      guard #available(iOS 16.2, *) else { return result(nil) }
      switch call.method {
      case "start", "update":
        guard let json = call.arguments as? String, let data = json.data(using: .utf8),
              let msg = try? JSONDecoder().decode(Message.self, from: data) else {
          return result(FlutterError(code: "args", message: "session JSON", details: nil))
        }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return result(nil) }
        self.apply(msg, restart: call.method == "start")
        result(nil)
      case "end":
        self.endAll()
        result(nil)
      case "takePending":
        // Seconds since 1970 tells Dart how old each tap is.
        result(LogRepsRelay.take())
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private struct Message: Decodable {
    let sessionId: Int
    let exercise: String
    let state: Wire
  }

  /// ContentState with the dates as seconds since 1970. Every key is optional;
  /// Dart sends the strength keys or the BJJ keys, by `kind`.
  private struct Wire: Decodable {
    var kind: String?
    var exercise: String?
    var setIndex: Int?
    var setsPlanned: Int?
    var setsDone: Int?
    var kg: Double?
    var unit: String?
    var bar: Double?
    var perSide: [Double]?
    var restEnd: Double?
    var restTotal: Int?
    var feedbackTitle: String?
    var feedbackTone: String?
    var nextText: String?
    var targetReps: Int?
    var prReps: [Int]?
    var bpm: Int?
    var bjjPhase: String?
    var phaseEnd: Double?
    var phaseTotal: Int?
    var roundIndex: Int?
    var roundsPlanned: Int?
    var roundsDone: Int?
    var restStep: String?
    var usualGot: [String]?
    var usualCaught: [String]?
    var goalText: String?
    var sitOutNext: Bool?
  }

  @available(iOS 16.2, *)
  private func apply(_ m: Message, restart: Bool) {
    let w = m.state
    var state = SessionActivityAttributes.ContentState()
    state.kind = w.kind ?? "strength"
    state.exercise = w.exercise ?? m.exercise
    state.setIndex = w.setIndex ?? 0
    state.setsPlanned = w.setsPlanned ?? 1
    state.setsDone = w.setsDone ?? 0
    state.kg = w.kg ?? 0
    state.unit = w.unit ?? "kg"
    state.bar = w.bar ?? 20
    state.perSide = w.perSide ?? []
    state.restEnd = w.restEnd.map { Date(timeIntervalSince1970: $0) }
    state.restTotal = w.restTotal ?? 0
    state.feedbackTitle = w.feedbackTitle
    state.feedbackTone = w.feedbackTone
    state.nextText = w.nextText
    state.targetReps = w.targetReps ?? 5
    state.prReps = w.prReps ?? []
    state.bpm = w.bpm
    state.bjjPhase = w.bjjPhase
    state.phaseEnd = w.phaseEnd.map { Date(timeIntervalSince1970: $0) }
    state.phaseTotal = w.phaseTotal ?? 0
    state.roundIndex = w.roundIndex ?? 0
    state.roundsPlanned = w.roundsPlanned
    state.roundsDone = w.roundsDone ?? 0
    state.restStep = w.restStep
    state.usualGot = w.usualGot ?? []
    state.usualCaught = w.usualCaught ?? []
    state.goalText = w.goalText
    state.sitOutNext = w.sitOutNext ?? false
    let content = ActivityContent(state: state, staleDate: nil)
    let mine = Activity<SessionActivityAttributes>.activities.filter { $0.attributes.sessionId == m.sessionId }
    if let a = mine.first {
      Task { await a.update(content) }
      return
    }
    // A different session's card is stale.
    endAll()
    do {
      _ = try Activity.request(
        attributes: SessionActivityAttributes(sessionId: m.sessionId, exercise: m.exercise),
        content: content, pushType: nil)
    } catch {
      NSLog("SAND live activity: \(error)")
    }
  }

  private func endAll() {
    guard #available(iOS 16.2, *) else { return }
    for a in Activity<SessionActivityAttributes>.activities {
      Task { await a.end(nil, dismissalPolicy: .immediate) }
    }
  }
}
