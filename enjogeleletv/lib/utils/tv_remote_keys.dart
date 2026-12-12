import 'package:flutter/services.dart';

bool isTvArrow(LogicalKeyboardKey key) =>
    key == LogicalKeyboardKey.arrowUp ||
    key == LogicalKeyboardKey.arrowDown ||
    key == LogicalKeyboardKey.arrowLeft ||
    key == LogicalKeyboardKey.arrowRight;
bool tvRemotePress(KeyEvent event) =>
    event is KeyDownEvent ||
    (event is KeyRepeatEvent && isTvArrow(event.logicalKey));

bool isTvConfirm(LogicalKeyboardKey key) => key == LogicalKeyboardKey.enter ||
    key == LogicalKeyboardKey.numpadEnter || key == LogicalKeyboardKey.select;
bool isTvActivate(LogicalKeyboardKey key) => isTvConfirm(key) || key == LogicalKeyboardKey.space;
bool isTvBack(LogicalKeyboardKey key) => key == LogicalKeyboardKey.goBack ||
    key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.exit;

/// Null means the boundary owner must handle traversal, never wrap a row.
int? tvGridDestination({required int index,required int count,required int columns,
  required LogicalKeyboardKey direction}) {
  if(count<=0||columns<=0)return null;
  final i=index.clamp(0,count-1),row=i~/columns,col=i%columns;
  if(direction==LogicalKeyboardKey.arrowLeft)return col==0?null:i-1;
  if(direction==LogicalKeyboardKey.arrowRight)return col==columns-1||i+1>=count?null:i+1;
  if(direction==LogicalKeyboardKey.arrowUp)return row==0?null:i-columns;
  if(direction==LogicalKeyboardKey.arrowDown){final next=(row+1)*columns;return next>=count?null:(next+col).clamp(0,count-1);}
  return null;
}
