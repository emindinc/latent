import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'engage/notifier.dart';
import 'engage/srs.dart';
import 'models.dart';
import 'theme.dart';

/// Uygulamanın tek durum kaynağı: veri, kayıtlılar, okunanlar, ayarlar.
class AppState extends ChangeNotifier {
  AppState(this._prefs);
  final SharedPreferences _prefs;

  NewsFeed? news;
  PapersFeed? papers;
  bool loading = false;
  String? error;
  DateTime? lastSync;

  /// Bu oturumdan önceki son açılış (\"son ziyaretinden beri\" için)
  DateTime? previousVisit;

  final Set<String> _read = {};
  final Set<String> _visitedMethods = {};
  final Map<String, String> _visitDates = {};
  late final Srs srs = Srs(_prefs);
  final Map<String, Map<String, dynamic>> _savedNews = {};
  final Map<String, Map<String, dynamic>> _savedPapers = {};

  ThemeKind themeKind = ThemeKind.night;
  double textScale = 1.0;

  static const _kRead = 'read_ids';
  static const _kSavedNews = 'saved_news';
  static const _kSavedPapers = 'saved_papers';
  static const _kTheme = 'theme';
  static const _kScale = 'text_scale';
  static const _kLastOpen = 'last_open';
  static const _kLastSync = 'last_sync';

  Future<void> init() async {
    themeKind = ThemeKind.values[(_prefs.getInt(_kTheme) ?? 0).clamp(0, ThemeKind.values.length - 1)];
    textScale = _prefs.getDouble(_kScale) ?? 1.0;
    _read.addAll(_prefs.getStringList(_kRead) ?? const []);
    _visitedMethods.addAll(_prefs.getStringList('visited_methods') ?? const []);
    try {
      _visitDates.addAll(Map<String, String>.from(jsonDecode(_prefs.getString('visit_dates') ?? '{}') as Map));
    } catch (_) {}
    srs.load();
    _savedNews.addAll(_decodeMap(_prefs.getString(_kSavedNews)));
    _savedPapers.addAll(_decodeMap(_prefs.getString(_kSavedPapers)));

    final lastOpen = _prefs.getString(_kLastOpen);
    previousVisit = lastOpen == null ? null : DateTime.tryParse(lastOpen);
    // 30 dakikadan kısa aralıklar aynı "ziyaret" sayılır
    final now = DateTime.now();
    if (previousVisit == null || now.difference(previousVisit!).inMinutes > 30) {
      _prefs.setString(_kLastOpen, now.toIso8601String());
    }
    final ls = _prefs.getString(_kLastSync);
    lastSync = ls == null ? null : DateTime.tryParse(ls);

    news = await _loadLocal('news.json', NewsFeed.fromJson);
    papers = await _loadLocal('papers.json', PapersFeed.fromJson);
    notifyListeners();
    unawaited(refresh());
  }

