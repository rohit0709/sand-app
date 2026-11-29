import Flutter
import UIKit
import UserNotifications
import CoreMotion
import CoreLocation

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let notes = SandNotes()
  private let pedometer = CMPedometer()
  private let activity = CMMotionActivityManager()
  /// Created at launch, so iOS can relaunch SAND in the background to hand
  /// over a visit.
  private let places = SandPlaces()
  private let speed = SandSpeed()
  private let speech = SandSpeech()
  private let widgets = SandWidgetsBridge()
  private let liveActivity = LiveActivityBridge()
  private let symbols = SymbolSheet()
  /// Why iOS started SAND this time, for the link journal (audit-gaps-2026-11
  /// P-f): "bluetooth" is state restoration relaunching it for the strap.
  private var launchKind = "opened"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    notes.launched(launchOptions)
    if launchOptions?[.bluetoothCentrals] != nil {
      launchKind = "bluetooth"
    } else if launchOptions?[.location] != nil {
      launchKind = "location"
    } else if application.applicationState == .background {
      launchKind = "background"
    }
    clearCachedLaunchScreenOnce()
    places.resume()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let motion = engineBridge.pluginRegistry.registrar(forPlugin: "SandMotion") {
      registerMotion(FlutterMethodChannel(name: "sand/motion", binaryMessenger: motion.messenger()))
    }
    if let r = engineBridge.pluginRegistry.registrar(forPlugin: "SandPlaces") {
      places.register(FlutterMethodChannel(name: "sand/places", binaryMessenger: r.messenger()))
    }
    if let r = engineBridge.pluginRegistry.registrar(forPlugin: "SandSpeed") {
      speed.register(FlutterMethodChannel(name: "sand/speed", binaryMessenger: r.messenger()))
    }
    if let r = engineBridge.pluginRegistry.registrar(forPlugin: "SandWidgets") {
      widgets.register(r)
    }
    if let r = engineBridge.pluginRegistry.registrar(forPlugin: "SandLiveActivity") {
      liveActivity.register(FlutterMethodChannel(name: "sand/live_activity", binaryMessenger: r.messenger()))
    }
    if let r = engineBridge.pluginRegistry.registrar(forPlugin: "SandMap") {
      r.register(SandMapFactory(messenger: r.messenger()), withId: "sand/map")
      speech.register(FlutterMethodChannel(name: "sand/speech", binaryMessenger: r.messenger()))
    }
    if let r = engineBridge.pluginRegistry.registrar(forPlugin: "SandNotes") {
      notes.register(FlutterMethodChannel(name: "sand/notifications", binaryMessenger: r.messenger()))
    }
    if let r = engineBridge.pluginRegistry.registrar(forPlugin: "SandLaunch") {
      FlutterMethodChannel(name: "sand/launch", binaryMessenger: r.messenger()).setMethodCallHandler { [weak self] call, result in
        switch call.method {
        case "kind": result(self?.launchKind)
        case "expires": result(AppDelegate.profileExpiry().map { Int($0.timeIntervalSince1970 * 1000) })
        default: result(FlutterMethodNotImplemented)
        }
      }
    }
    if let r = engineBridge.pluginRegistry.registrar(forPlugin: "SandSymbols") {
      symbols.register(FlutterMethodChannel(name: "sand/symbols", binaryMessenger: r.messenger()))
    }
  }

  /// When this build stops opening: the embedded provisioning profile's
  /// expiry (7 days after install with a free personal team; the 26 Oct
  /// silence, audit-gaps-2026-11 P-b). Nil from the App Store or a simulator.
  static func profileExpiry() -> Date? {
    guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
          let data = try? Data(contentsOf: url),
          let text = String(data: data, encoding: .isoLatin1),
          let start = text.range(of: "<?xml"), let end = text.range(of: "</plist>") else { return nil }
    let xml = Data(text[start.lowerBound..<end.upperBound].utf8)
    let plist = try? PropertyListSerialization.propertyList(from: xml, format: nil) as? [String: Any]
    return plist?["ExpirationDate"] as? Date
  }

  /// Steps, distance and floors from the phone's motion coprocessor, and the
  /// phone's own activity classification (stationary, walking, running,
  /// cycling, automotive). iOS keeps 7 days of both.
  private func registerMotion(_ channel: FlutterMethodChannel) {
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      let args = call.arguments as? [String: Any]
      func date(_ key: String) -> Date? {
        guard let v = args?[key] as? NSNumber else { return nil }
        return Date(timeIntervalSince1970: v.doubleValue)
      }
      switch call.method {
      case "battery":
        UIDevice.current.isBatteryMonitoringEnabled = true
        let level = UIDevice.current.batteryLevel
        result(level < 0 ? nil : Int((level * 100).rounded()))
      case "available":
        result([
          "steps": CMPedometer.isStepCountingAvailable(),
          "distance": CMPedometer.isDistanceAvailable(),
          "floors": CMPedometer.isFloorCountingAvailable(),
          "activity": CMMotionActivityManager.isActivityAvailable(),
          "status": CMMotionActivityManager.authorizationStatus().rawValue,
        ])
      case "steps":
        guard let from = date("from"), let to = date("to") else {
          return result(FlutterError(code: "args", message: "from, to", details: nil))
        }
        self.pedometer.queryPedometerData(from: from, to: to) { data, error in
          DispatchQueue.main.async {
            if let error = error {
              return result(FlutterError(code: "pedometer", message: error.localizedDescription, details: nil))
            }
            guard let d = data else { return result(nil) }
            result([
              "steps": d.numberOfSteps.intValue,
              "distance": d.distance?.doubleValue as Any,
              "floorsUp": d.floorsAscended?.intValue as Any,
              "floorsDown": d.floorsDescended?.intValue as Any,
            ])
          }
        }
      case "activities":
        guard let from = date("from"), let to = date("to") else {
          return result(FlutterError(code: "args", message: "from, to", details: nil))
        }
        self.activity.queryActivityStarting(from: from, to: to, to: OperationQueue.main) { list, error in
          if let error = error {
            return result(FlutterError(code: "activity", message: error.localizedDescription, details: nil))
          }
          result((list ?? []).map { a -> [String: Any] in
            [
              "t": a.startDate.timeIntervalSince1970,
              "stationary": a.stationary, "walking": a.walking, "running": a.running,
              "cycling": a.cycling, "automotive": a.automotive, "unknown": a.unknown,
              "confidence": a.confidence.rawValue,
            ]
          })
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Called when SAND is quit while running (including swiped away from the
  /// app switcher while it was syncing in the background).
  override func applicationWillTerminate(_ application: UIApplication) {
    notes.terminating()
    super.applicationWillTerminate(application)
  }

  /// iOS shows a cached snapshot of the launch screen and is slow to notice
  /// it changed: the old one showed the orb, which flashed before the sand
  /// intro. Removing the cache once makes iOS draw the new, empty one.
  private func clearCachedLaunchScreenOnce() {
    let key = "sand.launchscreen.cleared.v2"
    guard !UserDefaults.standard.bool(forKey: key) else { return }
    if let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first {
      try? FileManager.default.removeItem(at: library.appendingPathComponent("SplashBoard"))
    }
    UserDefaults.standard.set(true, forKey: key)
  }
}

/// SAND's local notifications (docs/design/data-gaps-and-notifications.md
/// §4.3; Dart side app/lib/devices/notifications.dart). Schedules, replaces
/// and withdraws by id, groups by thread, sets the interruption level, runs
/// the snooze buttons without opening SAND, and hands the tapped
/// notification's route to Dart.
final class SandNotes: NSObject, UNUserNotificationCenterDelegate {
  private var channel: FlutterMethodChannel?
  /// The route of the notification that launched SAND, until Dart asks.
  private var launchRoute: String?
  /// N5 "SAND was closed": set while a strap is being kept in sync, so
  /// quitting only reminds you when there is something to keep syncing.
  private let armedKey = "sand.keepalive.armed"
  private let closedId = "sand.closed"
  private let legacyIds = ["sand.keepalive.quiet", "sand.keepalive.closed"]
  private var center: UNUserNotificationCenter { UNUserNotificationCenter.current() }

  func launched(_ options: [UIApplication.LaunchOptionsKey: Any]?) {
    center.delegate = self
    center.setNotificationCategories([
      category("sand.remindIn30", [UNNotificationAction(identifier: "remindIn30", title: "Remind me in 30 min")]),
      category("sand.snooze15", [UNNotificationAction(identifier: "snooze15", title: "Snooze 15 min")]),
      category("sand.start", [UNNotificationAction(identifier: "start", title: "Start", options: [.foreground])]),
    ])
    // Back in the app: "SAND was closed" has done its job. The retired
    // 15-minute reminder of earlier builds goes too.
    center.removeDeliveredNotifications(withIdentifiers: [closedId] + legacyIds)
    center.removePendingNotificationRequests(withIdentifiers: [closedId] + legacyIds)
  }

  private func category(_ id: String, _ actions: [UNNotificationAction]) -> UNNotificationCategory {
    UNNotificationCategory(identifier: id, actions: actions, intentIdentifiers: [], options: [])
  }

  func register(_ channel: FlutterMethodChannel) {
    self.channel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      let args = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      case "permission":
        self.center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
          DispatchQueue.main.async { result(granted) }
        }
      case "status":
        self.center.getNotificationSettings { s in
          let v: String
          switch s.authorizationStatus {
          case .authorized: v = "authorized"
          case .denied: v = "denied"
          case .provisional: v = "provisional"
          case .ephemeral: v = "ephemeral"
          default: v = "notDetermined"
          }
          DispatchQueue.main.async { result(v) }
        }
      case "schedule":
        guard let id = args["id"] as? String, let title = args["title"] as? String,
              let body = args["body"] as? String else {
          return result(FlutterError(code: "args", message: "id, title, body", details: nil))
        }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.threadIdentifier = args["thread"] as? String ?? ""
        let passive = (args["level"] as? String) == "passive"
        content.sound = passive ? nil : .default
        if #available(iOS 15.0, *) {
          content.interruptionLevel = passive ? .passive : .active
        }
        content.userInfo = ["route": args["route"] as? String ?? "today", "thread": content.threadIdentifier]
        if let action = (args["actions"] as? [String])?.first {
          content.categoryIdentifier = "sand.\(action)"
        }
        var trigger: UNTimeIntervalNotificationTrigger?
        if let at = args["at"] as? Double {
          let wait = at - Date().timeIntervalSince1970
          if wait >= 1 { trigger = UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false) }
        }
        // Same identifier: replaces a pending one; a shown one is withdrawn first.
        self.center.removeDeliveredNotifications(withIdentifiers: [id])
        self.center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger)) { _ in
          DispatchQueue.main.async { result(nil) }
        }
      case "cancel":
        guard let id = args["id"] as? String else { return result(nil) }
        self.center.removePendingNotificationRequests(withIdentifiers: [id])
        self.center.removeDeliveredNotifications(withIdentifiers: [id])
        result(nil)
      case "cancelAll":
        guard let thread = args["thread"] as? String else { return result(nil) }
        self.center.getPendingNotificationRequests { pending in
          self.center.getDeliveredNotifications { shown in
            let p = pending.filter { $0.content.threadIdentifier == thread }.map { $0.identifier }
            let d = shown.filter { $0.request.content.threadIdentifier == thread }.map { $0.request.identifier }
            self.center.removePendingNotificationRequests(withIdentifiers: p)
            self.center.removeDeliveredNotifications(withIdentifiers: d)
            DispatchQueue.main.async { result(nil) }
          }
        }
      case "pending":
        self.center.getPendingNotificationRequests { pending in
          let ids = pending.map { $0.identifier }
          DispatchQueue.main.async { result(ids) }
        }
      case "launchRoute":
        result(self.launchRoute)
        self.launchRoute = nil
      case "closedReminder":
        let on = args["on"] as? Bool ?? false
        UserDefaults.standard.set(on, forKey: self.armedKey)
        if !on { self.center.removePendingNotificationRequests(withIdentifiers: [self.closedId]) }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Called when SAND is quit while running (including swiped away from the
  /// app switcher while it was syncing in the background).
  func terminating() {
    guard UserDefaults.standard.bool(forKey: armedKey) else { return }
    let content = UNMutableNotificationContent()
    content.title = "SAND was closed"
    content.body = "Your strap stops syncing until you open it again. Tap to reopen."
    content.sound = .default
    content.threadIdentifier = "strap"
    content.userInfo = ["route": "today", "thread": "strap"]
    let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
    center.add(UNNotificationRequest(identifier: closedId, content: content, trigger: trigger))
  }

  // Shown while SAND is open too: the engine decides what is worth showing.
  func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([.banner, .list, .sound])
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    let request = response.notification.request
    let route = request.content.userInfo["route"] as? String ?? "today"
    switch response.actionIdentifier {
    case "remindIn30", "snooze15":
      // The same notification again later, without opening SAND.
      let wait: TimeInterval = response.actionIdentifier == "remindIn30" ? 30 * 60 : 15 * 60
      let trigger = UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false)
      center.add(UNNotificationRequest(identifier: request.identifier, content: request.content, trigger: trigger))
    case UNNotificationDismissActionIdentifier:
      break
    default:
      // Tapped, or "Start": open the screen it is about.
      if let channel = channel {
        channel.invokeMethod("open", arguments: route)
      }
      launchRoute = route
    }
    completionHandler()
  }
}

