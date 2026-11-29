// Home Screen and Lock Screen widgets (docs/design/widgets.md).
//
// The app does the computing: on every change to today it writes a snapshot
// to the shared App Group (lib/devices/home_widgets.dart → AppDelegate), with
// Reserve already projected every 15 minutes. These widgets only read it, so
// they show exactly the numbers Today shows.

import SwiftUI
import WidgetKit

let appGroup = "group.dev.trainingos.trainingOs"

// MARK: Snapshot

struct Snapshot: Codable {
  /// When the app wrote it (seconds since 1970).
  let made: Double
  /// Reserve projected forward: [seconds, value], every 15 minutes. Empty while
  /// SAND is still learning your nights.
  let reserve: [[Double]]
  let bedtime: Double?
  let bedtimeValue: Double?
  /// Minutes more than usual tonight (shown from 15).
  let extraSleepMin: Int
  /// Today's planned sessions, in the order Today shows them.
  let sessions: [Session]
  /// Last night, worded as the Sleep tab words it.
  var sleep: Night? = nil
  /// Load so far today, and the room left before your usual.
  var load: Load? = nil
  /// Today's Reserve since waking, [seconds, value] every 15 minutes (the
  /// solid half of the widgets' curve). Missing in an older snapshot.
  var reserveDay: [[Double]]? = nil

  struct Night: Codable {
    let asleep: String
    /// Share of the sleep you needed (0–1+), when the need is known.
    let share: Double?
    let note: String
    /// Stages at 5-minute steps from `start`: w, l, d, r (or - for no data).
    var stages: String? = nil
    var start: Double? = nil
  }

  struct Load: Codable {
    let soFar: Double
    let room: Double?
  }

  struct Session: Codable {
    let id: Int
    let name: String
    let program: String
    /// "HH:mm", or nil for "any time today".
    let at: String?
    let done: Bool
  }

  static func load() -> Snapshot? {
    guard let data = UserDefaults(suiteName: appGroup)?.data(forKey: "snapshot") else { return nil }
    return try? JSONDecoder().decode(Snapshot.self, from: data)
  }

  /// A day-long sample for the widget gallery.
  static var sample: Snapshot {
    let now = Date().timeIntervalSince1970
    let points = (0..<72).map { i -> [Double] in [now + Double(i) * 900, max(20, 58 - Double(i) * 0.75)] }
    let day = (0..<32).map { i -> [Double] in [now - Double(32 - i) * 900, 82 - Double(i) * 0.75] }
    let bed = max(now + 3600, Calendar.current.date(bySettingHour: 23, minute: 0, second: 0, of: Date())!.timeIntervalSince1970)
    let stages = "llllddddddddlllllrrrllllllddddddllllrrrrwlllllllddddlllllrrrrrllllllllrrrrrrwllllllrrrrrwwllllrrr"
    return Snapshot(
      made: now, reserve: points, bedtime: bed, bedtimeValue: 34, extraSleepMin: 40,
      sessions: [Session(id: 0, name: "Upper body", program: "Strength, 3 days", at: "18:00", done: false)],
      sleep: Night(asleep: "7 h 40 m", share: 0.94, note: "94 % of the 8 h 10 m you needed", stages: stages,
                   start: now - 16 * 3600),
      load: Load(soFar: 4.2, room: 3.1), reserveDay: day)
  }
}

// MARK: Timeline

struct SandEntry: TimelineEntry {
  let date: Date
  let snapshot: Snapshot?

  /// Too old to trust: the app has not written since yesterday's wake.
  var stale: Bool { snapshot.map { date.timeIntervalSince1970 - $0.made > 20 * 3600 } ?? true }

  /// Reserve at this entry's time, read off the app's projection.
  var reserve: Double? {
    guard let s = snapshot, !stale, let first = s.reserve.first else { return nil }
    let t = date.timeIntervalSince1970
    if t <= first[0] { return first[1] }
    for (a, b) in zip(s.reserve, s.reserve.dropFirst()) where t < b[0] {
      return a[1] + (b[1] - a[1]) * (t - a[0]) / (b[0] - a[0])
    }
    return s.reserve.last?[1]
  }

  var learning: Bool { snapshot != nil && !stale && snapshot!.reserve.isEmpty }

  var sleep: Snapshot.Night? { stale ? nil : snapshot?.sleep }

  var load: Snapshot.Load? {
    guard let s = snapshot, !stale, Calendar.current.isDate(date, inSameDayAs: Date(timeIntervalSince1970: s.made)) else { return nil }
    return s.load
  }

  var bedtime: Date? {
    guard let s = snapshot, !stale, let b = s.bedtime else { return nil }
    return Date(timeIntervalSince1970: b)
  }

  /// The next planned session not done and not yet past, on the day the
  /// snapshot was made (Today's "Next" card).
  var next: Snapshot.Session? {
    guard let s = snapshot, !stale else { return nil }
    let cal = Calendar.current
    guard cal.isDate(date, inSameDayAs: Date(timeIntervalSince1970: s.made)) else { return nil }
    let minute = cal.component(.hour, from: date) * 60 + cal.component(.minute, from: date)
    return s.sessions.first { x in
      guard !x.done else { return false }
      guard let at = x.at else { return true }
      let p = at.split(separator: ":").compactMap { Int($0) }
      return p.count != 2 || p[0] * 60 + p[1] >= minute
    }
  }
}