  Map<String, Map<String, dynamic>> _decodeMap(String? s) {
    if (s == null) return {};
    try {
      final m = jsonDecode(s) as Map<String, dynamic>;
      return m.map((k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)));
    } catch (_) {
      return {};
    }
  }

  Future<T?> _loadLocal<T>(String file, T Function(Map<String, dynamic>) parse) async {
    final cached = _prefs.getString('cache_$file');
    try {
      if (cached != null) return parse(jsonDecode(cached) as Map<String, dynamic>);
    } catch (_) {}
    try {
      final s = await rootBundle.loadString('assets/data/$file');
      return parse(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> refresh() async {
    if (!AppConfig.isConfigured) {
      error = 'Veri kaynağı ayarlanmadı (lib/config.dart). Örnek veri gösteriliyor.';
      notifyListeners();
      return;
    }
    if (loading) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final results = await Future.wait([_fetch('news.json'), _fetch('papers.json')]);
      final n = NewsFeed.fromJson(jsonDecode(results[0]) as Map<String, dynamic>);
      final p = PapersFeed.fromJson(jsonDecode(results[1]) as Map<String, dynamic>);
      news = n;
      papers = p;
      _prefs.setString('cache_news.json', results[0]);
      _prefs.setString('cache_papers.json', results[1]);
      lastSync = DateTime.now();
      _prefs.setString(_kLastSync, lastSync!.toIso8601String());
    } catch (e) {
      error = 'Güncellenemedi — çevrimdışı mısın? Kayıtlı veri gösteriliyor.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<String> _fetch(String file) async {
    final uri = Uri.parse('${AppConfig.dataUrl(file)}?t=${DateTime.now().millisecondsSinceEpoch ~/ 300000}');
    final r = await http.get(uri).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    return utf8.decode(r.bodyBytes);
  }

  // ------------------------------------------------------------------ okundu
  bool isRead(String id) => _read.contains(id);

  void markRead(String id) {
    if (_read.add(id)) {
      final list = _read.toList();
      if (list.length > 800) list.removeRange(0, list.length - 800);
      _prefs.setStringList(_kRead, list);
      notifyListeners();
    }
  }

  int newSinceLastVisit() {
    final pv = previousVisit;
    final items = news?.items ?? const <NewsItem>[];
    if (pv == null) return items.where((i) => DateTime.now().difference(i.published).inHours < 24).length;
    return items.where((i) => i.published.isAfter(pv)).length;
  }

  // ------------------------------------------------------------------ metotlar
  bool isMethodVisited(String id) => _visitedMethods.contains(id);
  int get visitedMethodCount => _visitedMethods.length;

  Set<String> get visitedMethods => _visitedMethods;

  void markMethodVisited(String id) {
    if (_visitedMethods.add(id)) {
      _visitDates[id] = DateTime.now().toIso8601String();
      _prefs.setStringList('visited_methods', _visitedMethods.toList());
      _prefs.setString('visit_dates', jsonEncode(_visitDates));
      notifyListeners();
    }
  }

  /// Son 7 günde keşfedilen metot id'leri (yeniden eskiye).
  List<String> get exploredThisWeek {
    final since = DateTime.now().subtract(const Duration(days: 7));
    final l = _visitDates.entries
        .where((e) => (DateTime.tryParse(e.value) ?? DateTime(2000)).isAfter(since))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return l.map((e) => e.key).toList();
  }

  // ------------------------------------------------------------------ günün terimleri
  List<ReviewCard> get todayTerms => srs.todayCards(_visitedMethods);
  Set<String> get termsDoneToday => srs.doneToday;

  void collectTerms(List<Term> terms, String src) => srs.collect(terms, src);

  void answerTerm(String key, bool knew) {
    srs.answer(key, knew);
    notifyListeners();
  }

  // ------------------------------------------------------------------ bildirimler
  bool get notifMorning => _prefs.getBool(kNotifMorning) ?? false;
  bool get notifEvening => _prefs.getBool(kNotifEvening) ?? false;
  bool get notifAsked => _prefs.getBool(kNotifAsked) ?? false;

  /// Değişikliği uygular; izin reddedilirse false döner.
  Future<bool> setNotif({bool? morning, bool? evening}) async {
    _prefs.setBool(kNotifAsked, true);
    final turningOn = (morning ?? false) || (evening ?? false);
    if (turningOn && !await Notifier.requestPermission()) {
      notifyListeners();
      return false;
    }
    if (morning != null) await _prefs.setBool(kNotifMorning, morning);
    if (evening != null) await _prefs.setBool(kNotifEvening, evening);
    try {
      await Notifier.sync(notifMorning || notifEvening);
    } catch (_) {}
    notifyListeners();
    return true;
  }

  void dismissNotifPrompt() {
    _prefs.setBool(kNotifAsked, true);
    notifyListeners();
  }

  // ------------------------------------------------------------------ kayıtlılar
  bool isSavedNews(String id) => _savedNews.containsKey(id);
  bool isSavedPaper(String id) => _savedPapers.containsKey(id);

  List<NewsItem> get savedNews => _savedNews.values.map(NewsItem.fromJson).toList()
    ..sort((a, b) => b.published.compareTo(a.published));
  List<Paper> get savedPapers => _savedPapers.values.map(Paper.fromJson).toList()
    ..sort((a, b) => b.published.compareTo(a.published));

  bool toggleSaveNews(NewsItem n) {
    final saved = !_savedNews.containsKey(n.id);
    saved ? _savedNews[n.id] = n.raw : _savedNews.remove(n.id);
    _prefs.setString(_kSavedNews, jsonEncode(_savedNews));
    notifyListeners();
    return saved;
  }

  bool toggleSavePaper(Paper p) {
    final saved = !_savedPapers.containsKey(p.id);
    saved ? _savedPapers[p.id] = p.raw : _savedPapers.remove(p.id);
    _prefs.setString(_kSavedPapers, jsonEncode(_savedPapers));
    notifyListeners();
    return saved;
  }

  // ------------------------------------------------------------------ ayarlar
  void setTheme(ThemeKind k) {
    themeKind = k;
    _prefs.setInt(_kTheme, k.index);
    notifyListeners();
  }

  void setTextScale(double v) {
    textScale = v;
    _prefs.setDouble(_kScale, v);
    notifyListeners();
  }
}

/// Widget ağacına AppState'i taşıyan basit sağlayıcı.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
