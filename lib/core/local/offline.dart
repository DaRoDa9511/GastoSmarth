import 'package:flutter_riverpod/flutter_riverpod.dart';

/// `true` cuando los datos que se ven vienen de la copia local (sin internet).
final offlineProvider = NotifierProvider<OfflineNotifier, bool>(
  OfflineNotifier.new,
);

class OfflineNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) {
    if (state != value) state = value;
  }
}
