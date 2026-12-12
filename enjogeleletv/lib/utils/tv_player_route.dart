import 'package:flutter/material.dart';

/// An opaque handoff: no snapshot/slide of Details around a native video surface.
class TvPlayerRoute<T> extends PageRouteBuilder<T> {
  TvPlayerRoute({required WidgetBuilder builder})
      : super(
          opaque: true,
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (context, _, __) =>
              ColoredBox(color: Colors.black, child: builder(context)),
        );
}
