import 'dart:async';
import 'package:enjogerere/utils/tv_preview_preferences.dart';
import 'package:enjogerere/utils/tv_preview_session.dart';
import 'package:enjogerere/utils/tv_route_observer.dart';
import 'package:flutter/material.dart';

/// Muted trailer only, after a dwell. Artwork remains underneath until ready.
class TvPreview extends StatefulWidget {
  final String url, type;
  final bool enabled;
  final TvPreviewDriver Function(Uri)? driverFactory;
  const TvPreview(
      {super.key,
      required this.url,
      this.type = '',
      this.enabled = true,
      this.driverFactory});
  @override
  State<TvPreview> createState() => _TvPreviewState();
}

class _TvPreviewState extends State<TvPreview>
    with RouteAware, WidgetsBindingObserver {
  final TvPreviewSession _session = TvPreviewSession();
  Timer? _dwell, _limit;
  ModalRoute<void>? _route;
  bool _visible = true, _foreground = true;
  final _policy = TvPreviewPreferences.instance;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session.addListener(_changed);
    _policy.addListener(_queue);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != _route) {
      routeObserver.unsubscribe(this);
      _route = route;
      if (route != null) routeObserver.subscribe(this, route);
    }
    _queue();
  }

  @override
  void didUpdateWidget(TvPreview old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url ||
        old.enabled != widget.enabled ||
        old.type != widget.type) _queue();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _queue() {
    _dwell?.cancel();
    _limit?.cancel();
    unawaited(_session.stop());
    if (!mounted ||
        _route?.isCurrent == false ||
        !_visible ||
        !_foreground ||
        !widget.enabled ||
        !_policy.allowed ||
        MediaQuery.disableAnimationsOf(context)) return;
    final uri = tvPreviewUri(widget.url, widget.type);
    if (uri == null) return;
    _dwell = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted || _route?.isCurrent == false || !_visible || !_foreground)
        return;
      unawaited(_session.start(
          () => widget.driverFactory?.call(uri) ?? VideoPreviewDriver(uri)));
      _limit =
          Timer(const Duration(seconds: 30), () => unawaited(_session.stop()));
    });
  }

  @override
  void didPushNext() {
    _visible = false;
    _queue();
  }

  @override
  void didPopNext() {
    _visible = true;
    _queue();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _queue();
  }

  @override
  void dispose() {
    _dwell?.cancel();
    _limit?.cancel();
    routeObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    _policy.removeListener(_queue);
    _session.removeListener(_changed);
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
      child: ExcludeSemantics(
          child: AnimatedOpacity(
              opacity: _session.ready ? 1 : 0,
              duration: const Duration(milliseconds: 450),
              child: _session.ready
                  ? _session.driver!.surface
                  : const SizedBox.expand())));
}