struct SandProvider: TimelineProvider {
  func placeholder(in context: Context) -> SandEntry { SandEntry(date: Date(), snapshot: .sample) }

  func getSnapshot(in context: Context, completion: @escaping (SandEntry) -> Void) {
    let s = Snapshot.load()
    completion(SandEntry(date: Date(), snapshot: context.isPreview && s == nil ? .sample : s))
  }

  /// One entry per projected Reserve point, plus each session time and
  /// midnight, so the widget moves on through the day without the app.
  func getTimeline(in context: Context, completion: @escaping (Timeline<SandEntry>) -> Void) {
    let now = Date()
    let s = Snapshot.load()
    var dates: Set<Date> = [now]
    if let s = s {
      for p in s.reserve where p[0] > now.timeIntervalSince1970 { dates.insert(Date(timeIntervalSince1970: p[0])) }
      let cal = Calendar.current
      for x in s.sessions {
        let p = (x.at ?? "").split(separator: ":").compactMap { Int($0) }
        // A minute after its planned time the session moves off "Next".
        if p.count == 2, let d = cal.date(bySettingHour: p[0], minute: p[1], second: 0, of: now)?.addingTimeInterval(60),
           d > now { dates.insert(d) }
      }
      if let midnight = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: now)) { dates.insert(midnight) }
      let staleAt = Date(timeIntervalSince1970: s.made + 20 * 3600 + 1)
      if staleAt > now { dates.insert(staleAt) }
    }
    let entries = dates.sorted().prefix(200).map { SandEntry(date: $0, snapshot: s) }
    completion(Timeline(entries: entries, policy: .never))
  }
}

// MARK: Look

/// The Signal palette, Graphite (lib/design/signal.dart, docs/design/palette.md), both themes.
enum Palette {
  static func dyn(_ light: UInt32, _ dark: UInt32) -> Color {
    Color(UIColor { $0.userInterfaceStyle == .dark ? rgb(dark) : rgb(light) })
  }
  static func rgb(_ v: UInt32) -> UIColor {
    UIColor(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
            blue: CGFloat(v & 0xFF) / 255, alpha: 1)
  }
  static let canvas = dyn(0xE6E8EA, 0x08090A)
  static let surface = dyn(0xFFFFFF, 0x151618)
  static let hairline = dyn(0xDCDEE1, 0x28292B)
  static let text = dyn(0x17181A, 0xF1F2F2)
  static let secondary = dyn(0x545557, 0xA9ABAD)
  static let tertiary = dyn(0x6B6C6E, 0x838587)
  /// The accent is ink: Start is `text` with this label on it.
  static let onInk = dyn(0xFFFFFF, 0x08090A)
  static let sleep = dyn(0x5C4BC4, 0x9A96FE)
  static let rem = dyn(0xAA72C2, 0xE3BDF4)
  /// Light sleep: sleep toward the card.
  static let light = Color(UIColor { t in
    let d = t.userInterfaceStyle == .dark
    return mix(d ? 0x9A96FE : 0x5C4BC4, d ? 0x151618 : 0xFFFFFF, 0.45)
  })
  static let strain = dyn(0xB85604, 0xFF9A5F)
  static let strainSoft = Color(UIColor { t in
    t.userInterfaceStyle == .dark ? rgb(0xFF9A5F).withAlphaComponent(0.18) : rgb(0xB85604).withAlphaComponent(0.14)
  })
  static let sleepSoft = Color(UIColor { t in
    t.userInterfaceStyle == .dark ? rgb(0x9A96FE).withAlphaComponent(0.18) : rgb(0x5C4BC4).withAlphaComponent(0.14)
  })
  static let reserveHigh = dyn(0x1880A0, 0x77D9FF)

  static func mix(_ a: UInt32, _ b: UInt32, _ f: Double) -> UIColor {
    var (r1, g1, b1, r2, g2, b2) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
    rgb(a).getRed(&r1, green: &g1, blue: &b1, alpha: nil)
    rgb(b).getRed(&r2, green: &g2, blue: &b2, alpha: nil)
    let k = CGFloat(f)
    return UIColor(red: r1 + (r2 - r1) * k, green: g1 + (g2 - g1) * k, blue: b1 + (b2 - b1) * k, alpha: 1)
  }

  /// Reserve colour for 0–100, one cyan that fills up (SignalColors.reserve).
  static func reserve(_ value: Double) -> Color {
    let low: (UInt32, UInt32) = (0x5A696F, 0x83969D), mid: (UInt32, UInt32) = (0x477384, 0x80B7CE),
        high: (UInt32, UInt32) = (0x1880A0, 0x77D9FF)
    let t = min(max(value, 0), 100) / 100
    return Color(UIColor { trait in
      let dark = trait.userInterfaceStyle == .dark
      let (l, m, h) = dark ? (low.1, mid.1, high.1) : (low.0, mid.0, high.0)
      return t < 0.5 ? mix(l, m, t / 0.5) : mix(m, h, (t - 0.5) / 0.5)
    })
  }
}

/// Geist at a variable weight with tabular figures (SandType).
func geist(_ size: CGFloat, _ weight: CGFloat = 400) -> Font {
  let wght = 0x7767_6874  // 'wght'
  let desc = UIFontDescriptor(fontAttributes: [
    .name: "Geist-Regular",
    UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [wght: weight],
    .featureSettings: [[UIFontDescriptor.FeatureKey.type: kNumberSpacingType,
                        UIFontDescriptor.FeatureKey.selector: kMonospacedNumbersSelector]],
  ])
  return Font(UIFont(descriptor: desc, size: size) as CTFont)
}

