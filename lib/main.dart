import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

const ink = Color(0xFF090B10);
const panel = Color(0xFF141821);
const accent = Color(0xFF8C5CFF);

void main() => runApp(const SkyMovieApp());

class SkyMovieApp extends StatelessWidget {
  const SkyMovieApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Sky Movie',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: ink,
          colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark),
          useMaterial3: true,
          fontFamily: 'Arial',
        ),
        home: const Shell(),
      );
}

class Film {
  Film({required this.id, required this.title, this.overview = '', this.poster = '', this.backdrop = '', this.year = '', this.rating = '', this.type = 'Movie', this.stream = '', this.genres = const [], this.slug = '', this.subjectId = ''});
  final String id, title, overview, poster, backdrop, year, rating, type, stream, slug, subjectId;
  final List<String> genres;
  factory Film.fromJson(Map<String, dynamic> j) => Film(
        id: '${j['id'] ?? j['title'] ?? ''}', title: '${j['title'] ?? ''}', overview: '${j['overview'] ?? ''}',
        poster: '${j['posterUrl'] ?? ''}', backdrop: '${j['backdropUrl'] ?? ''}', year: '${j['year'] ?? ''}',
        rating: '${j['rating'] ?? ''}', type: '${j['type'] ?? 'Movie'}', stream: '${j['streamUrl'] ?? ''}',
        genres: (j['genres'] is List) ? (j['genres'] as List).map((e) => '$e').toList() : const [], slug: '${j['slug'] ?? ''}', subjectId: '${j['subjectId'] ?? ''}',
      );
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'overview': overview, 'posterUrl': poster, 'backdropUrl': backdrop, 'year': year, 'rating': rating, 'type': type, 'streamUrl': stream, 'genres': genres, 'slug': slug, 'subjectId': subjectId};
}

class Catalog {
  Future<List<Film>> load(String endpoint) async {
    if (endpoint.trim().isEmpty) return [];
    final uri = Uri.tryParse(endpoint.trim());
    if (uri == null || !uri.hasScheme || !['https', 'http'].contains(uri.scheme)) throw Exception('Enter a valid HTTP or HTTPS catalog URL in Settings.');
    final response = await http.get(uri, headers: {'Accept': 'application/json'}).timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) throw Exception('Catalog returned HTTP ${response.statusCode}.');
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final rows = decoded is List ? decoded : (decoded is Map && decoded['results'] is List ? decoded['results'] as List : null);
    if (rows == null) throw Exception('Catalog response must be an array or contain a results array.');
    return rows.whereType<Map<String, dynamic>>().map(Film.fromJson).where((f) => f.title.isNotEmpty).toList();
  }
}


