import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_state.dart';
import 'engage/notifier.dart';
import 'theme.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  try {
    await Notifier.init();
  } catch (_) {}
  final prefs = await SharedPreferences.getInstance();
  final state = AppState(prefs);
  await state.init();
  if (state.notifMorning || state.notifEvening) {
    Notifier.sync(true).catchError((_) {});
  }
  runApp(LatentApp(state: state));
}

class LatentApp extends StatelessWidget {
  const LatentApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final dark = state.themeKind == ThemeKind.night;
          final pal = Palette.of(state.themeKind);
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarContrastEnforced: false,
            ),
            child: MaterialApp(
              title: 'Latent',
              debugShowCheckedModeBanner: false,
              theme: buildTheme(state.themeKind),
              themeAnimationDuration: const Duration(milliseconds: 350),
              color: pal.bg,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(state.textScale)),
                child: child!,
              ),
              home: const Shell(),
            ),
          );
        },
      ),
    );
  }
}
