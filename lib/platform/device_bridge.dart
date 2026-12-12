import 'package:flutter/services.dart';

class DeviceException implements Exception {
  DeviceException(this.message);
  final String message;
  @override
  String toString() => message;
}

class DevicePermissions {
  const DevicePermissions({
    required this.callPhone,
    required this.notifications,
    required this.exactAlarm,
    required this.usage,
  });

  final bool callPhone;
  final bool notifications;
  final bool exactAlarm;
  final bool usage;

  static const unknown = DevicePermissions(
    callPhone: false,
    notifications: false,
    exactAlarm: false,
    usage: false,
  );
}

enum PermissionOutcome { granted, denied, permanentlyDenied }

class DeviceBridge {
  DeviceBridge({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('co.nezam.duekeep/device');

  final MethodChannel _channel;

  Future<DevicePermissions> permissions() async {
    final raw = await _invoke<Map>('permissions');
    return DevicePermissions(
      callPhone: raw?['callPhone'] == true,
      notifications: raw?['notifications'] == true,
      exactAlarm: raw?['exactAlarm'] == true,
      usage: raw?['usage'] == true,
    );
  }

  Future<PermissionOutcome> requestPhone() async {
    final raw = await _invoke<String>('requestPhone');
    return switch (raw) {
      'granted' => PermissionOutcome.granted,
      'permanentlyDenied' => PermissionOutcome.permanentlyDenied,
      _ => PermissionOutcome.denied,
    };
  }

  Future<void> openUsageSettings() => _invoke('openUsageSettings');

  Future<void> openAppSettings() => _invoke('openAppSettings');

  Future<String> sendUssd(String code) async {
    final reply = await _invoke<String>('sendUssd', {'code': code});
    return reply ?? '';
  }

  /// Bytes of mobile data between [start] and [end], or null when Usage
  /// Access is not granted. A thrown [DeviceException] means the read failed
  /// for another reason.
  Future<int?> mobileDataUsedBytes(DateTime start, DateTime end) async {
    final raw = await _invoke<String>('mobileBytes', {
      'startMs': start.millisecondsSinceEpoch,
      'endMs': end.millisecondsSinceEpoch,
    });
    if (raw == null || raw.isEmpty) return null;
    return int.tryParse(raw);
  }

  Future<void> setPeriodicRefresh({
    required bool enabled,
    required int hours,
  }) {
    return _invoke('setPeriodicRefresh', {'enabled': enabled, 'hours': hours});
  }

  static Future<void> finishBackground(bool ok) {
    return const MethodChannel(
      'co.nezam.duekeep/device',
    ).invokeMethod('refreshFinished', {'ok': ok});
  }

  Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (error) {
      throw DeviceException(error.message ?? 'The phone could not do that.');
    }
  }
}
