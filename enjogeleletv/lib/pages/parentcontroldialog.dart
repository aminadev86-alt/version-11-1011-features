import 'package:enjogerere/widget/tv_dialog.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'package:enjogerere/provider/profileprovider.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:sidebarx/sidebarx.dart';

class ParentControlDialog extends StatefulWidget {
  final int page;
  final SidebarXController controller;
  const ParentControlDialog(
      {super.key, required this.page, required this.controller});

  @override
  State<ParentControlDialog> createState() => _ParentControlDialogState();
}

class _ParentControlDialogState extends State<ParentControlDialog> {
  final FocusNode pinFocusNode = FocusNode();
  final FocusNode _submitNode = FocusNode();
  final pinPutController = TextEditingController();
  late HomeProvider homeProvider;
  @override
  void initState() {
    super.initState();
    homeProvider = context.read<HomeProvider>();
  }

  @override
  void dispose() {
    pinFocusNode.dispose();
    _submitNode.dispose();
    pinPutController.dispose();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => homeProvider.setSidebarExpanded(1));
    super.dispose();
  }

  void _handleSelect(ProfileProvider p) {
    switch (p.focusIndex) {
      case 0:
        // TOGGLE
        if (p.parentControlStatus == 0) {
          p.getUpdateProfile("parent_control_status", 1);
          p.openPinUI();
          p.setFocusIndex(1);
        } else {
          p.getUpdateProfile("parent_control_status", 0);
        }
        homeProvider.setSidebarExpanded(1);
        Navigator.pop(context);
        break;

      case 1:
        // PIN FIELD → focus input
        pinFocusNode.requestFocus();
        break;

      case 2:
        // SUBMIT

        if (pinPutController.text.length == 4) {
          if (widget.page == 1) {
            p.getUpdateProfile(
              "parent_control_password",
              int.parse(pinPutController.text),
            );
            Navigator.pop(context);
            homeProvider.setSidebarExpanded(1);
          } else if (widget.page == 0 && p.parentControlStatus == 1) {
            p.getUpdateProfile(
              "parent_control_password",
              int.parse(pinPutController.text),
            );
            Navigator.pop(context);
            homeProvider.setSidebarExpanded(1);
          } else {
            p.checkparentControlPassword(
                context, widget.controller, pinPutController.text);
          }
        } else {
          Utils.showToast("Enter PIN");
        }

        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfileProvider>();
    final showPin =
        widget.page != 0 || p.parentControlStatus == 1 || p.showPinUI;
    return TvDialogShell(
        title: Text(widget.page == 1 ? 'Set PIN' : 'Parental controls',
            style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w800)),
        content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.page == 0)
                TvActionButton(
                    label: p.parentControlStatus == 1
                        ? 'Turn parental controls off'
                        : 'Turn parental controls on',
                    autofocus: !showPin,
                    onPressed: p.loading
                        ? null
                        : () {
                            p.setFocusIndex(0);
                            _handleSelect(p);
                          }),
              if (showPin) ...[
                const SizedBox(height: 12),
                Focus(
                    canRequestFocus: false,
                    onKeyEvent: (_, event) {
                      if (tvRemotePress(event) &&
                          event.logicalKey == LogicalKeyboardKey.arrowDown) {
                        _submitNode.requestFocus();
                        return KeyEventResult.handled;
                      }
                      return KeyEventResult.ignored;
                    },
                    child: TextField(
                        focusNode: pinFocusNode,
                        controller: pinPutController,
                        autofocus: true,
                        obscureText: true,
                        maxLength: 4,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 24,
                            letterSpacing: 8),
                        decoration: const InputDecoration(
                            labelText: '4-digit PIN', counterText: ''),
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _submitNode.requestFocus())),
                const SizedBox(height: 12),
                TvActionButton(
                    focusNode: _submitNode,
                    label: 'Submit',
                    primary: true,
                    onPressed: !p.loading && pinPutController.text.length == 4
                        ? () {
                            p.setFocusIndex(2);
                            _handleSelect(p);
                          }
                        : null),
              ],
            ]),
        actions: [
          TvActionButton(
              label: 'Close', onPressed: () => Navigator.pop(context))
        ]);
  }
}