class MovieboxCatalog {
  MovieboxCatalog(this.baseUrl);
  final String baseUrl;
  Uri _uri(String path, [Map<String, String>? query]) {
    final base = baseUrl.trim().replaceAll(RegExp(r'/+ { const Shell({super.key}); @override State<Shell> createState() => _ShellState(); }
class _ShellState extends State<Shell> {
  int page = 0;
  bool busy = false;
  String error = '', endpoint = '', query = '', movieboxBaseUrl = '';
  List<Film> films = [], watchlist = [], history = [];
  final catalog = Catalog();
  late MovieboxCatalog moviebox;
  final titles = ['Home', 'Movies', 'TV Shows', 'Anime', 'Search', 'My List', 'History', 'Settings'];
  @override void initState() { super.initState(); _restore(); }
  Future<void> _restore() async {
    final p = await SharedPreferences.getInstance();
    endpoint = p.getString('endpoint') ?? '';
    movieboxBaseUrl = p.getString('movieboxBaseUrl') ?? '';
    moviebox = MovieboxCatalog(movieboxBaseUrl);
    watchlist = _decode(p.getString('watchlist'));
    history = _decode(p.getString('history'));
    if (mounted) { setState(() {}); if (movieboxBaseUrl.isNotEmpty || endpoint.isNotEmpty) _load(); }
  }
  List<Film> _decode(String? raw) { if (raw == null) return []; try { return (jsonDecode(raw) as List).map((e) => Film.fromJson(Map<String, dynamic>.from(e))).toList(); } catch (_) { return []; } }
  Future<void> _save() async { final p = await SharedPreferences.getInstance(); await p.setString('watchlist', jsonEncode(watchlist.map((e) => e.toJson()).toList())); await p.setString('history', jsonEncode(history.map((e) => e.toJson()).toList())); }
  Future<void> _load() async {
    setState(() { busy = true; error = ''; });
    try {
      if (movieboxBaseUrl.trim().isNotEmpty) {
        final section = page == 1 ? 'movies' : page == 2 ? 'tv-series' : page == 3 ? 'animation' : 'home';
        final result = await moviebox.load(section);
        if (mounted) setState(() => films = result);
      } else if (endpoint.trim().isNotEmpty) {
        final result = await catalog.load(endpoint);
        if (mounted) setState(() => films = result);
      } else if (mounted) { setState(() => films = []); }
    } catch (e) { if (mounted) setState(() => error = e.toString().replaceFirst('Exception: ', '')); }
    finally { if (mounted) setState(() => busy = false); }
  }
  void _toggle(Film f) { setState(() { watchlist.any((e) => e.id == f.id) ? watchlist.removeWhere((e) => e.id == f.id) : watchlist.insert(0, f); }); _save(); }
  Future<void> _play(Film f) async {
    Film playable = f;
    if (f.stream.isEmpty && movieboxBaseUrl.trim().isNotEmpty && f.subjectId.isNotEmpty && f.slug.isNotEmpty) {
      try {
        final result = await moviebox.streams(f.subjectId, f.slug);
        final sources = result['sources'];
        if (sources is List && sources.isNotEmpty) {
          final first = Map<String, dynamic>.from(sources.first as Map);
          final url = '${first['url'] ?? ''}';
          if (url.isNotEmpty) playable = Film(id: f.id, title: f.title, overview: f.overview,
            poster: f.poster, backdrop: f.backdrop, year: f.year, rating: f.rating,
            type: f.type, stream: url, genres: f.genres, slug: f.slug, subjectId: f.subjectId);
        }
      } catch (e) { _snack('Could not resolve stream: $e'); return; }
    }
    if (playable.stream.isEmpty) { _snack('No direct playback source was returned.'); return; }
    history.removeWhere((e) => e.id == f.id); history.insert(0, playable); await _save();
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => Player(film: playable)));
  }
  void _snack(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s), behavior: SnackBarBehavior.floating));
  @override Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 860;
    final body = _content();
    return Scaffold(
      body: Row(children: [if (wide) NavigationRail(backgroundColor: ink, extended: MediaQuery.sizeOf(context).width > 1120, selectedIndex: page, onDestinationSelected: (v) { setState(() => page = v); if (v <= 3) _load(); }, labelType: MediaQuery.sizeOf(context).width > 1120 ? null : NavigationRailLabelType.all, leading: const Padding(padding: EdgeInsets.symmetric(vertical: 28), child: Icon(Icons.play_circle_fill, color: accent, size: 34)), destinations: [Icons.home_outlined, Icons.movie_outlined, Icons.live_tv_outlined, Icons.animation_outlined, Icons.search, Icons.bookmark_border, Icons.history, Icons.settings_outlined].asMap().entries.map((e) => NavigationRailDestination(icon: Icon(e.value), label: Text(titles[e.key]))).toList()), Expanded(child: Column(children: [if (!wide) _topBar(), Expanded(child: body)]))]),
      bottomNavigationBar: wide ? null : NavigationBar(backgroundColor: panel, selectedIndex: page > 4 ? 4 : page, onDestinationSelected: (v) { if (v == 4) { showModalBottomSheet(context: context, backgroundColor: panel, builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [for (final entry in <int, String>{2: 'TV Shows', 3: 'Anime', 6: 'History', 7: 'Settings'}.entries) ListTile(title: Text(entry.value), onTap: () { Navigator.pop(ctx); setState(() => page = entry.key); if (entry.key <= 3) _load(); })]))); } else { setState(() => page = v == 1 ? 1 : v == 2 ? 4 : v == 3 ? 5 : 0); if (v == 0 || v == 1) _load(); } }, destinations: const [NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'), NavigationDestination(icon: Icon(Icons.movie_outlined), label: 'Movies'), NavigationDestination(icon: Icon(Icons.search), label: 'Search'), NavigationDestination(icon: Icon(Icons.bookmark_border), label: 'My List'), NavigationDestination(icon: Icon(Icons.menu), label: 'More')]),
    );
  }
  Widget _topBar() => SafeArea(bottom: false, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12), child: Row(children: [const Icon(Icons.play_circle_fill, color: accent), const SizedBox(width: 8), const Text('SKY MOVIE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5)), const Spacer(), IconButton(onPressed: () => setState(() => page = 4), icon: const Icon(Icons.search))])));
  Widget _content() {
    if (page == 7) return _settings();
    if (page == 5) return _library('My List', watchlist);
    if (page == 6) return _library('Watch History', history);
    if (page == 4) return _search();
    List<Film> shown = films;
    if (page == 1) shown = films.where((f) => f.type.toLowerCase() == 'movie').toList();
    if (page == 2) shown = films.where((f) => f.type.toLowerCase().contains('tv') || f.type.toLowerCase().contains('series')).toList();
    if (page == 3) shown = films.where((f) => f.type.toLowerCase() == 'anime' || f.genres.any((g) => g.toLowerCase() == 'anime')).toList();
    return RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(24, 20, 24, 40), children: [
      if (page == 0) _hero(shown.isNotEmpty ? shown.first : null),
      Padding(padding: const EdgeInsets.only(top: 24, bottom: 14), child: Text(page == 0 ? 'Explore your next favorite' : titles[page], style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800))),
      if (busy) const LinearProgressIndicator(color: accent),
      if (error.isNotEmpty) _notice(Icons.cloud_off_outlined, 'Catalog unavailable', error, action: 'Retry', onPressed: _load)
      else if (shown.isEmpty && !busy) _notice(Icons.local_movies_outlined, endpoint.isEmpty ? 'Connect a catalog' : 'Nothing here yet', endpoint.isEmpty ? 'Add an authorized catalog endpoint in Settings to load real titles.' : 'Your catalog returned no titles for this section.', action: 'Settings', onPressed: () => setState(() => page = 7))
      else _grid(shown),
    ]));
  }
  Widget _hero(Film? f) => Container(height: 300, decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), color: panel, image: f != null && f.backdrop.isNotEmpty ? DecorationImage(image: NetworkImage(f.backdrop), fit: BoxFit.cover, onError: (_, __) {}) : null), child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: const LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [Colors.transparent, Color(0xEE090B10), Color(0xFF090B10)])), padding: const EdgeInsets.all(28), child: Align(alignment: Alignment.centerLeft, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 490), child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('YOUR CINEMA, YOUR WAY', style: TextStyle(color: Color(0xFFBDAAFF), letterSpacing: 2, fontWeight: FontWeight.bold)), const SizedBox(height: 14), Text(f?.title ?? 'A world of stories awaits', style: const TextStyle(fontSize: 34, height: 1.05, fontWeight: FontWeight.w900)), const SizedBox(height: 12), Text(f?.overview ?? 'Connect your authorized catalog to discover movies and series in one place.', maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70)), const SizedBox(height: 18), Wrap(spacing: 10, children: [FilledButton.icon(onPressed: f == null ? () => setState(() => page = 7) : () => _play(f), icon: const Icon(Icons.play_arrow), label: Text(f == null ? 'Connect catalog' : 'Play now')), if (f != null) OutlinedButton.icon(onPressed: () => _toggle(f), icon: const Icon(Icons.add), label: const Text('My List'))])])))));
  Widget _grid(List<Film> items) => LayoutBuilder(builder: (context, box) { final cols = (box.maxWidth / 190).floor().clamp(2, 7); return GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: items.length, gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, childAspectRatio: .62, crossAxisSpacing: 16, mainAxisSpacing: 16), itemBuilder: (_, i) => _card(items[i])); });
  Widget _card(Film f) => InkWell(onTap: () => _details(f), borderRadius: BorderRadius.circular(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Stack(fit: StackFit.expand, children: [ClipRRect(borderRadius: BorderRadius.circular(14), child: f.poster.isEmpty ? Container(color: panel, child: const Icon(Icons.movie_outlined, size: 40, color: Colors.white24)) : Image.network(f.poster, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: panel, child: const Icon(Icons.broken_image_outlined))),), Positioned(top: 7, right: 7, child: Material(color: Colors.black54, shape: const CircleBorder(), child: IconButton(constraints: const BoxConstraints.tightFor(width: 38, height: 38), padding: EdgeInsets.zero, onPressed: () => _toggle(f), icon: Icon(watchlist.any((x) => x.id == f.id) ? Icons.bookmark : Icons.bookmark_border, size: 19))))])), const SizedBox(height: 8), Text(f.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)), Text([f.year, if (f.rating.isNotEmpty) '★ ${f.rating}', f.type].where((e) => e.isNotEmpty).join('  ·  '), maxLines: 1, style: const TextStyle(color: Colors.white54, fontSize: 12))]));
  Widget _library(String title, List<Film> list) => ListView(padding: const EdgeInsets.all(24), children: [Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)), const SizedBox(height: 18), if (list.isEmpty) _notice(title == 'My List' ? Icons.bookmark_border : Icons.history, 'Your library is empty', title == 'My List' ? 'Save titles from the catalog and they will appear here.' : 'Your playback history will appear here.', action: 'Browse', onPressed: () => setState(() => page = 0)) else _grid(list)]);
  Widget _search() => ListView(padding: const EdgeInsets.all(24), children: [const Text('Search', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)), const SizedBox(height: 16), TextField(onChanged: (v) async {
      setState(() { query = v; });
      if (movieboxBaseUrl.trim().isNotEmpty && v.trim().isNotEmpty) {
        try {
          final found = await moviebox.search(v.trim());
          if (mounted && query == v) setState(() => films = found);
        } catch (e) {
          if (mounted) setState(() => error = e.toString().replaceFirst('Exception: ', ''));
        }
      }
    }, decoration: InputDecoration(hintText: 'Search titles in your catalog', prefixIcon: const Icon(Icons.search), filled: true, fillColor: panel, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))), const SizedBox(height: 18), if (query.trim().isEmpty) _notice(Icons.manage_search, 'Search your catalog', 'Search results appear here as you type.', action: '', onPressed: () {}) else if (films.where((f) => f.title.toLowerCase().contains(query.toLowerCase()) || f.overview.toLowerCase().contains(query.toLowerCase())).isEmpty) _notice(Icons.search_off, 'No matches', 'Try another title or connect a catalog in Settings.', action: '', onPressed: () {}) else _grid(films.where((f) => f.title.toLowerCase().contains(query.toLowerCase()) || f.overview.toLowerCase().contains(query.toLowerCase())).toList())]);
  Widget _notice(IconData icon, String title, String body, {required String action, required VoidCallback onPressed}) => Container(margin: const EdgeInsets.only(top: 22), padding: const EdgeInsets.all(28), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(20)), child: Column(children: [Icon(icon, color: accent, size: 38), const SizedBox(height: 12), Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const SizedBox(height: 8), Text(body, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)), if (action.isNotEmpty) ...[const SizedBox(height: 16), OutlinedButton(onPressed: onPressed, child: Text(action))]]));
  Widget _settings() => ListView(padding: const EdgeInsets.all(24), children: [const Text('Settings', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)), const SizedBox(height: 8), const Text('Guest profile · preferences are stored on this device', style: TextStyle(color: Colors.white54)), const SizedBox(height: 24), const Text('MOVIEBOX API SERVER', style: TextStyle(color: Color(0xFFBDAAFF), letterSpacing: 1.4, fontWeight: FontWeight.bold)),
    const SizedBox(height: 10),
    TextFormField(initialValue: movieboxBaseUrl, keyboardType: TextInputType.url,
      decoration: InputDecoration(hintText: 'https://your-deployed-api.example', filled: true, fillColor: panel,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
      onChanged: (v) => movieboxBaseUrl = v),
    const SizedBox(height: 8),
    const Text('Enter your running FastAPI server URL, not the documentation/GitHub Pages URL.', style: TextStyle(color: Colors.white54)),
    const SizedBox(height: 10),
    Align(alignment: Alignment.centerLeft, child: FilledButton(onPressed: () async {
      final p = await SharedPreferences.getInstance();
      await p.setString('movieboxBaseUrl', movieboxBaseUrl.trim());
      moviebox = MovieboxCatalog(movieboxBaseUrl.trim());
      if (mounted) { setState(() => page = 0); _load(); }
    }, child: const Text('Save MovieBox API'))),
    const SizedBox(height: 28),
    const Text('LEGACY JSON CATALOG (OPTIONAL)', style: TextStyle(color: Color(0xFFBDAAFF), letterSpacing: 1.4, fontWeight: FontWeight.bold)), const SizedBox(height: 10), TextFormField(initialValue: endpoint, keyboardType: TextInputType.url, decoration: InputDecoration(hintText: 'https://your-authorized-service.example/catalog', filled: true, fillColor: panel, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)), onChanged: (v) => endpoint = v), const SizedBox(height: 10), Align(alignment: Alignment.centerLeft, child: FilledButton(onPressed: () async { final p = await SharedPreferences.getInstance(); await p.setString('endpoint', endpoint.trim()); if (mounted) { setState(() => page = 0); _load(); } }, child: const Text('Save and connect'))), const SizedBox(height: 28), const Text('PLAYBACK', style: TextStyle(color: Color(0xFFBDAAFF), letterSpacing: 1.4, fontWeight: FontWeight.bold)), SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Autoplay next episode'), subtitle: const Text('Available when a series provider supplies episode data.'), value: false, onChanged: null), const SizedBox(height: 18), const Text('PERSONAL DATA', style: TextStyle(color: Color(0xFFBDAAFF), letterSpacing: 1.4, fontWeight: FontWeight.bold)), OutlinedButton.icon(onPressed: () async { watchlist.clear(); history.clear(); await _save(); setState(() {}); }, icon: const Icon(Icons.delete_outline), label: const Text('Clear watchlist and history')), const SizedBox(height: 22), const Text('Connect only services and playback links you are authorized to use. Provider-specific features require a documented API.', style: TextStyle(color: Colors.white54))]);
  void _details(Film f) => showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: panel, builder: (ctx) => Padding(padding: const EdgeInsets.all(24), child: SafeArea(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(f.title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 25)), const SizedBox(height: 8), Text([f.year, if (f.rating.isNotEmpty) '★ ${f.rating}', ...f.genres].where((s) => s.isNotEmpty).join('  ·  '), style: const TextStyle(color: Colors.white60)), const SizedBox(height: 14), Text(f.overview.isEmpty ? 'No description provided by the catalog.' : f.overview), const SizedBox(height: 18), Wrap(spacing: 10, children: [FilledButton.icon(onPressed: () { Navigator.pop(ctx); _play(f); }, icon: const Icon(Icons.play_arrow), label: const Text('Play')), OutlinedButton.icon(onPressed: () { _toggle(f); Navigator.pop(ctx); }, icon: const Icon(Icons.bookmark_add_outlined), label: const Text('My List'))])]))));
}