/// Places you spend time at, from iOS visit monitoring: low power, and iOS
/// relaunches the app in the background to deliver a visit. Visits are kept
/// on the phone (UserDefaults, last 2,000) until SAND copies them into its
/// database. Spec: docs/metrics/42-activity-recognition.md.
final class SandPlaces: NSObject, CLLocationManagerDelegate {
  private let manager = CLLocationManager()
  private let key = "sand.places.visits"
  private var permission: [FlutterResult] = []
  private var fixes: [FlutterResult] = []

  override init() {
    super.init()
    manager.delegate = self
    manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
  }

  /// Starts visit monitoring once Location is allowed. With "While using"
  /// only, iOS itself later offers to change it to "Always" when it has a visit
  /// to hand over. Starting only on "Always" left a phone on "While using"
  /// with no visits at all.
  func resume() {
    switch manager.authorizationStatus {
    case .authorizedAlways, .authorizedWhenInUse: manager.startMonitoringVisits()
    default: break
    }
  }

  private func status() -> String {
    switch manager.authorizationStatus {
    case .authorizedAlways: return "always"
    case .authorizedWhenInUse: return "whenInUse"
    case .denied, .restricted: return "denied"
    default: return "notDetermined"
    }
  }

  func register(_ channel: FlutterMethodChannel) {
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      switch call.method {
      case "status":
        result(self.status())
      case "request":
        // iOS asks "While using" first, then offers "Always" later; asking
        // for Always straight away shows both choices on recent iOS.
        switch self.manager.authorizationStatus {
        case .notDetermined, .authorizedWhenInUse:
          self.permission.append(result)
          self.manager.requestAlwaysAuthorization()
        default:
          result(self.status())
        }
      case "visits":
        let since = ((call.arguments as? [String: Any])?["since"] as? NSNumber)?.doubleValue ?? 0
        let all = UserDefaults.standard.array(forKey: self.key) as? [[String: Double]] ?? []
        result(all.filter { ($0["depart"] ?? .greatestFiniteMagnitude) >= since || ($0["arrive"] ?? 0) >= since })
      case "current":
        guard self.manager.authorizationStatus == .authorizedAlways
            || self.manager.authorizationStatus == .authorizedWhenInUse else { return result(nil) }
        self.fixes.append(result)
        self.manager.requestLocation()
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    resume()
    // "While using" first resolves the request; keep waiting only if iOS is
    // still deciding.
    if manager.authorizationStatus != .notDetermined {
      let s = status()
      permission.forEach { $0(s) }
      permission.removeAll()
    }
  }

  func locationManager(_ manager: CLLocationManager, didVisit visit: CLVisit) {
    var all = UserDefaults.standard.array(forKey: key) as? [[String: Double]] ?? []
    let arrive = visit.arrivalDate == .distantPast ? nil : visit.arrivalDate.timeIntervalSince1970
    let depart = visit.departureDate == .distantFuture ? nil : visit.departureDate.timeIntervalSince1970
    var v: [String: Double] = [
      "lat": visit.coordinate.latitude, "lon": visit.coordinate.longitude,
      "acc": visit.horizontalAccuracy,
    ]
    if let a = arrive { v["arrive"] = a }
    if let d = depart { v["depart"] = d }
    // A departure completes the arrival delivered earlier for the same visit.
    if let a = arrive, let i = all.lastIndex(where: { $0["arrive"] == a }) {
      all[i] = v
    } else {
      all.append(v)
    }
    if all.count > 2000 { all.removeFirst(all.count - 2000) }
    UserDefaults.standard.set(all, forKey: key)
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let l = locations.last else { return }
    let fix: [String: Double] = ["lat": l.coordinate.latitude, "lon": l.coordinate.longitude, "acc": l.horizontalAccuracy]
    fixes.forEach { $0(fix) }
    fixes.removeAll()
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    fixes.forEach { $0(nil) }
    fixes.removeAll()
  }
}

/// The phone's speed while a stretch is open (docs/features/
/// activity-detection-fixes.md, change 1). Dart decides when a stretch starts
/// and ends (`devices/speed_capture.dart`); this only runs standard location
/// updates in between and keeps the samples in memory until Dart takes them.
/// No coordinates are kept, only speed and accuracy.
final class SandSpeed: NSObject, CLLocationManagerDelegate {
  private let manager = CLLocationManager()
  private var samples: [[Any]] = []
  private var running = false
  /// Stops updates even if Dart never says so.
  private var cap: DispatchWorkItem?

