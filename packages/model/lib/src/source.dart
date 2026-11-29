/// Where a record came from.
enum DataSource {
  /// The official WHOOP data export (CSV files). Scores are WHOOP's own.
  whoopExport,

  /// A database exported from the OpenStrap Edge app.
  openStrapEdge,

  /// Our own Bluetooth connection to the strap.
  strap,

  /// Entered by hand.
  manual,
}
