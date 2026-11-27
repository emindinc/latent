import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../config.dart';

/// Sabah / akşam brif bildirimi.
///
/// Android WorkManager saatte bir arka planda uyanır; uygun zaman dilimindeyse ve
/// o dilimde yeni bir brif üretildiyse tek cümlelik "hook"u bildirim olarak gösterir.
/// Sayı/istatistik yok — sadece merak uyandıran bir cümle.
const _task = 'latent-brief-check';
const kNotifMorning = 'notif_morning';
const kNotifEvening = 'notif_evening';
const kNotifAsked = 'notif_asked';

final _fln = FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, input) async {
    try {
      await checkAndNotify();
    } catch (_) {}
    return true;
  });
}

class Notifier {
  static Future<void> init() async {
    await _fln.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    await Workmanager().initialize(callbackDispatcher);
  }

  static Future<bool> requestPermission() async {
    final android = _fln.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? true;
  }

  /// Herhangi bir bildirim açıksa periyodik kontrolü kaydeder, değilse iptal eder.
  static Future<void> sync(bool anyEnabled) async {
    if (!anyEnabled) {
      await Workmanager().cancelByUniqueName(_task);
      return;
    }
    await Workmanager().registerPeriodicTask(
      _task,
      _task,
      frequency: const Duration(hours: 1),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  }
}

/// [force] true ise saat/tekrar kontrolü yapmadan son brifi gösterir (test için).
Future<bool> checkAndNotify({bool force = false}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final morning = prefs.getBool(kNotifMorning) ?? false;
  final evening = prefs.getBool(kNotifEvening) ?? false;
  final now = DateTime.now();

  String? slot;
  DateTime? slotStart;
  if (morning && now.hour >= 7 && now.hour < 11) {
    slot = 'm';
    slotStart = DateTime(now.year, now.month, now.day, 6);
  } else if (evening && now.hour >= 19 && now.hour < 23) {
    slot = 'e';
    slotStart = DateTime(now.year, now.month, now.day, 18);
  }
  if (slot == null && !force) return false;

  final key = '${now.year}-${now.month}-${now.day}-$slot';
  if (!force && prefs.getString('notif_last') == key) return false;
  if (!AppConfig.isConfigured) return false;

  final r = await http.get(Uri.parse(AppConfig.dataUrl('news.json'))).timeout(const Duration(seconds: 25));
  if (r.statusCode != 200) return false;
  final body = utf8.decode(r.bodyBytes);
  final m = jsonDecode(body) as Map<String, dynamic>;
  final brief = m['brief'];
  if (brief is! Map || (brief['hook'] ?? '').toString().isEmpty) return false;
  final hook = brief['hook'].toString();
  final gen = DateTime.tryParse(brief['generated_at']?.toString() ?? '')?.toLocal();
  // Bu dilimde üretilmiş taze bir brif yoksa bekle (bir sonraki saatlik kontrolde tekrar bakar)
  if (!force && (gen == null || gen.isBefore(slotStart!))) return false;

  // Uygulama açılınca anında taze veri görünsün
  await prefs.setString('cache_news.json', body);

  await _fln.initialize(
    settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
  );
  await _fln.show(
    id: 1,
    title: slot == 'e' ? 'Akşam brifi' : 'Günaydın',
    body: hook,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        'brief',
        'Günlük brif',
        channelDescription: 'Sabah ve akşam tek cümlelik teknoloji brifi',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        styleInformation: BigTextStyleInformation(hook),
      ),
    ),
  );
  if (!force) await prefs.setString('notif_last', key);
  return true;
}
