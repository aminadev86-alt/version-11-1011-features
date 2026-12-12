import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'package:enjogerere/widget/tv_glass_surface.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/widget/mytext.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:enjogerere/provider/homeprovider.dart';

class ConfirmActionDialog extends StatefulWidget {
  final VoidCallback onConfirm; // YES action
  final String title;
  final String subtitle;
  final IconData icon;

  const ConfirmActionDialog(
      {super.key,
      required this.onConfirm,
      required this.title,
      required this.subtitle,
      required this.icon});

  @override
  State<ConfirmActionDialog> createState() => _ConfirmActionDialogState();
}

class _ConfirmActionDialogState extends State<ConfirmActionDialog> {
  final FocusNode _confirmFocus = FocusNode();
  int _focusedIndex = 0; // 0 = No, 1 = Yes

  late HomeProvider homeProvider;

  @override
  void initState() {
    super.initState();
    homeProvider = Provider.of<HomeProvider>(context, listen: false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if(!mounted)return;
      homeProvider.setPageFocus(false);
      _confirmFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _confirmFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _confirmFocus,
      autofocus: true,
      onKeyEvent: (node, event) {
        if (ModalRoute.of(context)?.isCurrent == false)
          return KeyEventResult.ignored;
        if (event is KeyRepeatEvent && !isTvArrow(event.logicalKey))
          return KeyEventResult.handled;

        if (!tvRemotePress(event) && event is! KeyRepeatEvent)
          return KeyEventResult.ignored;
        if (event is KeyRepeatEvent &&
            (event.logicalKey == LogicalKeyboardKey.enter ||
                event.logicalKey == LogicalKeyboardKey.select))
          return KeyEventResult.handled;

        // ⬅ LEFT
        if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
          setState(() => _focusedIndex = 0);
          return KeyEventResult.handled;
        }

        // ➡ RIGHT
        if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
          setState(() => _focusedIndex = 1);
          return KeyEventResult.handled;
        }

        // ▶ ENTER / SELECT
        if (isTvActivate(event.logicalKey)) {
          if (_focusedIndex == 0) {
            Navigator.pop(context);
            homeProvider.setSidebarExpanded(1);
          } else {
            widget.onConfirm();
          }
          return KeyEventResult.handled;
        }

        // 🔙 BACK
        if (isTvBack(event.logicalKey)) {
          Navigator.pop(context);
          homeProvider.setSidebarExpanded(1);
          return KeyEventResult.handled;
        }

        if (event.logicalKey == LogicalKeyboardKey.arrowUp ||
            event.logicalKey == LogicalKeyboardKey.arrowDown)
          return KeyEventResult.handled;
        return KeyEventResult.ignored;
      },
      child: Stack(
        children: [
          // Dim the scene without a full-screen blur pass.
          const Positioned.fill(
            child: ColoredBox(color: Color(0x9903071E)),
          ),
          Center(
            child: Material(
              color: Colors.transparent,
              child: SizedBox(
                width: widget.icon==Icons.exit_to_app?340:440,
                child: ClipRRect(borderRadius:BorderRadius.circular(24),child:TvGlassSurface(
                  key: const ValueKey('tv-dialog-glass'),
                  frosted: true,
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      /// ICON
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colorPrimary.withOpacity(0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colorPrimary.withOpacity(0.4),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          widget.icon,
                          color: colorPrimary,
                          size: 24,
                        ),
                      ),

                      const SizedBox(height: 16),

                      /// TITLE
                      MyText(
                        text: widget.title,
                        color: Colors.white,
                        fontsizeNormal: 20,
                        multilanguage: true,
                        fontsizeWeb: 20,
                        fontweight: FontWeight.w700,
                      ),

                      const SizedBox(height: 12),

                      /// SUBTITLE
                      MyText(
                        text: widget.subtitle,
                        multilanguage: true,
                        color: Colors.white.withOpacity(0.7),
                        fontsizeNormal: 13,
                        fontsizeWeb: 13,
                        textalign: TextAlign.center,
                      ),

                      const SizedBox(height: 22),

                      /// BUTTONS
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildButton("No", 0),
                          const SizedBox(width: 20),
                          _buildButton("Yes", 1),
                        ],
                      ),
                    ],
                  ),
                )),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButton(String label, int index) {
    final bool hasFocus = _focusedIndex == index;

    return Semantics(
        button: true,
        focused: hasFocus,
        label: label,
        child: GestureDetector(
            onTap: () {
              if (index == 0) {
                Navigator.pop(context);
                homeProvider.setSidebarExpanded(1);
              } else {
                widget.onConfirm();
              }
            },
            child: AnimatedScale(
              scale: hasFocus ? 1.03 : 1.0,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              curve: Curves.easeOut,
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 150),
                width: 112,
                height: 40,
                alignment: Alignment.center,
                child: TvGlassSurface(
                  highlighted: hasFocus,
                  borderWidth: hasFocus ? 2 : 1,
                  borderRadius: BorderRadius.zero,
                  padding: EdgeInsets.zero,
                  child: SizedBox.expand(
                    child: Center(
                      child: Text(
                        label,
                        style: GoogleFonts.inter(
                          color: hasFocus ? Colors.black : Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )));
  }
}
