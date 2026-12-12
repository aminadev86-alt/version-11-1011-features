import 'dart:async';
import 'tv_focus_highlight.dart';
import 'package:flutter/material.dart';

/// Immediate focus outline; a single delayed glow, never a repeating ticker.
class TvDwellFocus extends StatefulWidget {
  final bool focused;
  final Object? identity;
  final Widget child;
  final Color colour;
  const TvDwellFocus(
      {super.key,
      required this.focused,
      this.identity,
      required this.child,
      this.colour = const Color(0xff91bdff)});
  @override
  State<TvDwellFocus> createState() => _TvDwellFocusState();
}

class _TvDwellFocusState extends State<TvDwellFocus> {
  Timer? _timer;
  bool _glowing = false;
  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void didUpdateWidget(covariant TvDwellFocus old) {
    super.didUpdateWidget(old);
    if (old.focused != widget.focused || old.identity != widget.identity)
      _reset();
  }

  void _reset() {
    _timer?.cancel();
    _glowing = false;
    final identity=widget.identity;
    if (widget.focused)
      _timer = Timer(const Duration(seconds: 1), () {
        if (mounted && widget.focused && identity==widget.identity) setState(() => _glowing = true);
      });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TvFocusHighlight(focused:widget.focused,radius:5,child:AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 140),
        decoration: BoxDecoration(
          border: Border.all(
              width: 2,
              color: widget.focused ? widget.colour : Colors.transparent),
          borderRadius: BorderRadius.circular(5),
          boxShadow: widget.focused && _glowing
              ? [
                  BoxShadow(
                      color: widget.colour.withValues(alpha: .35),
                      blurRadius: 16,
                      spreadRadius: 1)
                ]
              : const [],
        ),
        child: widget.child,
      ));
}