func hhmm(_ d: Date) -> String {
  let f = DateFormatter()
  f.locale = Locale(identifier: "en_GB")
  f.dateFormat = "HH:mm"
  return f.string(from: d)
}

/// "in 7 h 45 m", "in 20 min".
func until(_ s: TimeInterval) -> String {
  let m = max(Int((s / 60).rounded()), 0)
  return m >= 60 ? "in \(m / 60) h \(String(format: "%02d", m % 60)) m" : "in \(m) min"
}

/// The widget's card: Graphite surface, and the tab's sky in the metric's hue,
/// faint, top-left. Only in full colour; tinted, accented and StandBy drop it.
struct Ground: View {
  var hue: Color?
  @Environment(\.widgetRenderingMode) var mode
  @Environment(\.colorScheme) var scheme
  var body: some View {
    ZStack {
      Palette.surface
      if let h = hue, mode == .fullColor {
        EllipticalGradient(colors: [h.opacity(scheme == .dark ? 0.17 : 0.11), h.opacity(0)],
                           center: .topLeading, startRadiusFraction: 0, endRadiusFraction: 0.72)
      }
    }
  }
}

extension View {
  func sandCard(_ hue: Color? = nil) -> some View { containerBackground(for: .widget) { Ground(hue: hue) } }
}

struct Label13: View {
  let text: String
  var moon = false
  var body: some View {
    HStack(spacing: 5) {
      if moon { Image(systemName: "moon.fill").font(.system(size: 10, weight: .semibold)).foregroundStyle(Palette.sleep) }
      Text(text).font(geist(13, 500)).foregroundStyle(Palette.secondary).lineLimit(1)
    }
  }
}

struct Caption: View {
  let text: String
  var color: Color = Palette.secondary
  var body: some View { Text(text).font(geist(12)).foregroundStyle(color).lineLimit(2).minimumScaleFactor(0.85) }
}

/// The hero number: Geist 400 (300 at StandBy size), tight tracking.
struct Hero: View {
  let text: String
  var size: CGFloat
  var color: Color = Palette.text
  var unit: String? = nil
  @Environment(\.showsWidgetContainerBackground) var card
  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: 0) {
      Text(text).font(geist(size, card ? 400 : 300)).tracking(-size * 0.035).foregroundStyle(color).widgetAccentable()
      if let u = unit { Text(" \(u)").font(geist(15)).foregroundStyle(Palette.secondary) }
    }
    .lineLimit(1).minimumScaleFactor(0.5)
  }
}

/// "7 h 40 m" with the units small.
struct Asleep: View {
  let text: String
  var size: CGFloat
  var body: some View {
    let parts = text.split(separator: " ").map(String.init)
    HStack(alignment: .firstTextBaseline, spacing: 0) {
      ForEach(Array(parts.enumerated()), id: \.offset) { i, p in
        if Int(p) != nil {
          Text(p).font(geist(size)).tracking(-size * 0.035).foregroundStyle(Palette.sleep).widgetAccentable()
        } else {
          Text(" \(p)\(i < parts.count - 1 ? " " : "")").font(geist(max(size * 0.45, 13))).foregroundStyle(Palette.secondary)
        }
      }
    }
    .lineLimit(1).minimumScaleFactor(0.6)
  }
}

/// SAND's orb as a line, for empty states (SandOrb(line: true)).
struct LineOrb: View {
  var size: CGFloat = 28
  var color: Color = Palette.tertiary
  var body: some View {
    ZStack {
      Circle().stroke(color, lineWidth: 1.25)
      Path { p in
        let s = size / 28
        p.move(to: CGPoint(x: 1.8 * s, y: 16.2 * s))
        p.addCurve(to: CGPoint(x: 17.2 * s, y: 13.6 * s), control1: CGPoint(x: 7 * s, y: 9.5 * s), control2: CGPoint(x: 12 * s, y: 19.5 * s))
        p.addCurve(to: CGPoint(x: 26.3 * s, y: 12.2 * s), control1: CGPoint(x: 20.3 * s, y: 10 * s), control2: CGPoint(x: 23.6 * s, y: 10.6 * s))
      }
      .stroke(color, style: StrokeStyle(lineWidth: 1.25, lineCap: .round))
    }
    .frame(width: size, height: size)
  }
}

/// Shown when there is nothing to read yet.
struct OpenSand: View {
  let line: String
  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      LineOrb()
      Spacer(minLength: 8)
      Text(line).font(geist(15, 500)).foregroundStyle(Palette.text).lineLimit(3)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }
}

struct StartButton: View {
  let id: Int
  var body: some View {
    Link(destination: URL(string: "sand://start/\(id)")!) {
      HStack(spacing: 6) {
        Image(systemName: "play.fill").font(.system(size: 10, weight: .bold))
        Text("Start").font(geist(15, 500))
      }
      .foregroundStyle(Palette.onInk)
      .padding(.horizontal, 16).frame(height: 34)
      .background(Capsule().fill(Palette.text))
      .widgetAccentable()
    }
  }
}

// MARK: Charts

