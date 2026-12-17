import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/bench/bench.dart';
import 'core/config/app_config.dart';
import 'core/di/injection.dart';
import 'core/network/dev_http_overrides.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lato va empaquetada en assets/fonts/: sin descargas a fonts.gstatic.com
  // (funciona sin red y no genera errores durante las pruebas).
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
        ['Lato'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });

  // Registro de desempeño y estabilidad (Capítulo IV de la tesis): marca el
  // inicio de cada sesión y cuenta los errores no controlados.
  Bench.event('sesion_inicio');
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    Bench.event('error_flutter',
        objeto: details.library ?? '', extra: details.exceptionAsString());
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    Bench.event('error_no_capturado', extra: error.toString());
    return false; // conserva el comportamiento por defecto
  };

  // Lee assets/config/app_config.json (URL del API, etc.) antes de arrancar.
  await AppConfig.load();

  // Confía en el certificado autofirmado del servidor de desarrollo de la
  // API (solo en debug/profile; no-op en release y en Web).
  installDevHttpOverrides();

  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark, // iconos oscuros para fondo claro
    ),
  );

  setupDependencies();
  runApp(const DanzasCuscoApp());
}

class DanzasCuscoApp extends StatelessWidget {
  const DanzasCuscoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Danzas del Cusco AR',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const SplashScreen(),
    );
  }
}
