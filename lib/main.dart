import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_shell.dart';
import 'services/audio_service.dart';
import 'services/storage_service.dart';
import 'state/app_scope.dart';
import 'state/eq_controller.dart';
import 'theme/silver_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF0A0C10),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  final storage = await StorageService.create();
  final AudioBridge audio =
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
          ? MethodChannelAudioService()
          : const NoopAudioService();
  final controller = EqController(storage, audio: audio)..load();
  await controller.initPlatform();
  runApp(EqualizerApp(controller: controller));
}

class EqualizerApp extends StatefulWidget {
  const EqualizerApp({super.key, required this.controller});

  final EqController controller;

  @override
  State<EqualizerApp> createState() => _EqualizerAppState();
}

class _EqualizerAppState extends State<EqualizerApp>
    with WidgetsBindingObserver {
  final ValueNotifier<int> _tabIndex = ValueNotifier(AppScope.tabEqualizer);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabIndex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final darkTheme = SilverTheme.buildDarkTheme();
    return AppScope(
      controller: widget.controller,
      tabIndex: _tabIndex,
      child: MaterialApp(
        title: 'Ekolayzer',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        darkTheme: darkTheme,
        theme: darkTheme,
        home: const HomeShell(),
      ),
    );
  }
}