/// A smooth line through points (Catmull-Rom), optionally closed down to `floor`.
struct Smooth: Shape {
  let points: [CGPoint]
  var floor: CGFloat? = nil
  func path(in rect: CGRect) -> Path {
    var p = Path()
    guard let first = points.first else { return p }
    p.move(to: first)
    for i in 0..<max(points.count - 1, 0) {
      let a = points[max(i - 1, 0)], b = points[i], c = points[i + 1], e = points[min(i + 2, points.count - 1)]
      p.addCurve(to: c, control1: CGPoint(x: b.x + (c.x - a.x) / 6, y: b.y + (c.y - a.y) / 6),
                 control2: CGPoint(x: c.x - (e.x - b.x) / 6, y: c.y - (e.y - b.y) / 6))
    }
    if let f = floor, let last = points.last {
      p.addLine(to: CGPoint(x: last.x, y: f))
      p.addLine(to: CGPoint(x: first.x, y: f))
      p.closeSubpath()
    }
    return p
  }
}

extension SandEntry {
  /// Today's Reserve for the curve: since waking (solid), and on to bed (dotted).
  struct Day {
    var past: [(Double, Double)]
    var future: [(Double, Double)]
    var t0: Double
    var t1: Double
    var now: (Double, Double)
    var bed: (Double, Double)?
  }

  var day: Day? {
    guard let s = snapshot, !stale, let v = reserve else { return nil }
    let t = date.timeIntervalSince1970
    var past = (s.reserveDay ?? []).filter { $0.count == 2 && $0[0] < t - 60 }.map { ($0[0], $0[1]) }
    // Projected points the widget has since stepped past.
    past += s.reserve.filter { $0[0] < t - 60 && $0[0] > (past.last?.0 ?? 0) }.map { ($0[0], $0[1]) }
    past.append((t, v))
    var bed: (Double, Double)? = nil
    var future: [(Double, Double)] = []
    if let b = s.bedtime, b > t + 60 {
      // The line ends where the caption does: about 34 by 23:00.
      let bv = s.bedtimeValue ?? s.reserve.last { $0[0] <= b }?[1] ?? v
      bed = (b, bv)
      future = [(t, v), (b, bv)]
    }
    let t0 = past.first!.0
    let t1 = max(bed?.0 ?? t, t0 + 3600)
    return Day(past: past, future: future, t0: t0, t1: t1, now: (t, v), bed: bed)
  }
}

/// Reserve on 0–100 over the day: solid with a soft fill to now, dotted to bed.
struct ReserveCurve: View {
  let day: SandEntry.Day
  var color: Color
  var line: CGFloat = 1.75
  var dot: CGFloat = 3.5
  var area = true
  /// The ring round the now dot; nil on the Lock Screen.
  var ring: Color? = Palette.surface
  var bedDrop = false

  var body: some View {
    GeometryReader { g in
      let w = g.size.width, h = g.size.height, pad = dot
      let x = { (t: Double) in pad + CGFloat((t - day.t0) / max(day.t1 - day.t0, 1)) * (w - 2 * pad) }
      let y = { (v: Double) in pad + CGFloat(1 - min(max(v, 0), 100) / 100) * (h - pad) }
      let past = day.past.map { CGPoint(x: x($0.0), y: y($0.1)) }
      let fut = day.future.map { CGPoint(x: x($0.0), y: y($0.1)) }
      let now = CGPoint(x: x(day.now.0), y: y(day.now.1))
      ZStack(alignment: .topLeading) {
        if area && past.count > 1 {
          Smooth(points: past, floor: h)
            .fill(LinearGradient(colors: [color.opacity(0.32), color.opacity(0)], startPoint: .top, endPoint: .bottom))
        }
        Smooth(points: past).stroke(color, style: StrokeStyle(lineWidth: line, lineCap: .round)).widgetAccentable()
        if fut.count > 1 {
          Smooth(points: fut)
            .stroke(color.opacity(0.5), style: StrokeStyle(lineWidth: line * 0.85, lineCap: .round, dash: [1.5, line * 1.8]))
            .widgetAccentable()
        }
        if let b = day.bed {
          let p = CGPoint(x: x(b.0), y: y(b.1))
          if bedDrop {
            Path { q in q.move(to: p); q.addLine(to: CGPoint(x: p.x, y: h)) }
              .stroke(Palette.tertiary, style: StrokeStyle(lineWidth: 1, dash: [1, 2]))
          }
          Circle().fill(ring ?? .clear).overlay(Circle().stroke(ring == nil ? color.opacity(0.6) : Palette.tertiary, lineWidth: 1.25))
            .frame(width: dot * 1.5, height: dot * 1.5).position(p)
        }
        Circle().fill(color).overlay(Circle().stroke(ring ?? .clear, lineWidth: dot * 0.55))
          .frame(width: dot * 2, height: dot * 2).position(now).widgetAccentable()
      }
    }
  }
}

/// Last night's stages: rows awake, REM, light, deep, as on the Sleep tab.
struct StageRows: View {
  let stages: String
  var body: some View {
    Canvas { c, size in
      let n = max(stages.count, 1), gap: CGFloat = 2, rh = (size.height - gap * 3) / 4, step = size.width / CGFloat(n)
      for (i, ch) in stages.enumerated() {
        guard let (row, color) = StageRows.look(ch) else { continue }
        let r = CGRect(x: CGFloat(i) * step, y: CGFloat(row) * (rh + gap), width: step + 0.4, height: rh)
        c.fill(Path(r), with: .color(color))
      }
    }
    .clipShape(RoundedRectangle(cornerRadius: 1.5))
    .widgetAccentable()
  }

