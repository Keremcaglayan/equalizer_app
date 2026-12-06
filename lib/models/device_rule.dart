/// Cihaz eşleşmesi (SPEC §5 – `DeviceRule`).
class DeviceRule {
  final String deviceId;
  final String deviceName;

  /// Cihaz bağlandığında otomatik açılacak profil (atanmamışsa null).
  final String? assignedProfileId;

  /// Otomatik geçiş açık mı?
  final bool autoSwitch;

  const DeviceRule({
    required this.deviceId,
    required this.deviceName,
    this.assignedProfileId,
    this.autoSwitch = false,
  });

  DeviceRule copyWith({
    String? deviceId,
    String? deviceName,
    String? assignedProfileId,
    bool clearAssignedProfile = false,
    bool? autoSwitch,
  }) {
    return DeviceRule(
      deviceId: deviceId ?? this.deviceId,
      deviceName: deviceName ?? this.deviceName,
      assignedProfileId: clearAssignedProfile
          ? null
          : (assignedProfileId ?? this.assignedProfileId),
      autoSwitch: autoSwitch ?? this.autoSwitch,
    );
  }

  Map<String, dynamic> toJson() => {
        'deviceId': deviceId,
        'deviceName': deviceName,
        'assignedProfileId': assignedProfileId,
        'autoSwitch': autoSwitch,
      };

  factory DeviceRule.fromJson(Map<String, dynamic> json) => DeviceRule(
        deviceId: json['deviceId'] as String,
        deviceName: json['deviceName'] as String,
        assignedProfileId: json['assignedProfileId'] as String?,
        autoSwitch: json['autoSwitch'] as bool? ?? false,
      );
}
