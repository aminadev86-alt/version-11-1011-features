import 'package:enjogerere/pages/settings.dart';
import 'package:flutter/material.dart';
import 'package:sidebarx/sidebarx.dart';

/// Account editing and TV preferences share a single remote-friendly destination.
class Profile extends StatelessWidget {
  final SidebarXController controller;
  const Profile({super.key,required this.controller});
  @override Widget build(BuildContext context)=>Settings(controller:controller);
}
