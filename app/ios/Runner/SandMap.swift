import AVFoundation
import Flutter
import MapKit
import UIKit

// Apple Maps for runs, walks and rides: a MapKit view shown inside Flutter
// (app/lib/design/sand_map.dart), and spoken cues through the system speech
// synthesizer. Spec: docs/metrics/71-running.md.

/// Creates one map per `UiKitView(viewType: "sand/map")`.
final class SandMapFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol { FlutterStandardMessageCodec.sharedInstance() }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    SandMapView(frame: frame, id: viewId, args: args as? [String: Any] ?? [:], messenger: messenger)
  }
}

/// A line on the map, with the style it was given.
private final class SandLine: MKPolyline {
  var color: UIColor = .systemOrange
  var width: CGFloat = 5
  var dashed = false
}

/// A dot on the map: a filled circle with a ring, optionally a short label.
private final class SandPin: NSObject, MKAnnotation {
  let coordinate: CLLocationCoordinate2D
  let color: UIColor
  let ring: UIColor
  let size: CGFloat
  let label: String?

  init(_ m: [String: Any]) {
    coordinate = CLLocationCoordinate2D(latitude: m["lat"] as? Double ?? 0, longitude: m["lon"] as? Double ?? 0)
    color = argb(m["color"])
    ring = argb(m["ring"])
    size = CGFloat(m["size"] as? Double ?? 14)
    label = m["label"] as? String
  }
}

private func argb(_ v: Any?) -> UIColor {
  let n = (v as? NSNumber)?.uint32Value ?? 0xFFE9906A
  return UIColor(
    red: CGFloat((n >> 16) & 0xFF) / 255, green: CGFloat((n >> 8) & 0xFF) / 255,
    blue: CGFloat(n & 0xFF) / 255, alpha: CGFloat((n >> 24) & 0xFF) / 255)
}

private func coords(_ v: Any?) -> [CLLocationCoordinate2D] {
  ((v as? [[Double]]) ?? []).compactMap { $0.count >= 2 ? CLLocationCoordinate2D(latitude: $0[0], longitude: $0[1]) : nil }
}

final class SandMapView: NSObject, FlutterPlatformView, MKMapViewDelegate, UIGestureRecognizerDelegate {
  private let map: MKMapView
  private let channel: FlutterMethodChannel
  private var lines: [SandLine] = []
  private var pins: [SandPin] = []
  private var wantFollow = false

  init(frame: CGRect, id: Int64, args: [String: Any], messenger: FlutterBinaryMessenger) {
    map = MKMapView(frame: frame)
    channel = FlutterMethodChannel(name: "sand/map/\(id)", binaryMessenger: messenger)
    super.init()
    map.delegate = self
    map.isRotateEnabled = false
    map.isPitchEnabled = false
    map.showsCompass = false
    if #available(iOS 16.0, *) {
      // Muted roads and land, so the route is what stands out; parks and
      // water stay, since that is where people run.
      let config = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
      config.pointOfInterestFilter = MKPointOfInterestFilter(including: [.park, .beach, .nationalPark, .stadium])
      map.preferredConfiguration = config
    } else {
      map.pointOfInterestFilter = MKPointOfInterestFilter(including: [.park, .beach, .nationalPark])
    }