class Player extends StatefulWidget { const Player({super.key, required this.film}); final Film film; @override State<Player> createState() => _PlayerState(); }
class _PlayerState extends State<Player> {
  late final VideoPlayerController controller;
  String? error;
  @override void initState() { super.initState(); controller = VideoPlayerController.networkUrl(Uri.parse(widget.film.stream))..initialize().then((_) { if (mounted) setState(() {}); controller.play(); }).catchError((e) { if (mounted) setState(() => error = 'This source could not be played. Check the authorized provider URL and format.'); }); }
  @override void dispose() { controller.dispose(); super.dispose(); }
  String time(Duration d) => '${d.inMinutes.remainder(60).toString().padLeft(2, '0')}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';
  @override Widget build(BuildContext context) => Scaffold(backgroundColor: Colors.black, appBar: AppBar(title: Text(widget.film.title), backgroundColor: Colors.black), body: Center(child: error != null ? Padding(padding: const EdgeInsets.all(24), child: Text(error!, textAlign: TextAlign.center)) : !controller.value.isInitialized ? const CircularProgressIndicator(color: accent) : AspectRatio(aspectRatio: controller.value.aspectRatio, child: Stack(alignment: Alignment.bottomCenter, children: [VideoPlayer(controller), Container(color: Colors.black54, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Column(mainAxisSize: MainAxisSize.min, children: [VideoProgressIndicator(controller, allowScrubbing: true, colors: const VideoProgressColors(playedColor: accent)), Row(children: [Text(time(controller.value.position)), IconButton(onPressed: () => setState(() => controller.value.isPlaying ? controller.pause() : controller.play()), icon: Icon(controller.value.isPlaying ? Icons.pause : Icons.play_arrow)), const Spacer(), Text(time(controller.value.duration))])]))]))));
}



), '');
    if (base.isEmpty) throw Exception('Set the deployed Moviebox API server URL in Settings.');
    return Uri.parse('$base$path').replace(queryParameters: query);
  }
  Future<dynamic> _get(String path, [Map<String, String>? query]) async {
    final r = await http.get(_uri(path, query), headers: {'Accept': 'application/json'}).timeout(const Duration(seconds: 25));
    if (r.statusCode < 200 || r.statusCode >= 300) throw Exception('MovieBox API returned HTTP ${r.statusCode}.');
    return jsonDecode(utf8.decode(r.bodyBytes));
  }
  List<dynamic> _items(dynamic d) {
    if (d is List) return d;
    if (d is Map) {
      if (d['items'] is List) return d['items'] as List;
      if (d['results'] is List) return d['results'] as List;
      if (d['sections'] is List) return (d['sections'] as List).whereType<Map>().expand((x) => x['items'] is List ? x['items'] as List : const <dynamic>[]).toList();
    }
    return const [];
  }
  Film _film(dynamic value, String type) {
    final j = Map<String, dynamic>.from(value as Map);
    final sid = '${j['subject_id'] ?? j['subjectId'] ?? j['id'] ?? ''}';
    final slug = '${j['slug'] ?? j['detailPath'] ?? ''}';
    final poster = '${j['poster_url'] ?? j['posterUrl'] ?? ''}';
    return Film(id: sid.isEmpty ? slug : sid, title: '${j['name'] ?? j['title'] ?? ''}',
      overview: '${j['description'] ?? j['overview'] ?? ''}', poster: poster,
      backdrop: '${j['backdrop_url'] ?? poster}', year: '${j['year'] ?? ''}',
      rating: '${j['rating'] ?? ''}', type: type, slug: slug, subjectId: sid);
  }
  Future<List<Film>> load(String section) async {
    final d = await _get(section == 'home' ? '/home/all' : '/$section');
    final type = section == 'tv-series' ? 'TV Show' : section == 'animation' ? 'Anime' : 'Movie';
    return _items(d).whereType<Map>().map((x) => _film(x, type)).where((x) => x.title.isNotEmpty).toList();
  }
  Future<List<Film>> search(String q) async {
    final d = await _get('/search', {'q': q});
    return _items(d).whereType<Map>().map((x) => _film(x, 'Movie')).where((x) => x.title.isNotEmpty).toList();
  }
  Future<Map<String, dynamic>> streams(String sid, String slug) async {
    final d = await _get('/api/stream/${Uri.encodeComponent(sid)}', {'detail_path': slug});
    return Map<String, dynamic>.from(d as Map);
  }
}

