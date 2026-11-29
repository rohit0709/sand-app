import 'source.dart';

/// One answer to a daily yes/no habit question.
class JournalAnswer {
  const JournalAnswer({
    required this.source,
    required this.day,
    required this.question,
    required this.answeredYes,
    this.notes,
  });

  final DataSource source;

  /// The local calendar day the answer belongs to.
  final DateTime day;
  final String question;
  final bool answeredYes;
  final String? notes;
}
