/// Where a record came from.
enum DataSource {
  /// The official WHOOP data export (CSV files). Scores are WHOOP's own.
  whoopExport,

  /// NOOP's "Export CSV" zip: WHOOP's four files, rows NOOP computed from the
  /// strap marked "noop (APPROXIMATE)" in a Source column. Those rows are
  /// saved with this source; NOOP's copies of WHOOP rows stay [whoopExport].
  noopExport,

  /// A database exported from the OpenStrap Edge app.
  openStrapEdge,

  /// Our own Bluetooth connection to the strap.
  strap,

  /// Entered by hand.
  manual,
}
