/// Where the app finds its API.
/// In the Tapnova trial (sandbox) the API runs beside the app at 127.0.0.1:3001.
/// For the real server, change it to 'https://<the server address>' before building the release app.
const String apiBase = 'http://127.0.0.1:3001';

/// Free OpenStreetMap tiles: no key needed. Please keep the attribution visible on the map.
const String osmTiles = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const String appPackage = 'kw.nahhal.app';
