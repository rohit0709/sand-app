/// Shared record types for Training OS.
///
/// These are the plain values that importers produce and the store persists.
/// Every record carries its [DataSource] so derived numbers can always say
/// where they came from.
library;

export 'src/source.dart';
export 'src/daily_cycle.dart';
export 'src/sleep_record.dart';
export 'src/workout_record.dart';
export 'src/journal_answer.dart';
export 'src/local_time.dart';
export 'src/strap_sample.dart';
