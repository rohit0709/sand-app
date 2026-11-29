// Lock screen and Dynamic Island for an open strength session
// (docs/design/session-logging.md §9). The app starts, updates and ends the
// activity (Runner/LiveActivityBridge.swift); the rest countdown runs here on
// its own, so nothing needs to be pushed while it counts.

import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// Graphite, both appearances (docs/design/widgets.md): the card follows the
/// phone. The accent is ink; colour is data only (Load, rest, PR, heart).
private enum Card {
  static let text = Palette.text
  static let secondary = Palette.secondary
  static let tertiary = Palette.tertiary
  /// Filled actions and progress: ink.
  static let ink = Palette.text
  static let onInk = Palette.onInk
  static let ground = Palette.dyn(0xFFFFFF, 0x151618)
  static let button = Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.09)
                                                                     : UIColor.black.withAlphaComponent(0.06) })
  /// Round (Load) and rest (recovery) colours.
  static let ember = Palette.strain
  static let sage = Palette.dyn(0x077556, 0x33D5A1)
  static let heart = Palette.dyn(0xD12B7E, 0xEA689F)
}

private typealias State = SessionActivityAttributes.ContentState

private func kgText(_ kg: Double) -> String {
  kg == kg.rounded() ? String(Int(kg)) : String(format: "%g", (kg * 100).rounded() / 100)
}

private func tone(_ s: State) -> Color {
  switch s.feedbackTone {
  case "best": return Card.sage
  case "better": return Card.text
  default: return Card.secondary
  }
}

private func restRange(_ s: State) -> ClosedRange<Date>? {
  guard let end = s.restEnd else { return nil }
  let start = end.addingTimeInterval(-Double(max(s.restTotal, 1)))
  return start...end
}

private func isResting(_ s: State, at now: Date = Date()) -> Bool {
  guard let end = s.restEnd else { return false }
  return end > now
}

// MARK: Pieces

private struct Orb: View {
  var size: CGFloat = 20
  var body: some View {
    Circle()
      .fill(RadialGradient(colors: [.white, Color(red: 0.75, green: 0.76, blue: 0.78),
                                    Color(red: 0.37, green: 0.39, blue: 0.41)],
                           center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: size * 0.8))
      .frame(width: size, height: size)
  }
}

private struct Dots: View {
  let s: State
  var body: some View {
    HStack(spacing: 4) {
      ForEach(0..<max(s.setsPlanned, 1), id: \.self) { i in
        Circle()
          .fill(i < s.setsDone ? Card.ink : Color.clear)
          .overlay(Circle().stroke(i == s.setsDone ? Card.ink : Card.tertiary, lineWidth: 1))
          .frame(width: 6, height: 6)
      }
    }
  }
}

/// A ring that counts down by itself.
private struct RestRing: View {
  let s: State
  var size: CGFloat = 58
  var body: some View {
    if let range = restRange(s) {
      ProgressView(timerInterval: range, countsDown: true, label: { EmptyView() }, currentValueLabel: { EmptyView() })
        .progressViewStyle(.circular)
        .tint(Card.ink)
        .frame(width: size, height: size)
        .overlay(
          Text(timerInterval: range, countsDown: true, showsHours: false)
            .font(geist(size * 0.3, 500))
            .foregroundStyle(Card.text)
            .multilineTextAlignment(.center)
            .frame(width: size * 0.7))
    }
  }
}

private struct RepButtons: View {
  let s: State
  var body: some View {
    let t = s.targetReps
    HStack(spacing: 8) {
      ForEach([max(t - 1, 1), t, t + 1], id: \.self) { n in
        Button(intent: LogRepsIntent(reps: n)) {
          HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text("\(n)").font(geist(n == t ? 22 : 20, n == t ? 600 : 400))
              .foregroundStyle(n == t ? Card.onInk : Card.text)
            if s.prReps.contains(n) {
              Text("PR").font(geist(9, 700)).tracking(1).foregroundStyle(n == t ? Card.onInk : Card.sage)
            }
          }
          .frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44)
          // The target is filled sand, as on the session screen (§9).
          .background(RoundedRectangle(cornerRadius: 16).fill(n == t ? Card.ink : Card.button))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Log \(n) reps")
      }
    }
  }
}

// MARK: Mini bar (§3.1 at half scale)

private struct MiniBar: View {
  let s: State
  var height: CGFloat = 78

