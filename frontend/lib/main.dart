import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'screens/karsilama_ekrani.dart';
import 'services/local_storage_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalStorageService.init();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  runApp(const ArMakyajUygulamasi());
}

class ArMakyajUygulamasi extends StatelessWidget {
  const ArMakyajUygulamasi({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AR Makyaj Sistemi',
      theme: AppTheme.darkTheme,
      home: const KarsilamaEkrani(),
    );
  }
}
