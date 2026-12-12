import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CustomTVKeyboard extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onSubmit;
  final FocusNode keyboardFocusNode;

  const CustomTVKeyboard({
    super.key,
    required this.controller,
    required this.onSubmit,
    required this.keyboardFocusNode,
  });

  @override
  State<CustomTVKeyboard> createState() => _CustomTVKeyboardState();
}

class _CustomTVKeyboardState extends State<CustomTVKeyboard> {
  final List<List<String>> _keyboardLayout = [
    ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J'],
    ['K', 'L', 'M', 'N', 'O', 'P', 'Q', 'R', 'S', 'T'],
    ['U', 'V', 'W', 'X', 'Y', 'Z', '0', '1', '2', '3'],
    ['4', '5', '6', '7', '8', '9', ' ', '⌫', 'CLR', 'GO'],
  ];

  int _focusedRow = 0;
  int _focusedCol = 0;

  @override
  void initState() {
    super.initState();
    widget.keyboardFocusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    widget.keyboardFocusNode.removeListener(_onFocusChange);
    super.dispose();
  }

  void _onFocusChange() {
    if (widget.keyboardFocusNode.hasFocus) {
      setState(() {});
    }
  }

  void _handleKey(String key) {
    if (key == '⌫') {
      // Backspace
      if (widget.controller.text.isNotEmpty) {
        widget.controller.text = widget.controller.text
            .substring(0, widget.controller.text.length - 1);
      }
    } else if (key == 'CLR') {
      // Clear all
      widget.controller.clear();
    } else if (key == 'GO') {
      // Submit
      widget.onSubmit();
    } else {
      // Append character
      widget.controller.text += key;
    }
    widget.controller.selection =
        TextSelection.collapsed(offset: widget.controller.text.length);
  }

  KeyEventResult _handleKeyboardKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _focusedRow = (_focusedRow - 1).clamp(0, _keyboardLayout.length - 1);
      });
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _focusedRow = (_focusedRow + 1).clamp(0, _keyboardLayout.length - 1);
      });
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      setState(() {
        _focusedCol =
            (_focusedCol - 1).clamp(0, _keyboardLayout[_focusedRow].length - 1);
      });
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowRight) {
      setState(() {
        _focusedCol =
            (_focusedCol + 1).clamp(0, _keyboardLayout[_focusedRow].length - 1);
      });
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter) {
      _handleKey(_keyboardLayout[_focusedRow][_focusedCol]);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: widget.keyboardFocusNode,
      onKeyEvent: _handleKeyboardKey,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.8),
          borderRadius: BorderRadius.zero,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _keyboardLayout.asMap().entries.map((rowEntry) {
            final rowIndex = rowEntry.key;
            final row = rowEntry.value;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: row.asMap().entries.map((colEntry) {
                final colIndex = colEntry.key;
                final key = colEntry.value;
                final isFocused = rowIndex == _focusedRow &&
                    colIndex == _focusedCol &&
                    widget.keyboardFocusNode.hasFocus;

                return Container(
                  margin: const EdgeInsets.all(2),
                  child: ElevatedButton(
                    onPressed: () => _handleKey(key),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          isFocused ? Colors.blue : Colors.grey[800],
                      foregroundColor: Colors.white,
                      minimumSize: const Size(40, 40),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                    ),
                    child: Text(
                      key,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              }).toList(),
            );
          }).toList(),
        ),
      ),
    );
  }
}