  private static let radius: [Double: Double] = [25: 70, 20: 66, 15: 57, 10: 48, 5: 36, 2.5: 28, 1.25: 23]
  private static let thick: [Double: Double] = [25: 24, 20: 21, 15: 18, 10: 15, 5: 11, 2.5: 9, 1.25: 7]
  private static let k = 0.62

  private static func spec(_ kg: Double) -> (r: Double, t: Double) {
    let keys = radius.keys.sorted(by: >)
    let key = keys.first(where: { $0 <= kg + 0.001 }) ?? keys.last!
    return (radius[key]!, thick[key]!)
  }

  private static func hex(_ v: UInt32, _ a: Double = 1) -> Color {
    Color(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255,
          blue: Double(v & 0xFF) / 255, opacity: a)
  }

  private static let metal = Gradient(stops: [
    .init(color: hex(0xB1B2B5), location: 0), .init(color: hex(0x757679), location: 0.35),
    .init(color: hex(0x414245), location: 0.7), .init(color: hex(0x26272A), location: 1)])
  private static let band = Gradient(stops: [
    .init(color: hex(0xE6CBA6), location: 0), .init(color: hex(0xC8A57A), location: 0.25),
    .init(color: hex(0x8E6C47), location: 0.75), .init(color: hex(0x5E452B), location: 1)])
  private static let face = Gradient(stops: [
    .init(color: hex(0xF6E3C8), location: 0), .init(color: hex(0xE3C49F), location: 0.6),
    .init(color: hex(0xC6A276), location: 1)])

  /// A cylinder along x: back cap, side, then the face.
  private static func cylinder(_ c: inout GraphicsContext, x0: Double, x1: Double, cy: Double, r: Double,
                               side: Gradient, face f: Gradient?, faceColor: Color? = nil) {
    let rx = r * k
    let back = Path(ellipseIn: CGRect(x: x0 - rx, y: cy - r, width: rx * 2, height: r * 2))
    c.fill(back, with: .linearGradient(side, startPoint: CGPoint(x: 0, y: cy - r), endPoint: CGPoint(x: 0, y: cy + r)))
    let body = CGRect(x: x0, y: cy - r, width: x1 - x0, height: r * 2)
    c.fill(Path(body), with: .linearGradient(side, startPoint: CGPoint(x: 0, y: cy - r), endPoint: CGPoint(x: 0, y: cy + r)))
    let faceRect = CGRect(x: x1 - rx, y: cy - r, width: rx * 2, height: r * 2)
    let facePath = Path(ellipseIn: faceRect)
    if let f = f {
      c.fill(facePath, with: .radialGradient(f, center: CGPoint(x: x1 - rx * 0.4, y: cy - r * 0.4), startRadius: 0, endRadius: r * 1.2))
    } else if let col = faceColor {
      c.fill(facePath, with: .color(col))
    }
  }

