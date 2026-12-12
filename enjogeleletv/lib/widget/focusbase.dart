import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'package:enjogerere/widget/tv_focus_highlight.dart';
import 'package:flutter/services.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:flutter/material.dart';

class FocusBase extends StatefulWidget {
  final VoidCallback? onPressed;
  final ValueChanged<bool>? onFocus;
  final Widget child;
  final Color? focusColor;
  final int? shape;
  final FocusNode? focusNode; // ✅ allow external focus
  final bool autofocus;

  const FocusBase({
    super.key,
    this.onPressed,
    this.onFocus,
    this.focusColor,
    this.shape,
    this.focusNode,
    this.autofocus = false,
    required this.child,
  });

  @override
  State<FocusBase> createState() => _FocusBaseState();
}

class _FocusBaseState extends State<FocusBase> {
  late FocusNode _node;bool _disposed=false;

  @override
  void initState() {
    super.initState();
    _node = widget.focusNode ?? FocusNode();
    _node.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant FocusBase oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      _node.removeListener(_handleFocusChange);
      if (oldWidget.focusNode == null) _node.dispose();
      _node = widget.focusNode ?? FocusNode();
      _node.addListener(_handleFocusChange);
    }
  }

  void _handleFocusChange() {
    if(_disposed||!mounted)return;
    widget.onFocus?.call(_node.hasFocus);
    if (_node.hasFocus && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed && mounted && _node.hasFocus && ModalRoute.of(context)?.isCurrent!=false)
          Scrollable.ensureVisible(context,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 120),
              alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
      });
    }
    if (mounted) setState(() {}); // ✅ controlled rebuild
  }

  @override
  void dispose() {
    _disposed=true;
    _node.removeListener(_handleFocusChange);
    if (widget.focusNode == null) {
      _node.dispose(); // ✅ only dispose internal node
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasFocus = _node.hasFocus;

    return Focus(
        canRequestFocus: false,
        onKeyEvent: (_, event) {
          if(event is KeyRepeatEvent&&(isTvActivate(event.logicalKey)||isTvBack(event.logicalKey)))return KeyEventResult.handled;
          return KeyEventResult.ignored;
        },
        child: AnimatedScale(
          scale: 1.0, // scale up on focus instead of shrinking on unfocus
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          child: RawMaterialButton(
            autofocus: widget.autofocus,
            focusNode: _node,
            onPressed: widget.onPressed,
            focusColor:
                widget.shape == 1 ? transparentColor : widget.focusColor,
            padding: const EdgeInsets.all(1),
            constraints: const BoxConstraints(minHeight: 0),
            shape: widget.shape == 1
                ? CircleBorder(
                    side: BorderSide(
                      color: hasFocus ? colorPrimary : transparentColor,
                      width: 2,
                    ),
                  )
                : RoundedRectangleBorder(
                    borderRadius: BorderRadius.zero,
                    side: BorderSide(
                      color: hasFocus ? colorPrimary : transparentColor,
                      width: 2,
                    ),
                  ),
            child: TvFocusHighlight(focused:hasFocus&&widget.onPressed!=null,circular:widget.shape==1,child:widget.child),
          ),
        ));
  }
}
