import 'package:flutter/foundation.dart';

/// What the open session screen tells the rest of the app, so Today can show
/// the set in hand and the rest left while a session runs. The session screen
/// publishes; Today only reads.
class LiveSession extends ChangeNotifier {
  int? sessionId;
  DateTime? restEnd;
  String? exercise;

  /// "set 3 of 4".
  String? setText;

  /// "142.5 kg × 3".
  String? target;
  bool recordIfDone = false;
  int setsDone = 0;
  int setsTotal = 0;

  /// One value per 15 s, newest last.
  final List<double> hrCurve = [];

  double? kg;

  /// "kg" or "kg each".
  String? unit;
  double? bar;

  /// Plates on one side, inner to outer.
  List<double> perSide = [];
  int? targetReps;
  Set<int> prReps = {};
  int restTotal = 0;
  String? feedbackTitle;

  /// "best", "better" or "same".
  String? feedbackTone;
  String? nextText;
  int setIndex = 0;
  int setsPlanned = 0;

  /// Logs that many reps for the set in hand (the lock screen's buttons).
  void Function(int reps)? logReps;

  /// Logs the set in hand; null while the session screen is not alive.
  VoidCallback? logCurrentSet;

  // BJJ (docs/design/bjj-session.md §6); B04 fills these.
  /// 'strength' or 'bjj'.
  String sport = 'strength';

  /// 'before', 'round' or 'rest'.
  String? bjjPhase;
  DateTime? phaseEnd;
  int phaseTotal = 0;
  int roundIndex = 0;

  /// Null = open-ended.
  int? roundsPlanned;
  int roundsDone = 0;
  Set<int> satOut = {};

  /// 'subs', 'pick:me', 'pick:them', 'another', 'place', 'effort' or 'logged'.
  String? restStep;
  List<String> usualGot = [];
  List<String> usualCaught = [];

  /// e.g. "↓ 24 · beat 27".
  String? goalText;
  bool sitOutNext = false;

  /// A lock-screen button: noSubs, gotOne, gotCaught, sub, another, place,
  /// effort, sitOut, endRound.
  void Function(String action, String? value)? bjjAction;

  DateTime? _lastSample;

  void update({
    required int sessionId,
    DateTime? restEnd,
    String? exercise,
    String? setText,
    String? target,
    bool recordIfDone = false,
    int setsDone = 0,
    int setsTotal = 0,
    VoidCallback? logCurrentSet,
    double? kg,
    String? unit,
    double? bar,
    List<double> perSide = const [],
    int? targetReps,
    Set<int> prReps = const {},
    int restTotal = 0,
    String? feedbackTitle,
    String? feedbackTone,
    String? nextText,
    int setIndex = 0,
    int setsPlanned = 0,
    void Function(int reps)? logReps,
    String sport = 'strength',
    String? bjjPhase,
    DateTime? phaseEnd,
    int phaseTotal = 0,
    int roundIndex = 0,
    int? roundsPlanned,
    int roundsDone = 0,
    Set<int> satOut = const {},
    String? restStep,
    List<String> usualGot = const [],
    List<String> usualCaught = const [],
    String? goalText,
    bool sitOutNext = false,
    void Function(String action, String? value)? bjjAction,
  }) {
    if (this.sessionId != sessionId) {
      hrCurve.clear();
      _lastSample = null;
    }
    this.sessionId = sessionId;
    this.restEnd = restEnd;
    this.exercise = exercise;
    this.setText = setText;
    this.target = target;
    this.recordIfDone = recordIfDone;
    this.setsDone = setsDone;
    this.setsTotal = setsTotal;
    this.logCurrentSet = logCurrentSet;
    this.kg = kg;
    this.unit = unit;
    this.bar = bar;
    this.perSide = perSide;
    this.targetReps = targetReps;
    this.prReps = prReps;
    this.restTotal = restTotal;
    this.feedbackTitle = feedbackTitle;
    this.feedbackTone = feedbackTone;
    this.nextText = nextText;
    this.setIndex = setIndex;
    this.setsPlanned = setsPlanned;
    this.logReps = logReps;
    this.sport = sport;
    this.bjjPhase = bjjPhase;
    this.phaseEnd = phaseEnd;
    this.phaseTotal = phaseTotal;
    this.roundIndex = roundIndex;
    this.roundsPlanned = roundsPlanned;
    this.roundsDone = roundsDone;
    this.satOut = satOut;
    this.restStep = restStep;
    this.usualGot = usualGot;
    this.usualCaught = usualCaught;
    this.goalText = goalText;
    this.sitOutNext = sitOutNext;
    this.bjjAction = bjjAction;
    notifyListeners();
  }

  /// Adds a heart-rate reading to the curve, at most one per 15 s.
  void sampleHr(int? hr) {
    if (hr == null || sessionId == null) return;
    final now = DateTime.now();
    if (_lastSample != null && now.difference(_lastSample!).inSeconds < 15) return;
    _lastSample = now;
    hrCurve.add(hr.toDouble());
    notifyListeners();
  }

  /// The session screen has gone but the session is still open: the set
  /// stays, its button does not.
  void detach() {
    if (logCurrentSet == null) return;
    logCurrentSet = null;
    // Called from dispose, where listeners must not rebuild yet.
    Future.microtask(notifyListeners);
  }

  void clear() {
    sessionId = null;
    restEnd = null;
    exercise = setText = target = null;
    recordIfDone = false;
    setsDone = setsTotal = 0;
    hrCurve.clear();
    logCurrentSet = null;
    kg = unit = bar = targetReps = feedbackTitle = feedbackTone = nextText =
        null;
    perSide = [];
    prReps = {};
    restTotal = setIndex = setsPlanned = 0;
    logReps = null;
    sport = 'strength';
    bjjPhase = restStep = goalText = null;
    phaseEnd = null;
    phaseTotal = roundIndex = roundsDone = 0;
    roundsPlanned = null;
    satOut = {};
    usualGot = [];
    usualCaught = [];
    sitOutNext = false;
    bjjAction = null;
    _lastSample = null;
    notifyListeners();
  }
}

final LiveSession liveSession = LiveSession();