  var body: some View {
    let sides = s.perSide
    let label = sides.isEmpty ? "Bar \(kgText(s.bar)) kg"
      : "Bar \(kgText(s.bar)) kg with " + sides.map { kgText($0) }.joined(separator: " + ") + " each side"
    Canvas { ctx, size in
      let sc = size.width / 360
      var c = ctx
      c.translateBy(x: 14 * sc, y: size.height / 2 - 100 * sc)
      c.scaleBy(x: sc, y: sc)
      let cy = 100.0
      // Shadow under the sleeve.
      c.fill(Path(ellipseIn: CGRect(x: 100, y: cy + 14, width: 240, height: 12)), with: .color(.black.opacity(0.5)))
      MiniBar.cylinder(&c, x0: -10, x1: 112, cy: cy, r: 7, side: MiniBar.metal, face: nil, faceColor: MiniBar.hex(0x757679))
      MiniBar.cylinder(&c, x0: 112, x1: 124, cy: cy, r: 23, side: MiniBar.metal, face: nil, faceColor: MiniBar.hex(0x97989B))
      MiniBar.cylinder(&c, x0: 124, x1: 342, cy: cy, r: 13, side: MiniBar.metal, face: nil, faceColor: MiniBar.hex(0xB1B2B5))
      var x = 128.0
      var outerFace = 124.0
      for (i, kg) in sides.enumerated() {
        let (r, t) = MiniBar.spec(kg)
        MiniBar.cylinder(&c, x0: x, x1: x + t, cy: cy, r: r, side: MiniBar.band, face: MiniBar.face)
        let rx = r * MiniBar.k
        let fx = x + t
        // Groove at 86 %.
        c.stroke(Path(ellipseIn: CGRect(x: fx - rx * 0.86, y: cy - r * 0.86, width: rx * 1.72, height: r * 1.72)),
                 with: .color(MiniBar.hex(0x5E452B, 0.3)), lineWidth: 1.2)
        c.stroke(Path(ellipseIn: CGRect(x: fx - rx, y: cy - r, width: rx * 2, height: r * 2)),
                 with: .color(MiniBar.hex(0x5E452B, 0.5)), lineWidth: 1)
        c.fill(Path(ellipseIn: CGRect(x: fx - 16 * MiniBar.k, y: cy - 16, width: 32 * MiniBar.k, height: 32)),
               with: .color(MiniBar.hex(0x3A2C1C)))
        // Stamp: the outer plate, or the visible ring of one with a smaller plate in front.
        let nextR = i + 1 < sides.count ? MiniBar.spec(sides[i + 1]).r : 0
        if nextR < r * 0.82 {
          let ring = nextR > 0 ? (r - nextR) : r
          let ty = nextR > 0 ? cy - (nextR + 0.48 * ring) : cy - 0.56 * r
          let size = nextR > 0 ? min(15, 0.5 * ring) * 1.4 : min(20, 0.32 * r) * 1.4
          c.drawLayer { l in
            l.translateBy(x: fx - rx * 0.1, y: ty)
            l.scaleBy(x: MiniBar.k, y: 1)
            l.draw(l.resolve(Text(kgText(kg)).font(.system(size: size, weight: .semibold))
              .foregroundColor(MiniBar.hex(0x6E5236, 0.75))), at: .zero, anchor: .center)
          }
        }
        x += t + 1
        outerFace = fx
      }
      // Sleeve tip after the plates.
      let tipStart = sides.isEmpty ? 124.0 : outerFace
      c.fill(Path(CGRect(x: tipStart, y: cy - 13, width: 342 - tipStart, height: 26)),
             with: .linearGradient(MiniBar.metal, startPoint: CGPoint(x: 0, y: cy - 13), endPoint: CGPoint(x: 0, y: cy + 13)))
      c.fill(Path(ellipseIn: CGRect(x: 342 - 13 * MiniBar.k, y: cy - 13, width: 26 * MiniBar.k, height: 26)),
             with: .color(MiniBar.hex(0xB1B2B5)))
    }
    .frame(height: height)
    .accessibilityElement()
    .accessibilityLabel(label)
  }
}

// MARK: Card

private struct SessionCard: View {
  let attributes: SessionActivityAttributes
  let s: State

  // iOS gives a lock-screen Live Activity at most 160 pt of height: 28
  // padding, an 18 pt top row, the 50 pt hero row and the 44 pt action row,
  // 8 apart (docs/design/widgets.md, Live Activity).
  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      SessionTop(s: s).frame(height: 18)
      SessionHero(s: s).frame(height: 50)
      Group { if isResting(s) { RestLine(s: s) } else { RepButtons(s: s) } }
        .frame(height: 44)
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 14)
    .widgetURL(URL(string: "sand://today"))
  }
}

/// Exercise and set, or "rest"; set dots or heart rate on the right.
private struct SessionTop: View {
  let s: State
  var body: some View {
    HStack(spacing: 8) {
      (Text(s.exercise).font(geist(15, 500)).foregroundColor(Card.text)
        + Text(isResting(s) ? " · rest" : " · set \(s.setIndex + 1) of \(s.setsPlanned)").font(geist(15)).foregroundColor(Card.secondary))
        .lineLimit(1)
      Spacer(minLength: 8)
      if isResting(s), let bpm = s.bpm { HeartRate(bpm: bpm) } else { Dots(s: s) }
    }
  }
}

private struct HeartRate: View {
  let bpm: Int
  var body: some View {
    HStack(spacing: 5) {
      Circle().fill(Card.heart).frame(width: 6, height: 6)
      Text("\(bpm) bpm").font(geist(13, 500)).foregroundStyle(Card.text)
    }
    .fixedSize()
  }
}

