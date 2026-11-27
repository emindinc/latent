import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../methods/methods_data.dart';
import '../models.dart';

/// "Günün 3 terimi" için Leitner usulü aralıklı tekrar.
///
/// Kutu 0..5 → bir sonraki tekrar 1, 2, 4, 8, 16, 32 gün sonra.
/// Kutu -1 → henüz hiç gösterilmemiş (havuzda bekliyor).
/// Havuz: okuduğun haber/makalelerdeki terimler (öncelikli) + keşfettiğin metotlar + temel metotlar.
class Srs {
  Srs(this._prefs);
  final SharedPreferences _prefs;

  static const intervals = [1, 2, 4, 8, 16, 32];
  static const perDay = 3;
  static const _kCards = 'srs_cards';
  static const _kDay = 'srs_day';
  static const _kToday = 'srs_today';
  static const _kDone = 'srs_done';

  final Map<String, Map<String, dynamic>> _cards = {};

  void load() {
    final s = _prefs.getString(_kCards);
    if (s == null) return;
    try {
      final m = jsonDecode(s) as Map<String, dynamic>;
      _cards.addAll(m.map((k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map))));
    } catch (_) {}
  }

  void _save() => _prefs.setString(_kCards, jsonEncode(_cards));

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static String get today => _day(DateTime.now());
  static String _plus(int days) => _day(DateTime.now().add(Duration(days: days)));

  static String keyOf(String term) => term.toLowerCase().trim();

  /// Okunan içerikteki terimleri havuza ekler.
  void collect(List<Term> terms, String src) {
    var changed = false;
    for (final t in terms) {
      final k = keyOf(t.term);
      if (k.length < 2 || _cards.containsKey(k)) continue;
      _cards[k] = {
        'term': t.term,
        'tr': t.tr,
        'def': t.def,
        'src': src,
        'box': -1,
        'added': DateTime.now().millisecondsSinceEpoch,
      };
      changed = true;
    }
    if (changed) _save();
  }

  void _addMethodTerms(Method m) {
    for (final t in m.terms) {
      final k = keyOf(t.term);
      _cards.putIfAbsent(
          k,
          () => {
                'term': t.term,
                'tr': t.tr,
                'def': t.def,
                'src': 'method:${m.id}',
                'box': -1,
                'added': 0,
              });
    }
  }

  /// Bugünün kartları (gün içinde sabit kalır).
  List<ReviewCard> todayCards(Set<String> visitedMethods) {
    if (_prefs.getString(_kDay) == today) {
      final keys = _prefs.getStringList(_kToday) ?? const [];
      return keys.where(_cards.containsKey).map((k) => ReviewCard(k, _cards[k]!)).toList();
    }

    final picked = <String>[];
    // 1) vadesi gelen tekrarlar — en zayıf kutudan başla
    final due = _cards.entries
        .where((e) => (e.value['box'] as int) >= 0 && (e.value['due'] as String? ?? '') .compareTo(today) <= 0)
        .toList()
      ..sort((a, b) {
        final c = (a.value['box'] as int).compareTo(b.value['box'] as int);
        return c != 0 ? c : (a.value['due'] as String).compareTo(b.value['due'] as String);
      });
    picked.addAll(due.take(perDay).map((e) => e.key));

    // 2) yeni terimler: önce okuduklarından (en yeni), sonra keşfettiğin metotlardan, sonra temellerden
    if (picked.length < perDay) {
      for (final id in visitedMethods) {
        final m = methodById(id);
        if (m != null) _addMethodTerms(m);
      }
      List<String> fresh() => (_cards.entries.where((e) => e.value['box'] == -1 && !picked.contains(e.key)).toList()
            ..sort((a, b) => (b.value['added'] as int).compareTo(a.value['added'] as int)))
          .map((e) => e.key)
          .toList();
      var pool = fresh();
      if (pool.length < perDay - picked.length) {
        for (final lvl in ['Temel', 'Orta', 'İleri']) {
          for (final m in methods.where((m) => m.level == lvl)) {
            _addMethodTerms(m);
          }
          pool = fresh();
          if (pool.length >= perDay - picked.length) break;
        }
      }
      picked.addAll(pool.take(perDay - picked.length));
    }

    _save();
    _prefs.setString(_kDay, today);
    _prefs.setStringList(_kToday, picked);
    _prefs.setStringList(_kDone, const []);
    return picked.map((k) => ReviewCard(k, _cards[k]!)).toList();
  }

  Set<String> get doneToday =>
      _prefs.getString(_kDay) == today ? (_prefs.getStringList(_kDone) ?? const []).toSet() : <String>{};

  void answer(String key, bool knew) {
    final c = _cards[key];
    if (c == null) return;
    final box = c['box'] as int;
    final nb = knew ? (box < 0 ? 1 : (box + 1).clamp(0, intervals.length - 1)) : 0;
    c['box'] = nb;
    c['due'] = _plus(intervals[nb]);
    c['seen'] = (c['seen'] as int? ?? 0) + 1;
    _save();
    final done = doneToday..add(key);
    _prefs.setStringList(_kDone, done.toList());
  }

  /// Uzun süreli hafızaya yerleşmiş (kutu ≥ 3) terimler.
  List<ReviewCard> get settled =>
      _cards.entries.where((e) => (e.value['box'] as int) >= 3).map((e) => ReviewCard(e.key, e.value)).toList();
}

class ReviewCard {
  ReviewCard(this.key, Map<String, dynamic> m)
      : term = m['term'] as String,
        tr = (m['tr'] as String?) ?? '',
        def = m['def'] as String,
        src = (m['src'] as String?) ?? '',
        box = m['box'] as int;
  final String key;
  final String term;
  final String tr;
  final String def;
  final String src;
  final int box;

  Term get asTerm => Term(term, def, tr);

  /// Kartın nereden geldiğini anlatan kısa not.
  String get origin {
    if (src.startsWith('method:')) {
      final m = methodById(src.substring(7));
      return m == null ? 'Metotlardan' : '${m.name} metodundan';
    }
    if (src.startsWith('paper')) return 'Okuduğun bir makaleden';
    if (src.startsWith('news')) return 'Okuduğun bir haberden';
    return '';
  }

  bool get isNew => box < 0;
}
