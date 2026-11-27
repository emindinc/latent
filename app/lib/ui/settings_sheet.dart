import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../config.dart';
import '../engage/notifier.dart' show checkAndNotify;
import '../theme.dart';
import 'common.dart';

void showSettingsSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _Settings(),
  );
}

class _Settings extends StatelessWidget {
  const _Settings();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.pal;
    final gen = app.news?.generatedAt;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Görünüm', style: display(20, p.text)),
          const SizedBox(height: 16),
          Row(
            children: ThemeKind.values.map((k) {
              final pal = Palette.of(k);
              final on = app.themeKind == k;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: k == ThemeKind.values.last ? 0 : 10),
                  child: Pressable(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      app.setTheme(k);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      height: 84,
                      decoration: BoxDecoration(
                        color: pal.bg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: on ? p.accent : p.border, width: on ? 2 : 1),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('Aa', style: display(22, pal.text)),
                        const SizedBox(height: 4),
                        Text(themeKindLabels[k]!, style: TextStyle(fontSize: 12.5, color: pal.textMuted)),
                      ]),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          Row(children: [
            Text('Yazı boyutu', style: context.tt.titleMedium),
            const Spacer(),
            Text('${(app.textScale * 100).round()}%', style: mono(12, p.textMuted)),
          ]),
          Slider(
            value: app.textScale,
            min: 0.85,
            max: 1.3,
            divisions: 9,
            activeColor: p.accent,
            inactiveColor: p.border,
            onChanged: app.setTextScale,
          ),
          const SizedBox(height: 8),
          Divider(color: p.border),
          const SizedBox(height: 12),
          Text('Bildirimler', style: display(20, p.text)),
          const SizedBox(height: 4),
          _NotifSwitch(
            title: 'Sabah brifi',
            subtitle: '07:00–11:00 arası, yeni brif hazır olunca tek cümle',
            value: app.notifMorning,
            onChanged: (v) => _setNotif(context, morning: v),
          ),
          _NotifSwitch(
            title: 'Akşam brifi',
            subtitle: '19:00–23:00 arası',
            value: app.notifEvening,
            onChanged: (v) => _setNotif(context, evening: v),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                final ok = await checkAndNotify(force: true);
                if (!ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Gösterilecek brif bulunamadı ya da izin yok.')),
                  );
                }
              },
              icon: Icon(Icons.notifications_active_outlined, size: 18, color: p.accent),
              label: Text('Test bildirimi gönder', style: TextStyle(color: p.accent)),
            ),
          ),
          const SizedBox(height: 8),
          Divider(color: p.border),
          const SizedBox(height: 12),
          Text('Veri', style: display(20, p.text)),
          const SizedBox(height: 10),
          _Row(label: 'Son içerik üretimi', value: gen == null ? '—' : '${shortDate(gen)} ${_hm(gen)}'),
          _Row(label: 'Son senkron', value: app.lastSync == null ? '—' : '${shortDate(app.lastSync!)} ${_hm(app.lastSync!)}'),
          _Row(label: 'Haber / makale', value: '${app.news?.items.length ?? 0} / ${app.papers?.items.length ?? 0}'),
          _Row(
            label: 'Kaynak',
            value: AppConfig.isConfigured ? '${AppConfig.githubUser}/${AppConfig.githubRepo}' : 'ayarlanmadı (örnek veri)',
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: Pressable(
              onTap: () {
                Navigator.pop(context);
                app.refresh();
              },
              child: Container(
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.surfaceHi,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.border),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.refresh_rounded, size: 18, color: p.text),
                  const SizedBox(width: 8),
                  Text('Şimdi yenile', style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  static String _hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Text(label, style: context.tt.bodyMedium),
        const Spacer(),
        Text(value, style: mono(12, context.pal.text)),
      ]),
    );
  }
}

Future<void> _setNotif(BuildContext context, {bool? morning, bool? evening}) async {
  final ok = await AppScope.read(context).setNotif(morning: morning, evening: evening);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bildirim izni verilmedi. Telefon ayarlarından Latent için izin verebilirsin.')),
    );
  }
}

class _NotifSwitch extends StatelessWidget {
  const _NotifSwitch({required this.title, required this.subtitle, required this.value, required this.onChanged});
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: context.tt.titleMedium),
            Text(subtitle, style: context.tt.bodySmall),
          ]),
        ),
        Switch(value: value, activeThumbColor: p.accent, onChanged: onChanged),
      ]),
    );
  }
}