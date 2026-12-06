/// Uygulama durumu (SPEC §5 – `AppState`).
class AppState {
  final bool isEqEnabled;
  final String? activeProfileId;
  final bool keepAliveInBackground;
  final String? lastActiveDeviceId;

  const AppState({
    this.isEqEnabled = false,
    this.activeProfileId,
    this.keepAliveInBackground = true,
    this.lastActiveDeviceId,
  });

  AppState copyWith({
    bool? isEqEnabled,
    String? activeProfileId,
    bool clearActiveProfile = false,
    bool? keepAliveInBackground,
    String? lastActiveDeviceId,
  }) {
    return AppState(
      isEqEnabled: isEqEnabled ?? this.isEqEnabled,
      activeProfileId: clearActiveProfile
          ? null
          : (activeProfileId ?? this.activeProfileId),
      keepAliveInBackground:
          keepAliveInBackground ?? this.keepAliveInBackground,
      lastActiveDeviceId: lastActiveDeviceId ?? this.lastActiveDeviceId,
    );
  }

  Map<String, dynamic> toJson() => {
        'isEqEnabled': isEqEnabled,
        'activeProfileId': activeProfileId,
        'keepAliveInBackground': keepAliveInBackground,
        'lastActiveDeviceId': lastActiveDeviceId,
      };

  factory AppState.fromJson(Map<String, dynamic> json) => AppState(
        isEqEnabled: json['isEqEnabled'] as bool? ?? false,
        activeProfileId: json['activeProfileId'] as String?,
        keepAliveInBackground: json['keepAliveInBackground'] as bool? ?? true,
        lastActiveDeviceId: json['lastActiveDeviceId'] as String?,
      );
}
