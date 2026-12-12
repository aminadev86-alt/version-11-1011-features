import 'package:flutter/material.dart';

/// Compatibility wrapper: navigation belongs to the route, not a global overlay.
class TvHomeAccess extends StatelessWidget {
  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;
  const TvHomeAccess({super.key,required this.child,required this.navigatorKey});
  @override Widget build(BuildContext context)=>child;
}