/// Lifting: the weight and the bar. Resting: the countdown and how the set went.
private struct SessionHero: View {
  let s: State
  var size: CGFloat = 46
  var body: some View {
    if let range = restRange(s), isResting(s) {
      HStack(alignment: .lastTextBaseline) {
        Text(timerInterval: range, countsDown: true, showsHours: false)
          .font(geist(size, 300)).foregroundStyle(Card.text).monospacedDigit().lineLimit(1)
        Spacer(minLength: 8)
        VStack(alignment: .trailing, spacing: 2) {
          Text(s.feedbackTitle ?? "Rest").font(geist(14, 600)).foregroundStyle(tone(s)).lineLimit(1)
          if let next = s.nextText { Text(next).font(geist(12)).foregroundStyle(Card.secondary).lineLimit(1) }
        }
      }
    } else {
      HStack(alignment: .center, spacing: 8) {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
          Text(kgText(s.kg)).font(geist(size, 300)).tracking(-size * 0.03).foregroundStyle(Card.text)
            .minimumScaleFactor(0.6).lineLimit(1)
          Text(s.unit == "kg each" ? " kg each" : " kg").font(geist(15)).foregroundStyle(Card.secondary)
        }
        Spacer(minLength: 0)
        if s.unit != "kg each" || !s.perSide.isEmpty { MiniBar(s: s, height: 50).frame(width: 120) }
      }
    }
  }
}

/// The rest draining along one ink line; it counts down by itself.
private struct RestLine: View {
  let s: State
  var body: some View {
    if let range = restRange(s) {
      ProgressView(timerInterval: range, countsDown: true, label: { EmptyView() }, currentValueLabel: { EmptyView() })
        .progressViewStyle(.linear).tint(Card.ink)
        .frame(maxHeight: .infinity, alignment: .center)
    }
  }
}

// MARK: BJJ (docs/design/bjj-session.md §6)

private func phaseRange(_ s: State) -> ClosedRange<Date>? {
  guard let end = s.phaseEnd else { return nil }
  return end.addingTimeInterval(-Double(max(s.phaseTotal, 1)))...end
}

private func roundsText(_ s: State) -> String {
  let n = max(s.roundIndex, 1)
  if let p = s.roundsPlanned { return "Round \(n) of \(p)" }
  return "Round \(n)"
}

/// One action button. `h` is the height; tint marks the selected-looking choice.
private struct ActionButton: View {
  let label: String
  let action: String
  var value: String = ""
  var h: CGFloat = 54
  var tint: Color = Card.text
  var body: some View {
    Button(intent: SessionActionIntent(action: action, value: value)) {
      Text(label).font(geist(15, 500)).foregroundStyle(tint)
        .minimumScaleFactor(0.7).lineLimit(1)
        .frame(maxWidth: .infinity, minHeight: h)
        .background(RoundedRectangle(cornerRadius: h > 44 ? 16 : 12).fill(Card.button))
    }
    .buttonStyle(.plain)
    .accessibilityLabel(label)
  }
}

private struct BjjCountdown: View {
  let s: State
  var size: CGFloat = 56
  var color: Color = Card.text
  var body: some View {
    if let r = phaseRange(s) {
      Text(timerInterval: r, countsDown: true, showsHours: false)
        .font(geist(size, 300)).foregroundStyle(color)
        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
    }
  }
}

private struct BjjRing: View {
  let s: State
  var size: CGFloat = 22
  var body: some View {
    if let r = phaseRange(s) {
      ProgressView(timerInterval: r, countsDown: true, label: { EmptyView() }, currentValueLabel: { EmptyView() })
        .progressViewStyle(.circular)
        .tint(s.bjjPhase == "rest" ? Card.sage : Card.ember)
        .frame(width: size, height: size)
    } else {
      Orb(size: size)
    }
  }
}

private func bjjDots(_ s: State) -> some View {
  let total = s.roundsPlanned ?? max(s.roundsDone + 1, 1)
  return HStack(spacing: 4) {
    ForEach(0..<min(total, 12), id: \.self) { i in
      Circle()
        .fill(i < s.roundsDone ? Card.ink : Color.clear)
        .overlay(Circle().stroke(i == s.roundsDone ? Card.ink : Card.tertiary, lineWidth: 1))
        .frame(width: 6, height: 6)
    }
  }
}

/// Rows 2 and 3 of the §6 table, shared by the lock screen and the expanded island.
private struct BjjBody: View {
  let s: State

  private var rest: Bool { s.bjjPhase == "rest" }

  var body: some View {
    switch s.bjjPhase {
    case "round": round
    case "rest": restBody
    default: before
    }
  }

  private var before: some View {
    HStack(alignment: .center) {
      Text("Starting soon").font(geist(15, 500)).foregroundStyle(Card.text)
      Spacer()
      BjjCountdown(s: s, size: 40)
    }
  }

