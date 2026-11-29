// The strap screen talks to Bluetooth (flutter_blue_plus), which the web build
// does not have. The web build gets a stub; it never talks to the strap.
export 'strap_entry_native.dart' if (dart.library.js_interop) 'strap_entry_web.dart';
