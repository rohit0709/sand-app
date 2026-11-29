// Every icon in SAND, named for what it means, so one change here changes it
// everywhere. [SandIcons.symbols] gives each its SF Symbol, which SandIcon draws in
// brushed silver (sand_symbols.dart). Phosphor stays underneath as the fallback, for
// tests and anywhere Apple's symbols aren't: the fonts are in assets/fonts (MIT) and
// the comments give each icon's Phosphor name. Rules in docs/design/system.md.

import 'package:flutter/widgets.dart' show IconData;

export 'sand_symbols.dart' show SandIcon;

abstract final class SandIcons {
  // Moving between pages.
  static const back = IconData(0xe138, fontFamily: 'SandIconsLight'); // caretLeft
  static const forward = IconData(0xe13a, fontFamily: 'SandIconsLight'); // caretRight
  static const expand = IconData(0xe136, fontFamily: 'SandIconsLight'); // caretDown
  static const collapse = IconData(0xe13c, fontFamily: 'SandIconsLight'); // caretUp
  static const up = IconData(0xe08e, fontFamily: 'SandIconsLight'); // arrowUp
  static const down = IconData(0xe03e, fontFamily: 'SandIconsLight'); // arrowDown
  static const next = IconData(0xe06c, fontFamily: 'SandIconsLight'); // arrowRight

  // Actions.
  static const add = IconData(0xe3d4, fontFamily: 'SandIconsLight'); // plus
  static const remove = IconData(0xe32a, fontFamily: 'SandIconsLight'); // minus
  static const close = IconData(0xe4f6, fontFamily: 'SandIconsLight'); // x
  static const check = IconData(0xe182, fontFamily: 'SandIconsLight'); // check
  static const checkHeavy = IconData(0xe182, fontFamily: 'SandIconsBold'); // check
  static const done = IconData(0xe184, fontFamily: 'SandIconsLight'); // checkCircle
  static const notDone = IconData(0xe18a, fontFamily: 'SandIconsLight'); // circle
  static const edit = IconData(0xe3b4, fontFamily: 'SandIconsLight'); // pencilSimple
  static const search = IconData(0xe30c, fontFamily: 'SandIconsLight'); // magnifyingGlass
  static const delete = IconData(0xe4a6, fontFamily: 'SandIconsLight'); // trash
  static const more = IconData(0xe1fe, fontFamily: 'SandIconsLight'); // dotsThree
  static const undo = IconData(0xe08a, fontFamily: 'SandIconsLight'); // arrowUUpLeft
  static const clear = IconData(0xe21e, fontFamily: 'SandIconsLight'); // eraser
  static const download = IconData(0xe20c, fontFamily: 'SandIconsLight'); // downloadSimple
  static const importFile = IconData(0xe61e, fontFamily: 'SandIconsLight'); // fileArrowUp
  static const spreadsheet = IconData(0xeb22, fontFamily: 'SandIconsLight'); // fileXls
  static const sync = IconData(0xe094, fontFamily: 'SandIconsLight'); // arrowsClockwise
  static const share = IconData(0xeaf0, fontFamily: 'SandIconsLight'); // export

  // Sessions.
  static const start = IconData(0xe3d0, fontFamily: 'SandIconsLight'); // play
  static const pause = IconData(0xe39e, fontFamily: 'SandIconsLight'); // pause
  static const finish = IconData(0xe46c, fontFamily: 'SandIconsLight'); // stop
  static const lap = IconData(0xe244, fontFamily: 'SandIconsLight'); // flag
  static const swapOrLoop = IconData(0xe3f6, fontFamily: 'SandIconsLight'); // repeat
  static const outAndBack = IconData(0xe0a0, fontFamily: 'SandIconsLight'); // arrowsLeftRight
  static const soundOn = IconData(0xe44a, fontFamily: 'SandIconsLight'); // speakerHigh
  static const soundOff = IconData(0xe45a, fontFamily: 'SandIconsLight'); // speakerSlash

  // Sports.
  static const lift = IconData(0xe0b6, fontFamily: 'SandIconsLight'); // barbell
  static const bjj = IconData(0xe57a, fontFamily: 'SandIconsLight'); // handFist
  static const run = IconData(0xe730, fontFamily: 'SandIconsLight'); // personSimpleRun
  static const walk = IconData(0xe73a, fontFamily: 'SandIconsLight'); // personSimpleWalk
  static const ride = IconData(0xe734, fontFamily: 'SandIconsLight'); // personSimpleBike
  static const swim = IconData(0xe736, fontFamily: 'SandIconsLight'); // personSimpleSwim
  static const football = IconData(0xe716, fontFamily: 'SandIconsLight'); // soccerBall
  static const mobility = IconData(0xed5c, fontFamily: 'SandIconsLight'); // personSimpleTaiChi
  static const activity = IconData(0xe000, fontFamily: 'SandIconsLight'); // pulse

  // The day.
  static const sleep = IconData(0xe330, fontFamily: 'SandIconsLight'); // moon
  static const bedtime = IconData(0xe0cc, fontFamily: 'SandIconsLight'); // bed
  static const meal = IconData(0xeaa4, fontFamily: 'SandIconsLight'); // bowlFood
  static const commute = IconData(0xe112, fontFamily: 'SandIconsLight'); // car
  static const play = IconData(0xe436, fontFamily: 'SandIconsLight'); // smiley
  static const chores = IconData(0xec54, fontFamily: 'SandIconsLight'); // broom
  static const heartRaised = IconData(0xe2ac, fontFamily: 'SandIconsLight'); // heartbeat
  static const bodyWeight = IconData(0xe628, fontFamily: 'SandIconsLight'); // gauge
  static const ill = IconData(0xe5cc, fontFamily: 'SandIconsLight'); // thermometerSimple
  static const earlier = IconData(0xe1a0, fontFamily: 'SandIconsLight'); // clockCounterClockwise
  static const best = IconData(0xe67e, fontFamily: 'SandIconsLight'); // trophy

