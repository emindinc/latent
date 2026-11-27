import 'package:flutter_test/flutter_test.dart';
import 'package:latent/engage/knowledge_map.dart';
import 'package:latent/engage/srs.dart';
import 'package:latent/methods/methods_data.dart';
import 'package:latent/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('harita: tüm metotlar alan içinde ve üst üste binmiyor', () {
    final l = MapLayout.instance;
    expect(l.pos.length, methods.length);
    final pts = l.pos.values.toList();
    var minD = 1.0;
    for (var i = 0; i < pts.length; i++) {
      expect(pts[i].dx, inInclusiveRange(0.0, 1.0));
      expect(pts[i].dy, inInclusiveRange(0.0, 1.0));
      for (var j = i + 1; j < pts.length; j++) {
        final d = (pts[i] - pts[j]).distance;
        if (d < minD) minD = d;
      }
    }
    expect(minD, greaterThan(0.06));
  });

  test('harita: ilişkili metot id leri geçerli', () {
    for (final m in methods) {
      for (final r in m.related) {
        expect(methodById(r), isNotNull, reason: '${m.id} -> $r');
      }
    }
  });

  test('srs: günde 3 kart, okunan terimler öncelikli, cevaplar kutuyu günceller', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = Srs(prefs)..load();
    s.collect([const Term('backbone', 'omurga ağ tanımı', 'omurga ağ')], 'news');
    final today = s.todayCards({});
    expect(today.length, 3);
    expect(today.first.term, 'backbone');
    // aynı gün tekrar çağrılınca aynı kartlar
    expect(s.todayCards({}).map((c) => c.key), today.map((c) => c.key));
    s.answer(today[0].key, true);
    s.answer(today[1].key, false);
    expect(s.doneToday.length, 2);
    final again = Srs(prefs)..load();
    final c0 = again.todayCards({}).firstWhere((c) => c.key == today[0].key);
    expect(c0.box, 1);
  });

  test('methodsInText: genel kelimelerde yanlış eşleşme yok', () {
    expect(methodsInText('New YOLO release beats DETR on COCO').map((m) => m.id), containsAll(['yolo', 'detr']));
    expect(methodsInText('Company adds new filter and attention to detail'), isEmpty);
  });
}