  static func look(_ ch: Character) -> (Int, Color)? {
    switch ch {
    case "w": return (0, Palette.tertiary)
    case "r": return (1, Palette.rem)
    case "l": return (2, Palette.light)
    case "d": return (3, Palette.sleep)
    default: return nil
    }
  }
}

/// The same night in one row.
struct StageStrip: View {
  let stages: String
  var body: some View {
    Canvas { c, size in
      let step = size.width / CGFloat(max(stages.count, 1))
      for (i, ch) in stages.enumerated() {
        guard let (_, color) = StageRows.look(ch) else { continue }
        c.fill(Path(CGRect(x: CGFloat(i) * step, y: 0, width: step + 0.4, height: size.height)), with: .color(color))
      }
    }
    .clipShape(Capsule())
    .widgetAccentable()
  }
}

/// A capsule bar with an optional tick.
struct Bar: View {
  let fill: Double
  var color: Color
  var track: Color
  var tick: Double? = nil
  var body: some View {
    GeometryReader { g in
      let w = g.size.width
      ZStack(alignment: .leading) {
        Capsule().fill(track)
        Capsule().fill(color).frame(width: max(6, w * min(max(fill, 0), 1))).widgetAccentable()
        if let t = tick {
          Rectangle().fill(Palette.secondary).frame(width: 1.5, height: 12).offset(x: w * min(max(t, 0), 1) - 0.75)
        }
      }
    }
    .frame(height: 6)
  }
}

extension SandEntry {
  /// Load against your usual: the bar ends a little past it, ticked there.
  var loadBar: (fill: Double, tick: Double?, usual: Double?)? {
    guard let l = load else { return nil }
    let usual = l.room.map { l.soFar + max($0, 0) }
    let scale = max(usual ?? l.soFar, l.soFar, 1) * 1.3
    return (l.soFar / scale, usual.map { $0 / scale }, usual)
  }

  var loadNote: String {
    guard let l = load else { return "" }
    return l.room.map { $0 >= 0.5 ? "room for \(String(format: "%.1f", $0))" : "past your usual" } ?? "so far"
  }

  var bedNote: String {
    if let b = bedtime, let bv = snapshot?.bedtimeValue, b > date { return "about \(Int(bv.rounded())) by \(hhmm(b))" }
    return "Time to sleep"
  }
}

// MARK: Reserve

