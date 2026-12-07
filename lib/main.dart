import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_state.dart';
import 'core/audio.dart';
import 'core/content_repo.dart';
import 'core/theme.dart';
import 'screens/adventure_screen.dart';
import 'screens/intro_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final prefs = await SharedPreferences.getInstance();
  final adventure = await ContentRepo.load();
  final state = AppState(prefs, adventure);
  await Sound.I.init(state);
  runApp(RaefApp(state: state));
}

class RaefApp extends StatefulWidget {
  const RaefApp({super.key, required this.state});
  final AppState state;
  @override
  State<RaefApp> createState() => _RaefAppState();
}

class _RaefAppState extends State<RaefApp> with WidgetsBindingObserver {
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
        title: "Raef's Adventure",
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          fontFamily: kFont,
          colorScheme: ColorScheme.fromSeed(seedColor: Palette.orange),
          useMaterial3: true,
        ),
        home: widget.state.introSeen ? const AdventureScreen() : const IntroScreen(),
      ),
    );
  }
}
