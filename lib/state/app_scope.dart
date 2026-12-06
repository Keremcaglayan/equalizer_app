import 'package:flutter/widgets.dart';

import 'eq_controller.dart';

/// Denetleyiciyi ve alt menü sekmesini widget ağacına taşır.
class AppScope extends InheritedNotifier<EqController> {
  const AppScope({
    super.key,
    required EqController controller,
    required this.tabIndex,
    required super.child,
  }) : super(notifier: controller);

  /// Alt menüde seçili sekme: 0 = Ekolayzer, 1 = Profiller, 2 = Cihazlar.
  final ValueNotifier<int> tabIndex;

  static const int tabEqualizer = 0;
  static const int tabProfiles = 1;
  static const int tabDevices = 2;

  /// Denetleyiciyi döndürür ve değişikliklerde widget'ı yeniden çizer.
  static EqController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope bulunamadı.');
    return scope!.notifier!;
  }

  /// Denetleyiciyi yeniden çizim bağımlılığı oluşturmadan döndürür.
  static EqController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    return scope!.notifier!;
  }

  static ValueNotifier<int> tabs(BuildContext context) {
    return context.getInheritedWidgetOfExactType<AppScope>()!.tabIndex;
  }
}