struct ReserveSmall: View {
  let entry: SandEntry
  var body: some View {
    if let v = entry.reserve, let d = entry.day {
      VStack(alignment: .leading, spacing: 0) {
        Label13(text: "Reserve")
        Spacer(minLength: 2)
        Hero(text: "\(Int(v.rounded()))", size: 46, color: Palette.reserve(v))
        Spacer(minLength: 6)
        ReserveCurve(day: d, color: Palette.reserve(v)).frame(height: 32)
        Spacer(minLength: 6)
        Caption(text: entry.bedNote, color: entry.bedtime.map { $0 > entry.date } ?? false ? Palette.secondary : Palette.sleep)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    } else {
      OpenSand(line: entry.learning ? "Learning your nights. Reserve starts soon." : "Open SAND to sync your strap.")
    }
  }
}

struct ReserveCircular: View {
  let entry: SandEntry
  var body: some View {
    if let v = entry.reserve {
      Gauge(value: min(max(v, 0), 100), in: 0...100) {
        Text("Reserve")
      } currentValueLabel: {
        Text("\(Int(v.rounded()))").font(geist(20, 500))
      }
      .gaugeStyle(.accessoryCircularCapacity)
    } else {
      ZStack {
        AccessoryWidgetBackground()
        LineOrb(size: 24, color: .primary)
      }
    }
  }
}

struct ReserveRectangular: View {
  let entry: SandEntry
  var body: some View {
    if let v = entry.reserve, let d = entry.day {
      HStack(spacing: 10) {
        Text("\(Int(v.rounded()))").font(geist(34, 500)).tracking(-1).widgetAccentable()
        VStack(alignment: .leading, spacing: 3) {
          Text("Reserve").font(geist(13, 600))
          ReserveCurve(day: d, color: .primary, dot: 2.75, area: false, ring: nil).frame(height: 16)
          if let b = entry.bedtime, let bv = entry.snapshot?.bedtimeValue, b > entry.date {
            Text("\(Int(bv.rounded())) by \(hhmm(b))").font(geist(12)).foregroundStyle(.secondary)
          }
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    } else {
      VStack(alignment: .leading, spacing: 2) {
        Text("Reserve").font(geist(15, 500))
        Text(entry.learning ? "Learning your nights" : "Open SAND to sync").font(geist(13)).foregroundStyle(.secondary)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
  }
}

struct ReserveWidgetView: View {
  @Environment(\.widgetFamily) var family
  let entry: SandEntry
  var body: some View {
    Group {
      switch family {
      case .accessoryCircular: ReserveCircular(entry: entry)
      case .accessoryRectangular: ReserveRectangular(entry: entry)
      case .accessoryInline:
        if let v = entry.reserve {
          if let b = entry.bedtime, b > entry.date {
            Text("Reserve \(Int(v.rounded())) · bed \(hhmm(b))")
          } else {
            Text("Reserve \(Int(v.rounded()))")
          }
        } else {
          Text("Reserve: open SAND")
        }
      default: ReserveSmall(entry: entry)
      }
    }
    .widgetURL(URL(string: "sand://today"))
    .sandCard(family == .systemSmall && entry.reserve != nil ? Palette.reserveHigh : nil)
  }
}

struct ReserveWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "SandReserve", provider: SandProvider()) { ReserveWidgetView(entry: $0) }
      .configurationDisplayName("Reserve now")
      .description("Reserve now, the day so far, and where it will be at bedtime.")
      .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
  }
}

// MARK: Tonight

struct BedtimeSmall: View {
  let entry: SandEntry
  var body: some View {
    if let b = entry.bedtime, let s = entry.snapshot {
      VStack(alignment: .leading, spacing: 0) {
        Label13(text: "Tonight", moon: true)
        Spacer(minLength: 0)
        Caption(text: b > entry.date ? "Bed by" : "Bedtime was")
        Hero(text: hhmm(b), size: 44).padding(.top, 2)
        if b > entry.date {
          Caption(text: until(b.timeIntervalSince(entry.date)), color: Palette.tertiary).padding(.top, 4)
        }
        Spacer(minLength: 0)
        if s.extraSleepMin >= 15 {
          Caption(text: "Sleep \(s.extraSleepMin) min more", color: Palette.sleep)
        } else if let bv = s.bedtimeValue {
          Caption(text: "about \(Int(bv.rounded())) Reserve left")
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    } else {
      OpenSand(line: entry.learning ? "Bedtime comes once Reserve is learned." : "Open SAND to sync your strap.")
    }
  }
}

struct BedtimeWidgetView: View {
  @Environment(\.widgetFamily) var family
  let entry: SandEntry
  var body: some View {
    Group {
      switch family {
      case .accessoryCircular:
        ZStack {
          AccessoryWidgetBackground()
          VStack(spacing: 1) {
            Image(systemName: "moon.fill").font(.system(size: 12, weight: .semibold)).widgetAccentable()
            Text(entry.bedtime.map(hhmm) ?? "–").font(geist(16, 500))
          }
        }
      case .accessoryRectangular:
        VStack(alignment: .leading, spacing: 1) {
          Text("Tonight").font(geist(13)).foregroundStyle(.secondary)
          if let b = entry.bedtime {
            Text("Bed by \(hhmm(b))").font(geist(20, 500)).widgetAccentable()
            if let s = entry.snapshot, s.extraSleepMin >= 15 {
              Text("Sleep \(s.extraSleepMin) min more").font(geist(13)).foregroundStyle(.secondary)
            } else if let bv = entry.snapshot?.bedtimeValue {
              Text("about \(Int(bv.rounded())) Reserve left").font(geist(13)).foregroundStyle(.secondary)
            }
          } else {
            Text(entry.learning ? "Learning your nights" : "Open SAND to sync").font(geist(13)).foregroundStyle(.secondary)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      case .accessoryInline:
        Text(entry.bedtime.map { "Bed by \(hhmm($0))" } ?? "Bedtime: open SAND")
      default: BedtimeSmall(entry: entry)
      }
    }
    .widgetURL(URL(string: "sand://sleep"))
    .sandCard(family == .systemSmall && entry.bedtime != nil ? Palette.sleep : nil)
  }
}

struct BedtimeWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "SandBedtime", provider: SandProvider()) { BedtimeWidgetView(entry: $0) }
      .configurationDisplayName("Tonight's bedtime")
      .description("When to go to bed, and what you'll have left by then.")
      .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
  }
}

// MARK: Last night

struct SleepSmall: View {
  let entry: SandEntry
  var body: some View {
    if let n = entry.sleep {
      VStack(alignment: .leading, spacing: 0) {
        Label13(text: "Last night")
        Spacer(minLength: 2)
        Asleep(text: n.asleep, size: 30)
        Spacer(minLength: 6)
        if let st = n.stages, !st.isEmpty {
          StageRows(stages: st).frame(height: 30)
        } else if let sh = n.share {
          Bar(fill: sh, color: Palette.sleep, track: Palette.sleepSoft)
        }
        Spacer(minLength: 6)
        Caption(text: n.note)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    } else {
      OpenSand(line: entry.stale ? "Open SAND to sync your strap." : "No night yet. Wear the strap to sleep.")
    }
  }
}

struct SleepWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "SandSleep", provider: SandProvider()) { e in
      SleepSmall(entry: e)
        .widgetURL(URL(string: "sand://sleep"))
        .sandCard(e.sleep != nil ? Palette.sleep : nil)
    }
    .configurationDisplayName("Last night")
    .description("How long you slept, its stages, against what you needed.")
    .supportedFamilies([.systemSmall])
  }
}

// MARK: Load

struct LoadSmall: View {
  let entry: SandEntry
  var body: some View {
    if let l = entry.load, let b = entry.loadBar {
      VStack(alignment: .leading, spacing: 0) {
        Label13(text: "Load")
        Spacer(minLength: 2)
        Hero(text: String(format: "%.1f", l.soFar), size: 46, color: Palette.strain, unit: "pts")
        Spacer(minLength: 6)
        Bar(fill: b.fill, color: Palette.strain, track: Palette.strainSoft, tick: b.tick)
        if let u = b.usual, let t = b.tick {
          GeometryReader { g in
            Text("usual \(String(format: "%.1f", u))").font(geist(11)).foregroundStyle(Palette.tertiary).fixedSize()
              .offset(x: min(max(g.size.width * t - 30, 0), g.size.width - 56))
          }
          .frame(height: 14).padding(.top, 4)
        }
        Spacer(minLength: 4)
        Caption(text: entry.loadNote)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    } else {
      OpenSand(line: "Open SAND to sync your strap.")
    }
  }
}

struct LoadWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "SandLoad", provider: SandProvider()) { e in
      LoadSmall(entry: e)
        .widgetURL(URL(string: "sand://today"))
        .sandCard(e.load != nil ? Palette.strain : nil)
    }
    .configurationDisplayName("Load")
    .description("Today's Load so far, against your usual.")
    .supportedFamilies([.systemSmall])
  }
}

