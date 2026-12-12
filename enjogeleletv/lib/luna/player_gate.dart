import 'package:enjogerere/luna/client.dart';
import 'package:enjogerere/model/player_model.dart';
import 'package:enjogerere/model/qualitymodel.dart';
import 'package:enjogerere/model/subtitlemodel.dart';
import 'package:enjogerere/players/player_video.dart' show PlayerVideoCore;
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere_playback/enjogerere_playback.dart';
import 'package:flutter/material.dart';

/// Every new route (including episode changes) resolves fresh entitlement and
/// policy before allocating a decoder. No legacy URL fallback after rejection.
class PlayerVideo extends StatefulWidget {
  final PlayerModel playerModel;
  final QoeSink? onQoe;
  final Future<PlaybackSource?> Function()? refreshSource;
  const PlayerVideo({super.key, required this.playerModel, this.onQoe, this.refreshSource});
  @override State<PlayerVideo> createState() => _PlayerGateState();
}
class _PlayerGateState extends State<PlayerVideo> {
  late Future<({PlayerModel model, Future<PlaybackSource?> Function()? refresh})> load;
  @override void initState() { super.initState(); load = _resolve(); }
  Future<({PlayerModel model, Future<PlaybackSource?> Function()? refresh})> _resolve() async {
    final client = LunaClient.instance;
    final p = widget.playerModel;
    if (!client.signedIn) {
      return (model: p, refresh: widget.refreshSource);
    }
    final show = p.playType == 'Show';
    if (p.playType == 'Download') return (model: p, refresh: widget.refreshSource);
    final kind = show ? 'show' : 'movie';
    final id = show ? p.otherId : p.videoId;
    Future<Map<String, dynamic>> fetch() => client.request('GET', 'content/$kind/$id/player',
      query: {if (show) 'episode_id': p.videoId});
    final raw = await fetch();
    if (raw['content_key'] != '$kind:$id' || (show && raw['episode_id'] != p.videoId)) {
      throw const LunaFailure('Player response belongs to different content.');
    }
    final offer = LunaPlayerOffer.parse(raw);
    final cap = client.conservative ? 480 : offer.config.heightCap;
    final allowed = offer.sources.where((s) => cap == 0 || s.quality <= cap).toList();
    if (allowed.isEmpty) throw const LunaFailure('No video quality fits this device profile.');
    if (!mounted || !client.signedIn) throw const LunaFailure('Playback cancelled.');
    Constant.resolutionsUrls = [for (final s in allowed) QualityModel('${s.quality}', s.source.uri.toString())];
    Constant.subtitleUrls = [];
    final subtitles = raw['subtitles'];
    if (subtitles is List) {
      for (final s in subtitles.take(8)) {
        if (s is! Map || s['url'] is! String) continue;
        final url = Uri.tryParse(s['url']);
        if (url != null && url.scheme == 'https' && url.host.isNotEmpty && url.userInfo.isEmpty) {
          Constant.subtitleUrls.add(SubTitleModel(s['language']?.toString() ?? '', url.toString()));
        }
      }
    }
    final config = <String, dynamic>{'schema_version': '1.0',
      'expires_at': offer.expiresAt.toIso8601String(),
      'global': {...offer.config.values, 'max_height': cap,
        'data_saver': client.conservative || offer.config.flag('data_saver')},
      'profile': <String, dynamic>{}, 'title': <String, dynamic>{}, 'emergency_disable': false};
    final model = PlayerModel(playerConfig: config, enableSeasonBridge: p.enableSeasonBridge,
      playType: p.playType, videoId: p.videoId, videoType: p.videoType, typeId: p.typeId,
      otherId: p.otherId, videoUrl: allowed.first.source.uri.toString(),
      // Legacy Continue Watching remains authoritative until resume migration.
      stopTime: p.stopTime, vUploadType: p.vUploadType, videoThumb: p.videoThumb,
      subvideoType: p.subvideoType, videoTitle: p.videoTitle,description:p.description,titleLogo:p.titleLogo,contentPart:p.contentPart, episodeName: p.episodeName,
      seasonNumber: p.seasonNumber, episodeNumber: p.episodeNumber, releaseYear: p.releaseYear,
      episodes: p.episodes, episodeList: p.episodeList, currentEpiPos: p.currentEpiPos);
    return (model: model, refresh: () async {
      if (!client.signedIn) return null;
      final next = await fetch();
      if (next['content_key'] != '$kind:$id' || (show && next['episode_id'] != p.videoId)) return null;
      final renewed = LunaPlayerOffer.parse(next);
      final sources = renewed.sources.where((s) => cap == 0 || s.quality <= cap).toList();
      return sources.isEmpty ? null : sources.first.source;
    });
  }
  @override Widget build(BuildContext context) => FutureBuilder(
    future: load, builder: (context, snapshot) {
      if (snapshot.hasData) {
        final value = snapshot.data!;
        return PlayerVideoCore(playerModel: value.model, onQoe: widget.onQoe, refreshSource: value.refresh);
      }
      return Scaffold(backgroundColor: Colors.black, body: Center(child:
        snapshot.hasError ? Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Unable to start playback. Please retry.', style: TextStyle(color: Colors.white)),
          FilledButton(autofocus: true, onPressed: () => setState(() => load = _resolve()), child: const Text('Retry')),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Back')),
        ]) : const CircularProgressIndicator()));
    });
}