  private var round: some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack(alignment: .center) {
        VStack(alignment: .leading, spacing: 0) {
          Text("\(roundsText(s)) · left").font(geist(12, 500)).foregroundStyle(Card.ember)
          BjjCountdown(s: s, size: 52)
        }
        Spacer(minLength: 4)
        if let bpm = s.bpm {
          HStack(spacing: 5) {
            Circle().fill(Card.heart).frame(width: 6, height: 6)
            Text("\(bpm) bpm").font(geist(12, 500)).foregroundStyle(Card.text)
          }
        }
      }
      if let r = phaseRange(s) {
        ProgressView(timerInterval: r, countsDown: false, label: { EmptyView() }, currentValueLabel: { EmptyView() })
          .progressViewStyle(.linear).tint(Card.ember).frame(height: 5)
      }
      ActionButton(label: "End round early", action: "endRound", h: 34, tint: Card.secondary)
    }
  }

  private func question(_ text: String) -> some View {
    HStack(alignment: .center) {
      Text(text).font(geist(17, 500)).foregroundStyle(Card.text).lineLimit(1).minimumScaleFactor(0.7)
      Spacer(minLength: 4)
      if let r = phaseRange(s), (s.phaseEnd ?? .distantPast) > Date() {
        Text(timerInterval: r, countsDown: true, showsHours: false)
          .font(geist(17, 500)).foregroundStyle(Card.sage).monospacedDigit().frame(width: 52, alignment: .trailing)
      }
    }
  }

  private func picks(_ names: [String], side: String, tint: Color) -> some View {
    let list = Array(names.prefix(4))
    return VStack(spacing: 6) {
      ForEach(Array(stride(from: 0, to: list.count, by: 2)), id: \.self) { i in
        HStack(spacing: 6) {
          ForEach(list[i..<min(i + 2, list.count)], id: \.self) { n in
            ActionButton(label: n, action: "sub", value: "\(side):\(n)", h: 38, tint: tint)
          }
        }
      }
    }
  }

  @ViewBuilder private var restBody: some View {
    let n = max(s.roundIndex, 1)
    switch s.restStep ?? "subs" {
    case "pick:me":
      VStack(alignment: .leading, spacing: 6) {
        question("Which sub did you get?")
        picks(s.usualGot, side: "me", tint: Card.ink)
      }
    case "pick:them":
      VStack(alignment: .leading, spacing: 6) {
        question("What caught you?")
        picks(s.usualCaught, side: "them", tint: Card.ember)
      }
    case "another":
      VStack(alignment: .leading, spacing: 8) {
        question("Another?")
        HStack(spacing: 8) {
          ActionButton(label: "Yes", action: "another", value: "yes")
          ActionButton(label: "No", action: "another", value: "no")
        }
      }
    case "place":
      VStack(alignment: .leading, spacing: 8) {
        question("Where did you spend it?")
        HStack(spacing: 8) {
          ActionButton(label: "Mostly top", action: "place", value: "top")
          ActionButton(label: "Even", action: "place", value: "even")
          ActionButton(label: "Mostly bottom", action: "place", value: "bottom")
        }
      }
    case "effort":
      VStack(alignment: .leading, spacing: 8) {
        question("How hard?")
        HStack(spacing: 8) {
          ActionButton(label: "Easy", action: "effort", value: "4")
          ActionButton(label: "Hard", action: "effort", value: "7", tint: Card.ink)
          ActionButton(label: "All out", action: "effort", value: "9", tint: Card.ember)
        }
      }
    case "logged":
      VStack(alignment: .leading, spacing: 6) {
        HStack(alignment: .firstTextBaseline) {
          VStack(alignment: .leading, spacing: 2) {
            Text(s.nextText ?? "Next: round \(n + 1)").font(geist(17, 500)).foregroundStyle(Card.text).lineLimit(1)
            if let g = s.goalText { Text(g).font(geist(12, 400)).foregroundStyle(Card.secondary).lineLimit(1) }
          }
          Spacer(minLength: 4)
          if let r = phaseRange(s), (s.phaseEnd ?? .distantPast) > Date() {
            Text(timerInterval: r, countsDown: true, showsHours: false)
              .font(geist(17, 500)).foregroundStyle(Card.sage).monospacedDigit().frame(width: 52, alignment: .trailing)
          }
        }
        ActionButton(label: s.sitOutNext ? "Sitting out" : "Sit out next", action: "sitOut", h: 38,
                     tint: s.sitOutNext ? Card.sage : Card.text)
      }
    default:
      VStack(alignment: .leading, spacing: 8) {
        question("Any subs in round \(n)?")
        HStack(spacing: 8) {
          ActionButton(label: "No subs", action: "noSubs", tint: Card.sage)
          ActionButton(label: "I got one", action: "gotOne", tint: Card.ink)
          ActionButton(label: "Got caught", action: "gotCaught", tint: Card.ember)
        }
      }
    }
  }
}

