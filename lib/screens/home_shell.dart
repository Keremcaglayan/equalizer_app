import 'package:flutter/material.dart';

import '../state/app_scope.dart';
import '../theme/silver_theme.dart';
import '../widgets/silver_chrome.dart';
import 'devices_screen.dart';
import 'equalizer_screen.dart';
import 'profiles_screen.dart';

/// Alt menülü ana iskelet (SPEC §3): Ana Ekolayzer, Profiller,
/// Cihazlar ve Ayarlar.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final tabs = AppScope.tabs(context);
    return ValueListenableBuilder<int>(
      valueListenable: tabs,
      builder: (context, index, _) {
        return ObsidianBackdrop(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: IndexedStack(
              index: index,
              children: const [
                EqualizerScreen(),
                ProfilesScreen(),
                DevicesScreen(),
              ],
            ),
            bottomNavigationBar: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: SilverTheme.navBarGradient,
                boxShadow: [
                  BoxShadow(
                    color: Color(0xAA000000),
                    blurRadius: 20,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SilverHairline(bright: true, height: 1.0),
                  NavigationBarTheme(
                    data: NavigationBarThemeData(
                      backgroundColor: Colors.transparent,
                      surfaceTintColor: Colors.transparent,
                      elevation: 0,
                      height: 68,
                      indicatorColor: const Color(0xFF262C38),
                      indicatorShape: StadiumBorder(
                        side: BorderSide(
                          color: SilverTheme.silverBright.withValues(alpha: 0.58),
                          width: 0.9,
                        ),
                      ),
                      iconTheme: WidgetStateProperty.resolveWith((states) {
                        final selected = states.contains(WidgetState.selected);
                        return IconThemeData(
                          size: 22,
                          color: selected
                              ? SilverTheme.platinum
                              : SilverTheme.steel,
                        );
                      }),
                      labelTextStyle: WidgetStateProperty.resolveWith((states) {
                        final selected = states.contains(WidgetState.selected);
                        return TextStyle(
                          fontSize: 11.5,
                          letterSpacing: 0.2,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w400,
                          color: selected
                              ? SilverTheme.platinum
                              : SilverTheme.steel,
                        );
                      }),
                      overlayColor: WidgetStatePropertyAll(
                        SilverTheme.platinum.withValues(alpha: 0.12),
                      ),
                    ),
                    child: NavigationBar(
                      selectedIndex: index,
                      onDestinationSelected: (i) => tabs.value = i,
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.equalizer_outlined),
                          selectedIcon: Icon(Icons.equalizer),
                          label: 'Ekolayzer',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.library_music_outlined),
                          selectedIcon: Icon(Icons.library_music),
                          label: 'Profiller',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.headphones_outlined),
                          selectedIcon: Icon(Icons.headphones),
                          label: 'Cihazlar',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
