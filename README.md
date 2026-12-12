# Sky Movie

A Flutter starter for a cinematic streaming client on Android and Windows. Sky Movie includes a native Moviebox-API REST adapter plus a legacy configurable JSON catalog and a local guest library.

## Run locally

Install Flutter with Android and Windows desktop support, then run from this folder:

```sh
flutter create --platforms=android,windows --project-name sky_movie --org com.skymovie --no-pub .
flutter pub get
flutter run -d windows
flutter run -d android
```

The GitHub Actions workflow builds a release APK on every push to `main` and uploads it as the `sky-movie-android-apk` workflow artifact. It also generates the Android and Windows platform scaffolding in CI. Enable Windows desktop locally if needed (`flutter config --enable-windows-desktop`).

## Catalog contract

Configure your running Moviebox-API FastAPI server URL in **Settings → MovieBox API Server** (for example, `https://your-deployed-api.example`). The Moviebox documentation page at `https://faisaljs.github.io/Moviebox-API/` is not an API server URL. The app uses `/home/all`, `/movies`, `/tv-series`, `/animation`, `/search`, and `/api/stream/{subject_id}`. A legacy custom JSON catalog remains available under Settings → Legacy JSON Catalog. Its endpoint should return JSON with a `results` array (or a top-level array). Each result may include:

- `id` (string), `title` (string), `overview` (string)
- `posterUrl`, `backdropUrl`, `year`, `rating`, `genres`, `type`
- `streamUrl` (a URL you are authorized to play), `trailerUrl`

The app only exposes playback options supplied by the catalog. HLS/DASH adaptive playback, DRM, and provider-specific login flows require a provider adapter and compatible player package; they are not simulated here. The app does not scrape or bypass paid services.

## Included

- Responsive cinematic home, Movies, TV Shows, Anime, Search, My List, History, and Settings navigation.
- MovieBox home/catalog/search integration, stream-source lookup, watchlist, and history from local guest storage.
- Catalog loading/error/empty states and pull-to-refresh on mobile.
- Details dialog, resume points, and basic native video playback for a provided direct stream URL.
- Local preferences for API endpoint, playback speed, autoplay preference, and clearing personal data.

## Limitations

No backend, account service, real catalog endpoint, or stream URLs were included. The app currently resolves the first direct source returned by the API. Full season/episode selection, subtitle/audio/quality controls, adaptive HLS/DASH handling, and profile sync require additional player/provider-specific work. No catalog data is fabricated. The Android release build will be available from the GitHub Actions artifact when the workflow completes.