    let tap = UITapGestureRecognizer(target: self, action: #selector(tapped(_:)))
    let doubleTap = UITapGestureRecognizer(target: nil, action: nil)
    doubleTap.numberOfTapsRequired = 2
    doubleTap.delegate = self
    tap.require(toFail: doubleTap)
    map.addGestureRecognizer(doubleTap)
    map.addGestureRecognizer(tap)

    apply(args, first: true)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      let a = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      case "update": self.apply(a, first: false)
      case "move": self.move(a)
      case "fit": self.fit(a)
      default: return result(FlutterMethodNotImplemented)
      }
      result(nil)
    }
  }

  func view() -> UIView { map }

  /// Everything the Dart side describes: style, lines, pins, the blue dot,
  /// following, and (at creation) the camera.
  private func apply(_ a: [String: Any], first: Bool) {
    if let dark = a["dark"] as? Bool { map.overrideUserInterfaceStyle = dark ? .dark : .light }
    if let interactive = a["interactive"] as? Bool {
      map.isScrollEnabled = interactive
      map.isZoomEnabled = interactive
    }
    if let raw = a["lines"] as? [[String: Any]] {
      map.removeOverlays(lines)
      lines = raw.compactMap { l in
        let c = coords(l["points"])
        guard c.count >= 2 else { return nil }
        let line = SandLine(coordinates: c, count: c.count)
        line.color = argb(l["color"])
        line.width = CGFloat(l["width"] as? Double ?? 5)
        line.dashed = l["dashed"] as? Bool ?? false
        return line
      }
      map.addOverlays(lines, level: .aboveRoads)
    }
    if let raw = a["markers"] as? [[String: Any]] {
      map.removeAnnotations(pins)
      pins = raw.map(SandPin.init)
      map.addAnnotations(pins)
    }
    if let shows = a["showsUser"] as? Bool, map.showsUserLocation != shows { map.showsUserLocation = shows }
    if let follow = a["follow"] as? Bool, follow != wantFollow || first {
      wantFollow = follow
      if follow {
        map.setUserTrackingMode(.follow, animated: !first)
      } else if map.userTrackingMode != .none {
        map.setUserTrackingMode(.none, animated: false)
      }
    }
    if first {
      if let fitArgs = a["fit"] as? [String: Any] {
        fit(fitArgs.merging(["animated": false]) { _, n in n })
      } else if let c = a["center"] as? [Double], c.count == 2, !(wantFollow && map.userLocation.location != nil) {
        move(["lat": c[0], "lon": c[1], "zoom": a["zoom"] ?? 15, "animated": false])
      }
    }
  }

  /// Centres on a point at a web-map zoom level (0 = the world, 16 = streets).
  private func move(_ a: [String: Any]) {
    guard let lat = a["lat"] as? Double, let lon = a["lon"] as? Double else { return }
    let centre = CLLocationCoordinate2D(latitude: lat, longitude: lon)
    let animated = a["animated"] as? Bool ?? true
    if let zoom = a["zoom"] as? Double {
      let w = max(map.bounds.width, 320), h = max(map.bounds.height, 320)
      let lonDelta = min(360, 360 * Double(w) / (256 * pow(2, zoom)))
      let latDelta = min(170, lonDelta * Double(h / w) * cos(lat * .pi / 180))
      map.setRegion(MKCoordinateRegion(center: centre, span: MKCoordinateSpan(latitudeDelta: latDelta, longitudeDelta: lonDelta)), animated: animated)
    } else {
      map.setCenter(centre, animated: animated)
    }
  }

  /// Shows all of the given points, with padding in points.
  private func fit(_ a: [String: Any]) {
    let c = coords(a["points"])
    guard !c.isEmpty else { return }
    let p = CGFloat(a["padding"] as? Double ?? 32)
    var rect = MKMapRect.null
    for x in c {
      let pt = MKMapPoint(x)
      rect = rect.union(MKMapRect(x: pt.x, y: pt.y, width: 0, height: 0))
    }
    // A single point, or a very short line: at least ~400 m across.
    let minSize = 400 * MKMapPointsPerMeterAtLatitude(c[0].latitude)
    if rect.size.width < minSize && rect.size.height < minSize {
      rect = rect.insetBy(dx: -(minSize - rect.size.width) / 2, dy: -(minSize - rect.size.height) / 2)
    }
    map.setVisibleMapRect(rect, edgePadding: UIEdgeInsets(top: p, left: p, bottom: p, right: p), animated: a["animated"] as? Bool ?? true)
  }

  @objc private func tapped(_ g: UITapGestureRecognizer) {
    guard g.state == .ended else { return }
    let c = map.convert(g.location(in: map), toCoordinateFrom: map)
    channel.invokeMethod("tap", arguments: ["lat": c.latitude, "lon": c.longitude])
  }

  func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }

  // MARK: MKMapViewDelegate

  func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
    guard let line = overlay as? SandLine else { return MKOverlayRenderer(overlay: overlay) }
    let r = MKPolylineRenderer(polyline: line)
    r.strokeColor = line.color
    r.lineWidth = line.width
    r.lineCap = .round
    r.lineJoin = .round
    if line.dashed { r.lineDashPattern = [NSNumber(value: Double(line.width) * 0.2), NSNumber(value: Double(line.width) * 2)] }
    return r
  }

  func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
    guard let pin = annotation as? SandPin else { return nil } // the blue dot stays Apple's
    let v = mapView.dequeueReusableAnnotationView(withIdentifier: "sand") ?? MKAnnotationView(annotation: pin, reuseIdentifier: "sand")
    v.annotation = pin
    v.image = Self.dot(pin)
    v.canShowCallout = false
    v.isUserInteractionEnabled = false
    v.displayPriority = .required
    return v
  }

  /// Leaving follow mode by panning tells Flutter, so it can offer to recentre.
  func mapView(_ mapView: MKMapView, didChange mode: MKUserTrackingMode, animated: Bool) {
    if mode == .none && wantFollow {
      wantFollow = false
      channel.invokeMethod("follow", arguments: ["on": false])
    }
  }

  private static func dot(_ p: SandPin) -> UIImage {
    let ring: CGFloat = 3
    let s = p.size + ring * 2
    return UIGraphicsImageRenderer(size: CGSize(width: s, height: s)).image { ctx in
      p.ring.setFill()
      ctx.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: s, height: s))
      p.color.setFill()
      ctx.cgContext.fillEllipse(in: CGRect(x: ring, y: ring, width: p.size, height: p.size))
      if let label = p.label, !label.isEmpty {
        let font = UIFont.systemFont(ofSize: p.size * 0.55, weight: .semibold)
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: p.ring]
        let t = (label as NSString).size(withAttributes: attrs)
        (label as NSString).draw(at: CGPoint(x: (s - t.width) / 2, y: (s - t.height) / 2), withAttributes: attrs)
      }
    }
  }
}

/// Spoken cues ("sand/speech"): the system voice, ducking music while it talks.
final class SandSpeech: NSObject, AVSpeechSynthesizerDelegate {
  private let synth = AVSpeechSynthesizer()

  override init() {
    super.init()
    synth.delegate = self
  }

  func register(_ channel: FlutterMethodChannel) {
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      switch call.method {
      case "say":
        guard let text = (call.arguments as? [String: Any])?["text"] as? String else {
          return result(FlutterError(code: "args", message: "text", details: nil))
        }
        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(.playback, mode: .voicePrompt, options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers])
        try? s.setActive(true)
        let u = AVSpeechUtterance(string: text)
        u.voice = AVSpeechSynthesisVoice(language: AVSpeechSynthesisVoice.currentLanguageCode())
        u.rate = AVSpeechUtteranceDefaultSpeechRate
        self.synth.speak(u)
        result(nil)
      case "stop":
        self.synth.stopSpeaking(at: .immediate)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
    guard !synthesizer.isSpeaking else { return }
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }
}
