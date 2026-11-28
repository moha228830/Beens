/// Where the app finds its API. Set it when building, no code change needed:
///   flutter run --dart-define=API_BASE=http://10.0.2.2:3000            (Android emulator -> API on your computer)
///   flutter run --dart-define=API_BASE=http://localhost:3000           (iOS simulator)
///   flutter build apk --dart-define=API_BASE=https://api.example.com   (release: always https)
/// In the Tapnova trial (sandbox) the API runs beside the app at 127.0.0.1:3001 (the default here).
const String apiBase = String.fromEnvironment('API_BASE', defaultValue: 'http://127.0.0.1:3001');

/// Free OpenStreetMap tiles: no key needed. Please keep the attribution visible on the map.
const String osmTiles = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const String appPackage = 'kw.nahhal.app';
