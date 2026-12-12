# Sky Movie

A Flutter starter for a cinematic streaming client on Android and Windows. This workspace did not contain an existing app or MovieBox/Parda API integration, so Sky Movie uses a configurable catalog endpoint and a local guest library instead of invented titles or unverified server links.

## Run

Install Flutter with Android and Windows desktop support, then run from this folder:

```sh
flutter pub get
flutter run -d windows
flutter run -d android
```

Enable Windows desktop on your Flutter installation if needed (`flutter config --enable-windows-desktop`).

## Catalog contract

Configure a catalog URL in **Settings → Catalog endpoint**. The endpoint should return JSON with a `results` array (or a top-level array). Each result may include:

- `id` (string), `title` (string), `overview` (string)
- `posterUrl`, `backdropUrl`, `year`, `rating`, `genres`, `type`
- `streamUrl` (a URL you are authorized to play), `trailerUrl`

The app only exposes playback options supplied by the catalog. HLS/DASH adaptive playback, DRM, and provider-specific login flows require a provider adapter and compatible player package; they are not simulated here. The app does not scrape or bypass paid services.

## Included

- Responsive cinematic home, Movies, TV Shows, Anime, Search, My List, History, and Settings navigation.
- Search against loaded catalog data, watchlist, history, and Continue Watching from local guest storage.
- Catalog loading/error/empty states and pull-to-refresh on mobile.
- Details dialog, resume points, and basic native video playback for a provided direct stream URL.
- Local preferences for API endpoint, playback speed, autoplay preference, and clearing personal data.

## Limitations

No backend, account service, real catalog endpoint, or stream URLs were included. Remote search filters, episode/season APIs, subtitles/audio/quality tracks, trailers, recommendations, profile sync, and cross-device history need support from an authorized provider. No catalog data is fabricated. Flutter was not available in the authoring environment, so the project could not be compiled here.