// MARK: Next session

struct NextSessionView: View {
  @Environment(\.widgetFamily) var family
  let entry: SandEntry
  var body: some View {
    if entry.snapshot == nil || entry.stale {
      OpenSand(line: "Open SAND to sync your strap.")
    } else if family == .accessoryRectangular {
      VStack(alignment: .leading, spacing: 1) {
        if let n = entry.next {
          Text(n.at.map { "Next · \($0)" } ?? "Next, today").font(geist(13)).foregroundStyle(.secondary)
          Text(n.name).font(geist(17, 600)).lineLimit(1).widgetAccentable()
        } else {
          Text("Next").font(geist(13)).foregroundStyle(.secondary)
          Text("Nothing else today").font(geist(15, 500)).lineLimit(1)
        }
        if let v = entry.reserve { Text("Reserve \(Int(v.rounded())) now").font(geist(13)).foregroundStyle(.secondary) }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    } else {
      HStack(spacing: 14) {
        session.frame(maxWidth: .infinity, alignment: .leading)
        Rectangle().fill(Palette.hairline).frame(width: 1)
        reserve.frame(width: 112)
      }
    }
  }

  @ViewBuilder var session: some View {
    VStack(alignment: .leading, spacing: 0) {
      if let n = entry.next {
        Label13(text: n.at.map { "Next · \($0)" } ?? "Next, today")
        Spacer(minLength: 0)
        Text(n.name).font(geist(24, 500)).tracking(-0.36).foregroundStyle(Palette.text).lineLimit(2).minimumScaleFactor(0.7)
        Caption(text: n.program).padding(.top, 2)
        Spacer(minLength: 0)
        StartButton(id: n.id)
      } else {
        Label13(text: "Next")
        Spacer(minLength: 0)
        Text("Nothing else planned today").font(geist(20, 500)).foregroundStyle(Palette.text).lineLimit(2)
        Spacer(minLength: 0)
        if let b = entry.bedtime, b > entry.date { Caption(text: "Bed by \(hhmm(b))") }
      }
    }
    .frame(maxHeight: .infinity, alignment: .leading)
  }

  @ViewBuilder var reserve: some View {
    VStack(alignment: .leading, spacing: 0) {
      Label13(text: "Reserve")
      Spacer(minLength: 0)
      if let v = entry.reserve, let d = entry.day {
        Hero(text: "\(Int(v.rounded()))", size: 34, color: Palette.reserve(v))
        Spacer(minLength: 6)
        ReserveCurve(day: d, color: Palette.reserve(v), line: 1.5, dot: 3, area: false).frame(height: 26)
        Spacer(minLength: 6)
        if let bv = entry.snapshot?.bedtimeValue, let b = entry.bedtime, b > entry.date {
          Caption(text: "\(Int(bv.rounded())) at bed")
        }
      } else {
        Text("Learning").font(geist(17, 500)).foregroundStyle(Palette.text)
        Spacer(minLength: 0)
      }
    }
    .frame(maxHeight: .infinity, alignment: .leading)
  }
}

struct NextSessionWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "SandNextSession", provider: SandProvider()) { e in
      NextSessionView(entry: e).widgetURL(URL(string: "sand://today")).sandCard()
    }
    .configurationDisplayName("Next session")
    .description("Your next planned session, with Start, and Reserve now.")
    .supportedFamilies([.systemMedium, .accessoryRectangular])
  }
}

// MARK: Today (all)

struct AllView: View {
  @Environment(\.widgetFamily) var family
  let entry: SandEntry

  var body: some View {
    if entry.snapshot == nil || entry.stale {
      OpenSand(line: "Open SAND to sync your strap.")
    } else if family == .systemLarge {
      large
    } else {
      medium
    }
  }

