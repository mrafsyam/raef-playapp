import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_state.dart';
import 'core/audio.dart';
import 'core/content_repo.dart';
import 'core/theme.dart';
import 'home_screen.dart';
import 'core/splashes.dart';
import 'widgets/splash.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  // Landscape only (either way round): books read like an open book and the
  // phone can lie flat on a table.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  final prefs = await SharedPreferences.getInstance();
  final adventure = await ContentRepo.load();
  final library = await ContentRepo.loadLibrary();
  final puzzles = await ContentRepo.loadPuzzles();
  await Splashes.I.load();
  final state = AppState(prefs, adventure, library, puzzles);
  await Sound.I.init(state);
  runApp(LearnPlayApp(state: state));
}

class LearnPlayApp extends StatefulWidget {
  const LearnPlayApp({super.key, required this.state});
  final AppState state;
  @override
  State<LearnPlayApp> createState() => _LearnPlayAppState();
}

class _LearnPlayAppState extends State<LearnPlayApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.inactive || s == AppLifecycleState.hidden) {
      Sound.I.appPaused();
    } else if (s == AppLifecycleState.resumed) {
      Sound.I.appResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: widget.state,
      child: MaterialApp(
        title: 'Learn&Play',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          fontFamily: kFont,
          colorScheme: ColorScheme.fromSeed(seedColor: Palette.orange),
          useMaterial3: true,
        ),
        // "Learn&Play!" splash on start, then home.
        home: Splashes.I.byId('start') == null
            ? const HomeScreen()
            : SplashScreen(splash: Splashes.I.byId('start')!, next: (_) => const HomeScreen()),
      ),
    );
  }
}
