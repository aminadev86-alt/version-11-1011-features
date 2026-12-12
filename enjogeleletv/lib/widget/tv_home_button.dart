import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/color.dart';
import '../pages/home.dart';

class TvHomeButton extends StatefulWidget {
  const TvHomeButton({super.key});

  @override
  State<TvHomeButton> createState() => _TvHomeButtonState();
}

class _TvHomeButtonState extends State<TvHomeButton> {
  final FocusNode _node = FocusNode();
  bool _isFocused = false;

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _node,
      onFocusChange: (focus) {
        setState(() {
          _isFocused = focus;
        });
      },
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            (event.logicalKey == LogicalKeyboardKey.select ||
             event.logicalKey == LogicalKeyboardKey.enter)) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const Home(pageName: '')),
            (route) => false,
          );
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: () {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const Home(pageName: '')),
            (route) => false,
          );
        },
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _isFocused ? colorPrimary : Colors.black45,
            shape: BoxShape.circle,
            border: Border.all(
              color: _isFocused ? Colors.white : Colors.white24,
              width: 1.5,
            ),
          ),
          child: Icon(
            Icons.home_rounded,
            color: _isFocused ? Colors.black : Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }
}