private func restStepLabel(_ s: State) -> String {
  switch s.restStep ?? "subs" {
  case "pick:me", "pick:them", "another", "subs": return "1 of 3"
  case "place": return "2 of 3"
  case "effort": return "3 of 3"
  default: return "✓ logged"
  }
}

private struct BjjCard: View {
  let s: State

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Circle().fill(s.bjjPhase == "rest" ? Card.sage : Card.ember).frame(width: 7, height: 7)
        Text("BJJ").font(geist(15, 500)).foregroundStyle(Card.text)
        Spacer()
        if s.bjjPhase == "rest" {
          Text(restStepLabel(s)).font(geist(12, 500))
            .foregroundStyle(s.restStep == "logged" ? Card.sage : Card.secondary)
        } else {
          bjjDots(s)
        }
      }
      BjjBody(s: s)
    }
    .padding(.horizontal, 16).padding(.vertical, 12)
    .widgetURL(URL(string: "sand://today"))
  }
}

// MARK: Activity

struct SessionLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: SessionActivityAttributes.self) { context in
      Group {
        if context.state.kind == "bjj" {
          BjjCard(s: context.state)
        } else {
          SessionCard(attributes: context.attributes, s: context.state)
        }
      }
        .activityBackgroundTint(Card.ground.opacity(0.86))
        .activitySystemActionForegroundColor(Card.ink)
    } dynamicIsland: { context in
      let s = context.state
      if s.kind == "bjj" { return bjjIsland(s) }
      return DynamicIsland {
        DynamicIslandExpandedRegion(.bottom) {
          // The Lock Screen card's three rows.
          VStack(alignment: .leading, spacing: 8) {
            SessionTop(s: s).frame(height: 18)
            SessionHero(s: s, size: 44).frame(height: 48)
            Group { if isResting(s) { RestLine(s: s) } else { RepButtons(s: s) } }
              .frame(height: isResting(s) ? 12 : 44)
          }
          .padding(.horizontal, 4)
        }
      } compactLeading: {
        if isResting(s) { RestRing(s: s, size: 22) } else { Orb(size: 18) }
      } compactTrailing: {
        if let range = restRange(s), isResting(s) {
          Text(timerInterval: range, countsDown: true, showsHours: false)
            .font(geist(13, 500)).foregroundStyle(Card.text).frame(width: 40)
        } else {
          Text("\(kgText(s.kg)) kg").font(geist(13, 500)).foregroundStyle(Card.text)
        }
      } minimal: {
        if isResting(s) { RestRing(s: s, size: 22) } else { Orb(size: 18) }
      }
      .widgetURL(URL(string: "sand://today"))
    }
  }
}

private func bjjIsland(_ s: State) -> DynamicIsland {
  let resting = s.bjjPhase == "rest"
  return DynamicIsland {
    DynamicIslandExpandedRegion(.leading) {
      HStack(spacing: 6) {
        Orb(size: 18)
        Text(resting ? "Round \(max(s.roundIndex, 1)) done" : roundsText(s))
          .font(geist(13, 500)).foregroundStyle(resting ? Card.sage : Card.ember).lineLimit(1)
      }
    }
    DynamicIslandExpandedRegion(.trailing) {
      if let bpm = s.bpm { Text("\(bpm) bpm").font(geist(12, 500)).foregroundStyle(Card.text) }
    }
    DynamicIslandExpandedRegion(.bottom) { BjjBody(s: s) }
  } compactLeading: {
    HStack(spacing: 4) {
      Circle().fill(resting ? Card.sage : Card.ember).frame(width: 7, height: 7)
      Text(resting ? "R\(max(s.roundIndex, 1)) done" : "R\(max(s.roundIndex, 1))")
        .font(geist(13, 500)).foregroundStyle(Card.text).lineLimit(1)
    }
  } compactTrailing: {
    if let r = phaseRange(s) {
      Text(timerInterval: r, countsDown: true, showsHours: false)
        .font(geist(13, 500)).foregroundStyle(Card.text).frame(width: 40)
    }
  } minimal: {
    BjjRing(s: s, size: 22)
  }
  .widgetURL(URL(string: "sand://today"))
}