class Shell extends StatefulWidget { const Shell({super.key}); @override State<Shell> createState() => _ShellState(); }
class _ShellState extends State<Shell> {
  int page = 0;
  bool busy = false;
  String error = '', endpoint = '', query = '';
  List<Film> films = [], watchlist = [], history = [];
  final catalog = Catalog();
  final titles = ['Home', 'Movies', 'TV Shows', 'Anime', 'Search', 'My List', 'History', 'Settings'];
  @override void initState() { super.initState(); _restore(); }
  Future<void> _restore() async {
    final p = await SharedPreferences.getInstance();
    endpoint = p.getString('endpoint') ?? '';
    watchlist = _decode(p.getString('watchlist'));
    history = _decode(p.getString('history'));
    if (mounted) { setState(() {}); if (endpoint.isNotEmpty) _load(); }
  }
  List<Film> _decode(String? raw) { if (raw == null) return []; try { return (jsonDecode(raw) as List).map((e) => Film.fromJson(Map<String, dynamic>.from(e))).toList(); } catch (_) { return []; } }
  Future<void> _save() async { final p = await SharedPreferences.getInstance(); await p.setString('watchlist', jsonEncode(watchlist.map((e) => e.toJson()).toList())); await p.setString('history', jsonEncode(history.map((e) => e.toJson()).toList())); }
  Future<void> _load() async {
    setState(() { busy = true; error = ''; });
    try { final result = await catalog.load(endpoint); if (mounted) setState(() => films = result); }
    catch (e) { if (mounted) setState(() => error = e.toString().replaceFirst('Exception: ', '')); }
    finally { if (mounted) setState(() => busy = false); }
  }
  void _toggle(Film f) { setState(() { watchlist.any((e) => e.id == f.id) ? watchlist.removeWhere((e) => e.id == f.id) : watchlist.insert(0, f); }); _save(); }
  Future<void> _play(Film f) async {
    if (f.stream.isEmpty) { _snack('This title has no authorized playback URL in the catalog.'); return; }
    history.removeWhere((e) => e.id == f.id); history.insert(0, f); await _save();
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => Player(film: f)));
  }
  void _snack(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s), behavior: SnackBarBehavior.floating));
  @override Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 860;
    final body = _content();
    return Scaffold(
      body: Row(children: [if (wide) NavigationRail(backgroundColor: ink, extended: MediaQuery.sizeOf(context).width > 1120, selectedIndex: page, onDestinationSelected: (v) => setState(() => page = v), labelType: MediaQuery.sizeOf(context).width > 1120 ? null : NavigationRailLabelType.all, leading: const Padding(padding: EdgeInsets.symmetric(vertical: 28), child: Icon(Icons.play_circle_fill, color: accent, size: 34)), destinations: [Icons.home_outlined, Icons.movie_outlined, Icons.live_tv_outlined, Icons.animation_outlined, Icons.search, Icons.bookmark_border, Icons.history, Icons.settings_outlined].asMap().entries.map((e) => NavigationRailDestination(icon: Icon(e.value), label: Text(titles[e.key]))).toList()), Expanded(child: Column(children: [if (!wide) _topBar(), Expanded(child: body)]))]),
      bottomNavigationBar: wide ? null : NavigationBar(backgroundColor: panel, selectedIndex: page > 4 ? 4 : page, onDestinationSelected: (v) { if (v == 4) { showModalBottomSheet(context: context, backgroundColor: panel, builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [for (final entry in <int, String>{2: 'TV Shows', 3: 'Anime', 6: 'History', 7: 'Settings'}.entries) ListTile(title: Text(entry.value), onTap: () { Navigator.pop(ctx); setState(() => page = entry.key); })]))); } else { setState(() => page = v == 1 ? 1 : v == 2 ? 4 : v == 3 ? 5 : 0); } }, destinations: const [NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'), NavigationDestination(icon: Icon(Icons.movie_outlined), label: 'Movies'), NavigationDestination(icon: Icon(Icons.search), label: 'Search'), NavigationDestination(icon: Icon(Icons.bookmark_border), label: 'My List'), NavigationDestination(icon: Icon(Icons.menu), label: 'More')]),
    );
  }
  Widget _topBar() => SafeArea(bottom: false, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12), child: Row(children: [const Icon(Icons.play_circle_fill, color: accent), const SizedBox(width: 8), const Text('SKY MOVIE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5)), const Spacer(), IconButton(onPressed: () => setState(() => page = 4), icon: const Icon(Icons.search))])));
  Widget _content() {
    if (page == 7) return _settings();
    if (page == 5) return _library('My List', watchlist);
    if (page == 6) return _library('Watch History', history);
    if (page == 4) return _search();
    List<Film> shown = films;
    if (page == 1) shown = films.where((f) => f.type.toLowerCase() == 'movie').toList();
    if (page == 2) shown = films.where((f) => f.type.toLowerCase().contains('tv') || f.type.toLowerCase().contains('series')).toList();
    if (page == 3) shown = films.where((f) => f.type.toLowerCase() == 'anime' || f.genres.any((g) => g.toLowerCase() == 'anime')).toList();
    return RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(24, 20, 24, 40), children: [
      if (page == 0) _hero(shown.isNotEmpty ? shown.first : null),
      Padding(padding: const EdgeInsets.only(top: 24, bottom: 14), child: Text(page == 0 ? 'Explore your next favorite' : titles[page], style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800))),
      if (busy) const LinearProgressIndicator(color: accent),
      if (error.isNotEmpty) _notice(Icons.cloud_off_outlined, 'Catalog unavailable', error, action: 'Retry', onPressed: _load)
      else if (shown.isEmpty && !busy) _notice(Icons.local_movies_outlined, endpoint.isEmpty ? 'Connect a catalog' : 'Nothing here yet', endpoint.isEmpty ? 'Add an authorized catalog endpoint in Settings to load real titles.' : 'Your catalog returned no titles for this section.', action: 'Settings', onPressed: () => setState(() => page = 7))
      else _grid(shown),
    ]));
  }
  Widget _hero(Film? f) => Container(height: 300, decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), color: panel, image: f != null && f.backdrop.isNotEmpty ? DecorationImage(image: NetworkImage(f.backdrop), fit: BoxFit.cover, onError: (_, __) {}) : null), child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: const LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [Colors.transparent, Color(0xEE090B10), Color(0xFF090B10)])), padding: const EdgeInsets.all(28), child: Align(alignment: Alignment.centerLeft, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 490), child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('YOUR CINEMA, YOUR WAY', style: TextStyle(color: Color(0xFFBDAAFF), letterSpacing: 2, fontWeight: FontWeight.bold)), const SizedBox(height: 14), Text(f?.title ?? 'A world of stories awaits', style: const TextStyle(fontSize: 34, height: 1.05, fontWeight: FontWeight.w900)), const SizedBox(height: 12), Text(f?.overview ?? 'Connect your authorized catalog to discover movies and series in one place.', maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70)), const SizedBox(height: 18), Wrap(spacing: 10, children: [FilledButton.icon(onPressed: f == null ? () => setState(() => page = 7) : () => _play(f), icon: const Icon(Icons.play_arrow), label: Text(f == null ? 'Connect catalog' : 'Play now')), if (f != null) OutlinedButton.icon(onPressed: () => _toggle(f), icon: const Icon(Icons.add), label: const Text('My List'))])])))));
  Widget _grid(List<Film> items) => LayoutBuilder(builder: (context, box) { final cols = (box.maxWidth / 190).floor().clamp(2, 7); return GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: items.length, gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, childAspectRatio: .62, crossAxisSpacing: 16, mainAxisSpacing: 16), itemBuilder: (_, i) => _card(items[i])); });
  Widget _card(Film f) => InkWell(onTap: () => _details(f), borderRadius: BorderRadius.circular(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Stack(fit: StackFit.expand, children: [ClipRRect(borderRadius: BorderRadius.circular(14), child: f.poster.isEmpty ? Container(color: panel, child: const Icon(Icons.movie_outlined, size: 40, color: Colors.white24)) : Image.network(f.poster, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: panel, child: const Icon(Icons.broken_image_outlined))),), Positioned(top: 7, right: 7, child: Material(color: Colors.black54, shape: const CircleBorder(), child: IconButton(constraints: const BoxConstraints.tightFor(width: 38, height: 38), padding: EdgeInsets.zero, onPressed: () => _toggle(f), icon: Icon(watchlist.any((x) => x.id == f.id) ? Icons.bookmark : Icons.bookmark_border, size: 19))))])), const SizedBox(height: 8), Text(f.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)), Text([f.year, if (f.rating.isNotEmpty) '★ ${f.rating}', f.type].where((e) => e.isNotEmpty).join('  ·  '), maxLines: 1, style: const TextStyle(color: Colors.white54, fontSize: 12))]));
  Widget _library(String title, List<Film> list) => ListView(padding: const EdgeInsets.all(24), children: [Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)), const SizedBox(height: 18), if (list.isEmpty) _notice(title == 'My List' ? Icons.bookmark_border : Icons.history, 'Your library is empty', title == 'My List' ? 'Save titles from the catalog and they will appear here.' : 'Your playback history will appear here.', action: 'Browse', onPressed: () => setState(() => page = 0)) else _grid(list)]);
  Widget _search() => ListView(padding: const EdgeInsets.all(24), children: [const Text('Search', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)), const SizedBox(height: 16), TextField(onChanged: (v) => setState(() => query = v), decoration: InputDecoration(hintText: 'Search titles in your catalog', prefixIcon: const Icon(Icons.search), filled: true, fillColor: panel, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))), const SizedBox(height: 18), if (query.trim().isEmpty) _notice(Icons.manage_search, 'Search your catalog', 'Search results appear here as you type.', action: '', onPressed: () {}) else if (films.where((f) => f.title.toLowerCase().contains(query.toLowerCase()) || f.overview.toLowerCase().contains(query.toLowerCase())).isEmpty) _notice(Icons.search_off, 'No matches', 'Try another title or connect a catalog in Settings.', action: '', onPressed: () {}) else _grid(films.where((f) => f.title.toLowerCase().contains(query.toLowerCase()) || f.overview.toLowerCase().contains(query.toLowerCase())).toList())]);
  Widget _notice(IconData icon, String title, String body, {required String action, required VoidCallback onPressed}) => Container(margin: const EdgeInsets.only(top: 22), padding: const EdgeInsets.all(28), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(20)), child: Column(children: [Icon(icon, color: accent, size: 38), const SizedBox(height: 12), Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const SizedBox(height: 8), Text(body, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)), if (action.isNotEmpty) ...[const SizedBox(height: 16), OutlinedButton(onPressed: onPressed, child: Text(action))]]));
  Widget _settings() => ListView(padding: const EdgeInsets.all(24), children: [const Text('Settings', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)), const SizedBox(height: 8), const Text('Guest profile · preferences are stored on this device', style: TextStyle(color: Colors.white54)), const SizedBox(height: 24), const Text('CATALOG CONNECTION', style: TextStyle(color: Color(0xFFBDAAFF), letterSpacing: 1.4, fontWeight: FontWeight.bold)), const SizedBox(height: 10), TextFormField(initialValue: endpoint, keyboardType: TextInputType.url, decoration: InputDecoration(hintText: 'https://your-authorized-service.example/catalog', filled: true, fillColor: panel, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)), onChanged: (v) => endpoint = v), const SizedBox(height: 10), Align(alignment: Alignment.centerLeft, child: FilledButton(onPressed: () async { final p = await SharedPreferences.getInstance(); await p.setString('endpoint', endpoint.trim()); if (mounted) { setState(() => page = 0); _load(); } }, child: const Text('Save and connect'))), const SizedBox(height: 28), const Text('PLAYBACK', style: TextStyle(color: Color(0xFFBDAAFF), letterSpacing: 1.4, fontWeight: FontWeight.bold)), SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Autoplay next episode'), subtitle: const Text('Available when a series provider supplies episode data.'), value: false, onChanged: null), const SizedBox(height: 18), const Text('PERSONAL DATA', style: TextStyle(color: Color(0xFFBDAAFF), letterSpacing: 1.4, fontWeight: FontWeight.bold)), OutlinedButton.icon(onPressed: () async { watchlist.clear(); history.clear(); await _save(); setState(() {}); }, icon: const Icon(Icons.delete_outline), label: const Text('Clear watchlist and history')), const SizedBox(height: 22), const Text('Connect only services and playback links you are authorized to use. Provider-specific features require a documented API.', style: TextStyle(color: Colors.white54))]);
  void _details(Film f) => showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: panel, builder: (ctx) => Padding(padding: const EdgeInsets.all(24), child: SafeArea(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(f.title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 25)), const SizedBox(height: 8), Text([f.year, if (f.rating.isNotEmpty) '★ ${f.rating}', ...f.genres].where((s) => s.isNotEmpty).join('  ·  '), style: const TextStyle(color: Colors.white60)), const SizedBox(height: 14), Text(f.overview.isEmpty ? 'No description provided by the catalog.' : f.overview), const SizedBox(height: 18), Wrap(spacing: 10, children: [FilledButton.icon(onPressed: () { Navigator.pop(ctx); _play(f); }, icon: const Icon(Icons.play_arrow), label: const Text('Play')), OutlinedButton.icon(onPressed: () { _toggle(f); Navigator.pop(ctx); }, icon: const Icon(Icons.bookmark_add_outlined), label: const Text('My List'))])]))));
}