  var medium: some View {
    HStack(spacing: 14) {
      VStack(alignment: .leading, spacing: 0) {
        Label13(text: "Reserve")
        Spacer(minLength: 2)
        if let v = entry.reserve, let d = entry.day {
          Hero(text: "\(Int(v.rounded()))", size: 46, color: Palette.reserve(v))
          Spacer(minLength: 6)
          ReserveCurve(day: d, color: Palette.reserve(v)).frame(height: 32)
          Spacer(minLength: 6)
          Caption(text: entry.bedNote)
        } else {
          Text("Learning").font(geist(20, 500)).foregroundStyle(Palette.text)
          Spacer(minLength: 0)
        }
      }
      .frame(width: 176, alignment: .leading).frame(maxHeight: .infinity)
      Rectangle().fill(Palette.hairline).frame(width: 1)
      VStack(alignment: .leading, spacing: 0) {
        VStack(alignment: .leading, spacing: 4) {
          Label13(text: "Last night")
          if let n = entry.sleep {
            Asleep(text: n.asleep, size: 20)
            if let st = n.stages, !st.isEmpty { StageStrip(stages: st).frame(height: 6) }
            else if let sh = n.share { Bar(fill: sh, color: Palette.sleep, track: Palette.sleepSoft) }
          } else {
            Text("No night yet").font(geist(15, 500)).foregroundStyle(Palette.secondary)
          }
        }
        Spacer(minLength: 6)
        VStack(alignment: .leading, spacing: 4) {
          Label13(text: "Load")
          if let l = entry.load, let b = entry.loadBar {
            Hero(text: String(format: "%.1f", l.soFar), size: 20, color: Palette.strain, unit: "pts")
            Bar(fill: b.fill, color: Palette.strain, track: Palette.strainSoft, tick: b.tick)
          } else {
            Text("—").font(geist(15, 500)).foregroundStyle(Palette.secondary)
          }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
  }

  var large: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack {
        Label13(text: "Reserve")
        Spacer()
        if let b = entry.bedtime { Label13(text: "Bed by \(hhmm(b))", moon: true) }
      }
      if let v = entry.reserve, let d = entry.day {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
          Hero(text: "\(Int(v.rounded()))", size: 46, color: Palette.reserve(v))
          if let bv = entry.snapshot?.bedtimeValue, let b = entry.bedtime, b > entry.date {
            Caption(text: "about \(Int(bv.rounded())) by bed")
          }
        }
        .padding(.top, 4)
        ReserveCurve(day: d, color: Palette.reserve(v), line: 2, dot: 4, bedDrop: true)
          .frame(height: 66).padding(.top, 8)
        axis(d).padding(.top, 5)
      } else {
        Text("Learning your nights").font(geist(20, 500)).foregroundStyle(Palette.text).padding(.vertical, 40)
      }
      Rectangle().fill(Palette.hairline).frame(height: 1).padding(.vertical, 12)
      HStack(alignment: .top, spacing: 16) {
        VStack(alignment: .leading, spacing: 5) {
          Label13(text: "Last night")
          if let n = entry.sleep {
            Asleep(text: n.asleep, size: 22)
            if let st = n.stages, !st.isEmpty { StageRows(stages: st).frame(height: 24) }
            else if let sh = n.share { Bar(fill: sh, color: Palette.sleep, track: Palette.sleepSoft).frame(height: 24) }
            Caption(text: n.share.map { "\(Int(($0 * 100).rounded())) % of what you needed" } ?? n.note)
          } else {
            Text("No night yet").font(geist(15, 500)).foregroundStyle(Palette.secondary)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        Rectangle().fill(Palette.hairline).frame(width: 1)
        VStack(alignment: .leading, spacing: 5) {
          Label13(text: "Load")
          if let l = entry.load, let b = entry.loadBar {
            Hero(text: String(format: "%.1f", l.soFar), size: 22, color: Palette.strain, unit: "pts")
            Bar(fill: b.fill, color: Palette.strain, track: Palette.strainSoft, tick: b.tick).frame(height: 24)
            Caption(text: entry.loadNote)
          } else {
            Text("—").font(geist(15, 500)).foregroundStyle(Palette.secondary)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .fixedSize(horizontal: false, vertical: true)
      Rectangle().fill(Palette.hairline).frame(height: 1).padding(.vertical, 12)
      HStack {
        VStack(alignment: .leading, spacing: 1) {
          if let n = entry.next {
            Caption(text: n.at.map { "Next · \($0)" } ?? "Next, today")
            Text(n.name).font(geist(17, 500)).foregroundStyle(Palette.text).lineLimit(1)
          } else {
            Caption(text: "Next")
            Text("Nothing else planned today").font(geist(15, 500)).foregroundStyle(Palette.text).lineLimit(1)
          }
        }
        Spacer(minLength: 8)
        if let n = entry.next { StartButton(id: n.id) }
      }
      Spacer(minLength: 0)
    }
  }

  /// Wake, now and bed under the large curve.
  func axis(_ d: SandEntry.Day) -> some View {
    GeometryReader { g in
      let f = CGFloat((d.now.0 - d.t0) / max(d.t1 - d.t0, 1))
      ZStack(alignment: .topLeading) {
        Text(hhmm(Date(timeIntervalSince1970: d.t0))).position(x: 16, y: 6)
        if f > 0.18 && f < 0.82 { Text("Now").position(x: g.size.width * f, y: 6) }
        if let b = d.bed { Text(hhmm(Date(timeIntervalSince1970: b.0))).position(x: g.size.width - 16, y: 6) }
      }
      .font(geist(11)).foregroundStyle(Palette.tertiary)
    }
    .frame(height: 12)
  }
}

struct AllWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "SandAll", provider: SandProvider()) { e in
      AllView(entry: e).widgetURL(URL(string: "sand://today")).sandCard(e.reserve != nil ? Palette.reserveHigh : nil)
    }
    .configurationDisplayName("Today")
    .description("Reserve and its day, last night and Load; the large size adds your next session.")
    .supportedFamilies([.systemMedium, .systemLarge])
  }
}

@main
struct SandWidgets: WidgetBundle {
  var body: some Widget {
    ReserveWidget()
    BedtimeWidget()
    NextSessionWidget()
    SleepWidget()
    LoadWidget()
    AllWidget()
    SessionLiveActivity()
  }
}
