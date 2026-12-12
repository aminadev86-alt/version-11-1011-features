import '../model/qualitymodel.dart';

/// Choose by physical display height rather than catalogue response order.
/// Adaptive manifests keep their own bandwidth/decoder adaptation.
QualityModel? tvStartupQuality(List<QualityModel> sources,
    {required double displayHeight, int maxHeight = 0}) {
  if (sources.isEmpty) return null;
  int? height(QualityModel source) {
    final label = source.qualityName.toLowerCase();
    if (label.contains('4k')) return 2160;
    return int.tryParse(RegExp(r'\b(\d{3,4})p?\b').firstMatch(label)?.group(1) ?? '');
  }
  final ranked = sources.where((s) => height(s) != null &&
      (maxHeight == 0 || height(s)! <= maxHeight)).toList()
    ..sort((a, b) => height(a)!.compareTo(height(b)!));
  for (final source in sources) {
    final uri = Uri.tryParse(source.qualityUrl);
    if (source.qualityName.toLowerCase() == 'auto' &&
        (uri?.path.endsWith('.m3u8') == true || uri?.path.endsWith('.mpd') == true)) return source;
  }
  if (ranked.isEmpty) return maxHeight == 0 ? sources.first : null;
  final target = displayHeight.isFinite && displayHeight > 0 ? displayHeight : 720;
  final fitting = ranked.where((s) => height(s)! <= target).toList();
  return fitting.isEmpty ? ranked.first : fitting.last;
}
