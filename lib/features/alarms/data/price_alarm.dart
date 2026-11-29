enum AlarmPriceKind { buy, sell }

enum AlarmDirection { above, below }

class PriceAlarm {
  const PriceAlarm({
    required this.id,
    required this.priceKind,
    required this.direction,
    required this.target,
    required this.enabled,
    required this.createdAt,
    this.triggeredAt,
  });

  final String id;
  final AlarmPriceKind priceKind;
  final AlarmDirection direction;
  final double target;
  final bool enabled;
  final DateTime createdAt;
  final DateTime? triggeredAt;

  double priceFor(double buy, double sell) {
    return priceKind == AlarmPriceKind.buy ? buy : sell;
  }

  bool isReached(double buy, double sell) {
    final price = priceFor(buy, sell);
    return switch (direction) {
      AlarmDirection.above => price >= target,
      AlarmDirection.below => price <= target,
    };
  }

  PriceAlarm copyWith({
    bool? enabled,
    DateTime? triggeredAt,
    bool clearTriggeredAt = false,
  }) {
    return PriceAlarm(
      id: id,
      priceKind: priceKind,
      direction: direction,
      target: target,
      enabled: enabled ?? this.enabled,
      createdAt: createdAt,
      triggeredAt: clearTriggeredAt ? null : triggeredAt ?? this.triggeredAt,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'priceKind': priceKind.name,
    'direction': direction.name,
    'target': target,
    'enabled': enabled,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'triggeredAt': triggeredAt?.toUtc().toIso8601String(),
  };

  factory PriceAlarm.fromJson(Map<String, dynamic> json) {
    final priceKindName = json['priceKind'];
    final directionName = json['direction'];
    final id = json['id'];
    final target = json['target'];
    final enabled = json['enabled'];
    final createdAtValue = json['createdAt'];
    final triggeredAtValue = json['triggeredAt'];

    final priceKind = AlarmPriceKind.values
        .where((value) => value.name == priceKindName)
        .firstOrNull;
    final direction = AlarmDirection.values
        .where((value) => value.name == directionName)
        .firstOrNull;
    final createdAt = createdAtValue is String
        ? DateTime.tryParse(createdAtValue)
        : null;
    final triggeredAt = triggeredAtValue is String
        ? DateTime.tryParse(triggeredAtValue)
        : null;

    if (id is! String ||
        priceKind == null ||
        direction == null ||
        target is! num ||
        !target.isFinite ||
        target <= 0 ||
        enabled is! bool ||
        createdAt == null ||
        (triggeredAtValue != null && triggeredAt == null)) {
      throw const FormatException('Invalid saved price alarm.');
    }

    return PriceAlarm(
      id: id,
      priceKind: priceKind,
      direction: direction,
      target: target.toDouble(),
      enabled: enabled,
      createdAt: createdAt.toLocal(),
      triggeredAt: triggeredAt?.toLocal(),
    );
  }
}