  override init() {
    super.init()
    manager.delegate = self
    // Ten metres keeps GPS on (speed comes from GPS Doppler; the hundred-metre
    // setting mostly uses Wi-Fi and cell, which report no speed) without
    // asking for the best fix the hardware can give.
    manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    manager.distanceFilter = kCLDistanceFilterNone
    manager.activityType = .other
    // Paused updates only resume in the foreground, which would lose the
    // rest of a ride after a red light. The cap bounds the cost instead.
    manager.pausesLocationUpdatesAutomatically = false
    manager.showsBackgroundLocationIndicator = false
  }

  func register(_ channel: FlutterMethodChannel) {
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      switch call.method {
      case "start":
        let seconds = ((call.arguments as? [String: Any])?["capSeconds"] as? NSNumber)?.doubleValue ?? 3 * 3600
        result(self.start(cap: seconds))
      case "stop":
        self.stop()
        result(nil)
      case "take":
        result(self.samples)
        self.samples.removeAll()
      case "running":
        result(self.running)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Returns why updates could not start, or nil when they run.
  private func start(cap seconds: Double) -> String? {
    let status = manager.authorizationStatus
    let active = UIApplication.shared.applicationState == .active
    // "While using" can start updates only in the foreground; they then carry
    // on in the background (with the blue pill).
    guard status == .authorizedAlways || (status == .authorizedWhenInUse && active) else {
      return status == .authorizedWhenInUse ? "background" : "permission"
    }
    manager.allowsBackgroundLocationUpdates = true
    if !running { manager.startUpdatingLocation() }
    running = true
    cap?.cancel()
    let item = DispatchWorkItem { [weak self] in self?.stop() }
    cap = item
    DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: item)
    return nil
  }

  private func stop() {
    cap?.cancel()
    cap = nil
    guard running else { return }
    running = false
    manager.stopUpdatingLocation()
    manager.allowsBackgroundLocationUpdates = false
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    for l in locations where l.horizontalAccuracy >= 0 {
      samples.append([l.timestamp.timeIntervalSince1970, l.speed < 0 ? NSNull() : l.speed, l.horizontalAccuracy])
    }
    // Dart takes them every 30 s; this only guards against it never coming.
    if samples.count > 20000 { samples.removeFirst(samples.count - 20000) }
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}

/// Draws SF Symbols into one sheet for Flutter (design/sand_symbols.dart), which
/// brushes it silver: white, keeping each symbol's layers in the alpha.
private final class SymbolSheet {
  func register(_ channel: FlutterMethodChannel) {
    channel.setMethodCallHandler { call, result in
      guard call.method == "sheet", let a = call.arguments as? [String: Any],
            let names = a["names"] as? [String], let cell = a["cell"] as? Int,
            let point = a["point"] as? Double else {
        result(FlutterMethodNotImplemented)
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        let sheet = Self.cached(names, cell: cell) ?? Self.draw(names, cell: cell, point: CGFloat(point))
        DispatchQueue.main.async { result(sheet) }
      }
    }
  }

  private static func columns(_ count: Int) -> Int {
    Int(Double(count).squareRoot().rounded(.up))
  }

  /// Drawing takes a third of a second, so launches after the first read the
  /// file. A new iOS may redraw its symbols; a new list makes a new name.
  private static func file(_ names: [String], cell: Int) -> URL? {
    let list = names.joined(separator: ",").utf8.reduce(5381) { ($0 &* 33) &+ Int($1) }
    let name = "symbols-\(UIDevice.current.systemVersion)-\(cell)-\(list).rgba"
    return FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?.appendingPathComponent(name)
  }

  private static func cached(_ names: [String], cell: Int) -> [String: Any]? {
    guard let url = file(names, cell: cell), let bytes = try? Data(contentsOf: url) else { return nil }
    let cols = columns(names.count), rows = (names.count + cols - 1) / cols
    return [
      "bytes": FlutterStandardTypedData(bytes: bytes),
      "width": cols * cell, "height": rows * cell, "cols": cols, "missing": [Int](),
    ]
  }

  private static func draw(_ names: [String], cell: Int, point: CGFloat) -> [String: Any]? {
    let cols = columns(names.count)
    let rows = (names.count + cols - 1) / cols
    let w = cols * cell, h = rows * cell
    guard let ctx = CGContext(
      data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }
    ctx.translateBy(x: 0, y: CGFloat(h))
    ctx.scaleBy(x: 1, y: -1)
    UIGraphicsPushContext(ctx)
    defer { UIGraphicsPopContext() }
    let style = UIImage.SymbolConfiguration(pointSize: point, weight: .regular)
      .applying(UIImage.SymbolConfiguration(hierarchicalColor: .white))
    var missing: [Int] = []
    for (i, name) in names.enumerated() {
      let box = CGRect(x: i % cols * cell, y: i / cols * cell, width: cell, height: cell)
      if name == "sand.scale" {
        drawScale(in: box, point: point)
      } else if let image = UIImage(systemName: name, withConfiguration: style)?.withRenderingMode(.alwaysOriginal) {
        // Wide symbols come down to the same box as the rest.
        let fit = min(1, point * 1.12 / max(image.size.width, image.size.height))
        let s = CGSize(width: image.size.width * fit, height: image.size.height * fit)
        image.draw(in: CGRect(x: box.midX - s.width / 2, y: box.midY - s.height / 2, width: s.width, height: s.height))
      } else {
        missing.append(i)
      }
    }
    guard let data = ctx.data else { return nil }
    let bytes = Data(bytes: data, count: w * h * 4)
    if missing.isEmpty, let url = file(names, cell: cell) { try? bytes.write(to: url, options: .atomic) }
    return [
      "bytes": FlutterStandardTypedData(bytes: bytes),
      "width": w, "height": h, "cols": cols, "missing": missing,
    ]
  }

  /// A bathroom scale: Apple has no symbol for a person's weight.
  private static func drawScale(in box: CGRect, point: CGFloat) {
    let side = point * 1.08
    let r = CGRect(x: box.midX - side / 2, y: box.midY - side / 2, width: side, height: side)
    UIColor.white.setFill()
    let body = UIBezierPath(roundedRect: r, cornerRadius: side * 0.24)
    let dial = UIBezierPath()
    let c = CGPoint(x: r.midX, y: r.minY + side * 0.47)
    dial.addArc(withCenter: c, radius: side * 0.26, startAngle: .pi, endAngle: 0, clockwise: true)
    dial.close()
    body.append(dial)
    body.usesEvenOddFillRule = true
    body.fill()
    let needle = UIBezierPath()
    needle.move(to: CGPoint(x: r.midX, y: c.y - side * 0.03))
    needle.addLine(to: CGPoint(x: r.midX + side * 0.11, y: c.y - side * 0.2))
    needle.lineWidth = side * 0.07
    needle.lineCapStyle = .round
    UIColor.white.setStroke()
    needle.stroke()
  }
}
