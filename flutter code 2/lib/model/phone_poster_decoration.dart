import 'poster_presentation.dart';

enum PosterBadgeCorner { topRight, topLeft, bottomRight, bottomLeft }

class PhonePosterTag {
  const PhonePosterTag(this.label, this.priority, this.corner, {this.kind, this.expiresAt});

  final String label;
  final int priority;
  final PosterBadgeCorner corner;
  final String? kind;
  final DateTime? expiresAt;

  static PhonePosterTag? fromRules(Object? value) {
    if (value is! List || !PosterPresentation.badgesEnabled) return null;
    final deleted = {
      for (final rule in value)
        if (rule is Map && rule['action'] == 'delete' && rule['id'] != null)
          rule['id'].toString(),
    };
    PhonePosterTag? selected;
    for (final rule in value) {
      if (rule is! Map || deleted.contains(rule['id']?.toString())) continue;
      final kind = rule['kind']?.toString();
      final config = kind == null ? null : PosterPresentation.badgeConfig(kind);
      if (rule['enabled'] == false || config?['enabled'] == false) continue;
      final expires = rule['expires_at'];
      final expiry = expires is String ? DateTime.tryParse(expires) : null;
      if (expires != null && (expiry == null || !expiry.isAfter(DateTime.now()))) continue;
      final action = config?['action'] ?? rule['action'];
      if (action != 'keep' && action != 'rephrase') continue;
      final rawLabel = config?[action == 'rephrase' ? 'replacement' : 'label'] ??
          rule[action == 'rephrase' ? 'replacement' : 'label'];
      if (rawLabel is! String) continue;
      final label = rawLabel.trim();
      if (label.isEmpty || label.length > 24 ||
          label.contains(RegExp(r'[\x00-\x1F\x7F]'))) continue;
      final rawPriority = config?['priority'] ?? rule['priority'];
      final priority = rawPriority is int ? rawPriority : 0;
      if (selected != null && priority <= selected.priority) continue;
      final corner = switch (config?['position'] ?? rule['position']) {
        'top_right' => PosterBadgeCorner.topRight,
        'top_left' => PosterBadgeCorner.topLeft,
        'bottom_left' => PosterBadgeCorner.bottomLeft,
        'bottom_right' => PosterBadgeCorner.bottomRight,
        _ => null,
      };
      if (corner == null) continue;
      selected = PhonePosterTag(label, priority, corner, kind: kind, expiresAt: expiry);
    }
    return selected;
  }

  List<Map<String, Object>> toRules() => [
    {
      'action': 'keep',
      'label': label,
      if (kind != null) 'kind': kind!,
      if (expiresAt != null) 'expires_at': expiresAt!.toUtc().toIso8601String(),
      'priority': priority,
      'position': switch (corner) {
        PosterBadgeCorner.topRight => 'top_right',
        PosterBadgeCorner.topLeft => 'top_left',
        PosterBadgeCorner.bottomRight => 'bottom_right',
        PosterBadgeCorner.bottomLeft => 'bottom_left',
      },
    },
  ];
}

double? parsePhonePosterRating(Object? value) {
  final rating = value is num
      ? value.toDouble()
      : (value is String ? double.tryParse(value.trim()) : null);
  if (rating == null || !rating.isFinite || rating <= 0 || rating > 10) {
    return null;
  }
  return rating;
}

String phonePosterUrl(String? thumbnail, String? portrait, [String? fallback]) {
  for (final candidate in [thumbnail, portrait, fallback]) {
    final url = candidate?.trim();
    if (url != null && url.isNotEmpty) return url;
  }
  return '';
}
