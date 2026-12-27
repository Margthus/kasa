import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/locale_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/theme_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const ProviderScope(child: KasaApp()));
}

class KasaApp extends ConsumerWidget {
  const KasaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final theme = ref.watch(activeThemeDataProvider);
    final language = ref.watch(kasaLanguageProvider);

    return MaterialApp.router(
      title: 'KASA',
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: language.locale,
      routerConfig: router,
      builder: (context, child) {
        return Directionality(
          textDirection: language.textDirection,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