  // The app.
  static const you = IconData(0xe4c2, fontFamily: 'SandIconsLight'); // user
  static const strap = IconData(0xe4e6, fontFamily: 'SandIconsLight'); // watch
  static const charging = IconData(0xe2de, fontFamily: 'SandIconsLight'); // lightning
  static const program = IconData(0xeadc, fontFamily: 'SandIconsLight'); // listChecks
  static const fixedProgram = IconData(0xe712, fontFamily: 'SandIconsLight'); // calendarCheck
  static const library = IconData(0xe0e6, fontFamily: 'SandIconsLight'); // bookOpen
  static const techniques = IconData(0xe0e4, fontFamily: 'SandIconsLight'); // bookBookmark
  static const trend = IconData(0xe154, fontFamily: 'SandIconsLight'); // chartLine
  static const bars = IconData(0xe150, fontFamily: 'SandIconsLight'); // chartBar
  static const table = IconData(0xe476, fontFamily: 'SandIconsLight'); // table
  static const usual = IconData(0xe21c, fontFamily: 'SandIconsLight'); // equals
  static const learning = IconData(0xe2b8, fontFamily: 'SandIconsLight'); // hourglassMedium
  static const warning = IconData(0xe4e0, fontFamily: 'SandIconsLight'); // warning
  static const day = IconData(0xe10a, fontFamily: 'SandIconsLight'); // calendarBlank
  static const days = IconData(0xe7b4, fontFamily: 'SandIconsLight'); // calendarDots
  static const dot = IconData(0xe18a, fontFamily: 'SandIconsFill'); // circle

  // Places and routes.
  static const place = IconData(0xe316, fontFamily: 'SandIconsLight'); // mapPin
  static const addPlace = IconData(0xe314, fontFamily: 'SandIconsLight'); // mapPinPlus
  static const noLocation = IconData(0xedd4, fontFamily: 'SandIconsLight'); // gpsSlash
  static const map = IconData(0xe31a, fontFamily: 'SandIconsLight'); // mapTrifold
  static const locate = IconData(0xedd6, fontFamily: 'SandIconsLight'); // gpsFix
  static const route = IconData(0xe39c, fontFamily: 'SandIconsLight'); // path

  /// The SF Symbol of each icon. `sand.scale` is drawn in AppDelegate.swift: Apple
  /// has no symbol for a person's weight.
  static final symbols = <IconData, String>{
    back: 'chevron.left',
    forward: 'chevron.right',
    expand: 'chevron.down',
    collapse: 'chevron.up',
    up: 'arrow.up',
    down: 'arrow.down',
    next: 'arrow.right',
    add: 'plus',
    remove: 'minus',
    close: 'xmark',
    check: 'checkmark',
    checkHeavy: 'checkmark',
    done: 'checkmark.circle.fill',
    notDone: 'circle',
    edit: 'pencil',
    search: 'magnifyingglass',
    delete: 'trash',
    more: 'ellipsis',
    undo: 'arrow.uturn.backward',
    clear: 'eraser',
    download: 'arrow.down.to.line',
    share: 'square.and.arrow.up',
    importFile: 'doc.badge.arrow.up',
    spreadsheet: 'tablecells',
    sync: 'arrow.clockwise',
    start: 'play.fill',
    pause: 'pause.fill',
    finish: 'stop.fill',
    lap: 'flag.fill',
    swapOrLoop: 'arrow.triangle.2.circlepath',
    outAndBack: 'arrow.left.arrow.right',
    soundOn: 'speaker.wave.2.fill',
    soundOff: 'speaker.slash.fill',
    lift: 'dumbbell.fill',
    bjj: 'figure.martial.arts',
    run: 'figure.run',
    walk: 'figure.walk',
    ride: 'figure.outdoor.cycle',
    swim: 'figure.pool.swim',
    football: 'soccerball',
    mobility: 'figure.flexibility',
    activity: 'waveform.path.ecg',
    sleep: 'moon.stars.fill',
    bedtime: 'bed.double.fill',
    meal: 'fork.knife',
    commute: 'car.fill',
    play: 'face.smiling',
    chores: 'bubbles.and.sparkles',
    heartRaised: 'heart.fill',
    bodyWeight: 'sand.scale',
    ill: 'thermometer.medium',
    earlier: 'clock.arrow.circlepath',
    best: 'trophy.fill',
    you: 'person.fill',
    strap: 'watch.analog',
    charging: 'bolt.fill',
    program: 'list.bullet.clipboard.fill',
    fixedProgram: 'calendar.badge.checkmark',
    library: 'books.vertical.fill',
    techniques: 'book.closed.fill',
    trend: 'chart.line.uptrend.xyaxis',
    bars: 'chart.bar.fill',
    table: 'tablecells',
    usual: 'equal',
    learning: 'hourglass',
    warning: 'exclamationmark.triangle.fill',
    day: 'calendar',
    days: 'calendar',
    dot: 'circle.fill',
    place: 'mappin',
    addPlace: 'mappin.and.ellipse',
    noLocation: 'location.slash.fill',
    map: 'map.fill',
    locate: 'location.fill',
    route: 'point.topleft.down.to.point.bottomright.curvepath.fill',
  };
}