class Player extends StatefulWidget { const Player({super.key, required this.film}); final Film film; @override State<Player> createState() => _PlayerState(); }
class _PlayerState extends State<Player> {
  late final VideoPlayerController controller;
  String? error;
  @override void initState() { super.initState(); controller = VideoPlayerController.networkUrl(Uri.parse(widget.film.stream))..initialize().then((_) { if (mounted) setState(() {}); controller.play(); }).catchError((e) { if (mounted) setState(() => error = 'This source could not be played. Check the authorized provider URL and format.'); }); }
  @override void dispose() { controller.dispose(); super.dispose(); }
  String time(Duration d) => '${d.inMinutes.remainder(60).toString().padLeft(2, '0')}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';
  @override Widget build(BuildContext context) => Scaffold(backgroundColor: Colors.black, appBar: AppBar(title: Text(widget.film.title), backgroundColor: Colors.black), body: Center(child: error != null ? Padding(padding: const EdgeInsets.all(24), child: Text(error!, textAlign: TextAlign.center)) : !controller.value.isInitialized ? const CircularProgressIndicator(color: accent) : AspectRatio(aspectRatio: controller.value.aspectRatio, child: Stack(alignment: Alignment.bottomCenter, children: [VideoPlayer(controller), Container(color: Colors.black54, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Column(mainAxisSize: MainAxisSize.min, children: [VideoProgressIndicator(controller, allowScrubbing: true, colors: const VideoProgressColors(playedColor: accent)), Row(children: [Text(time(controller.value.position)), IconButton(onPressed: () => setState(() => controller.value.isPlaying ? controller.pause() : controller.play()), icon: Icon(controller.value.isPlaying ? Icons.pause : Icons.play_arrow)), const Spacer(), Text(time(controller.value.duration))])]))]))));
}



