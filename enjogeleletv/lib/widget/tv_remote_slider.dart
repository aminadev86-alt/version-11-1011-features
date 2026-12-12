import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/tv_remote_keys.dart';
import 'tv_focus_highlight.dart';

/// Horizontal adjustment with optimistic local values; vertical keys traverse.
class TvRemoteSlider extends StatefulWidget {
  final String label;final double value,min,max;final int divisions;
  final ValueChanged<double> onChanged;final FocusNode? focusNode;final bool autofocus;
  const TvRemoteSlider({super.key,required this.label,required this.value,required this.min,
    required this.max,required this.divisions,required this.onChanged,this.focusNode,this.autofocus=false});
  @override State<TvRemoteSlider> createState()=>_TvRemoteSliderState();
}
class _TvRemoteSliderState extends State<TvRemoteSlider> {
  final _internal=FocusNode(debugLabel:'TV picture adjuster');
  FocusNode get _node=>widget.focusNode??_internal;
  bool _focused=false;late double _value;
  bool get _valid=>widget.min.isFinite&&widget.max.isFinite&&widget.value.isFinite&&widget.max>widget.min&&widget.divisions>0;
  double _clamp(double value)=>_valid?value.clamp(widget.min,widget.max).toDouble():0;
  @override void initState(){super.initState();_value=_clamp(widget.value);}
  @override void didUpdateWidget(covariant TvRemoteSlider old){super.didUpdateWidget(old);
    if(old.value!=widget.value||old.min!=widget.min||old.max!=widget.max||old.divisions!=widget.divisions)_value=_clamp(widget.value);
    if(old.focusNode!=widget.focusNode)_focused=_node.hasFocus;
  }
  double next(int direction)=>_valid?_clamp(_value+direction*(widget.max-widget.min)/widget.divisions):0;
  void _change(double value){if(!_valid||!mounted)return;final nextValue=_clamp(value);if(nextValue==_value)return;
    setState(()=>_value=nextValue);widget.onChanged(nextValue);}
  void adjust(int direction)=>_change(next(direction));
  @override void dispose(){_internal.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Focus(focusNode:_node,autofocus:widget.autofocus,canRequestFocus:_valid,
    onFocusChange:(value){if(mounted&&_focused!=value)setState(()=>_focused=value);},
    onKeyEvent:(_,event){
      if(ModalRoute.of(context)?.isCurrent==false||!_valid)return KeyEventResult.ignored;
      if(!tvRemotePress(event))return event is KeyRepeatEvent&&isTvActivate(event.logicalKey)?KeyEventResult.handled:KeyEventResult.ignored;
      if(event.logicalKey==LogicalKeyboardKey.arrowLeft||event.logicalKey==LogicalKeyboardKey.arrowRight){
        adjust(event.logicalKey==LogicalKeyboardKey.arrowLeft?-1:1);return KeyEventResult.handled;}
      if(isTvActivate(event.logicalKey)){_node.focusInDirection(TraversalDirection.down);return KeyEventResult.handled;}
      return KeyEventResult.ignored;
    },child:Semantics(label:widget.label,slider:true,focused:_focused,enabled:_valid,
      value:_value.toStringAsFixed(2),increasedValue:next(1).toStringAsFixed(2),decreasedValue:next(-1).toStringAsFixed(2),
      onIncrease:_valid?()=>adjust(1):null,onDecrease:_valid?()=>adjust(-1):null,
      child:ExcludeSemantics(child:TvFocusHighlight(focused:_focused&&_valid,
        child:ExcludeFocus(child:Slider(value:_value,min:_valid?widget.min:0,max:_valid?widget.max:1,
          divisions:_valid?widget.divisions:null,onChanged:_valid?_change:null))))));
}
