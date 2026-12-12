import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/tv_remote_keys.dart';
import 'tv_focus_highlight.dart';

/// One focus owner for the complete target, including pointer and semantics.
class TvFocusTile extends StatefulWidget {
  final String label;final FocusNode? focusNode;final bool autofocus,revealOnFocus;
  final VoidCallback? onPressed;final ValueChanged<bool>? onFocusChange;
  final Widget Function(BuildContext,bool) builder;
  const TvFocusTile({super.key,required this.label,required this.builder,this.focusNode,
    this.autofocus=false,this.revealOnFocus=false,this.onPressed,this.onFocusChange});
  @override State<TvFocusTile> createState()=>_TvFocusTileState();
}
class _TvFocusTileState extends State<TvFocusTile> {
  final _owned=FocusNode(debugLabel:'TV action');
  FocusNode get _node=>widget.focusNode??_owned;
  bool _focused=false,_disposed=false;int _focusEpoch=0;
  void _activate(){
    if(_disposed||!mounted||widget.onPressed==null||ModalRoute.of(context)?.isCurrent==false)return;
    _node.requestFocus();widget.onPressed!();
  }
  @override void didUpdateWidget(covariant TvFocusTile old){
    super.didUpdateWidget(old);if(old.focusNode!=widget.focusNode)_focused=_node.hasFocus;
  }
  @override void dispose(){_disposed=true;_owned.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Focus(canRequestFocus:false,
    onKeyEvent:(_,event)=>event is KeyRepeatEvent&&isTvActivate(event.logicalKey)?KeyEventResult.handled:KeyEventResult.ignored,
    child:FocusableActionDetector(focusNode:_node,autofocus:widget.autofocus,enabled:widget.onPressed!=null,
      shortcuts:const {
        SingleActivator(LogicalKeyboardKey.select,includeRepeats:false):ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.enter,includeRepeats:false):ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.numpadEnter,includeRepeats:false):ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space,includeRepeats:false):ActivateIntent(),
      },actions:{ActivateIntent:CallbackAction<ActivateIntent>(onInvoke:(_){_activate();return null;})},
      onFocusChange:(value){
        if(_disposed||!mounted||_focused==value)return;
        final epoch=++_focusEpoch;setState(()=>_focused=value);widget.onFocusChange?.call(value);
        if(value&&widget.revealOnFocus)WidgetsBinding.instance.addPostFrameCallback((_){
          if(!_disposed&&mounted&&epoch==_focusEpoch&&_node.hasFocus&&ModalRoute.of(context)?.isCurrent!=false)
            Scrollable.ensureVisible(context,duration:MediaQuery.disableAnimationsOf(context)?Duration.zero:const Duration(milliseconds:120),
              alignmentPolicy:ScrollPositionAlignmentPolicy.explicit,alignment:.35);
        });
      },
      child:Semantics(button:true,label:widget.label,focused:_focused,enabled:widget.onPressed!=null,
        onTap:widget.onPressed==null?null:_activate,child:ExcludeSemantics(child:GestureDetector(
          onTap:widget.onPressed==null?null:_activate,child:TvFocusHighlight(focused:_focused&&widget.onPressed!=null,
            child:ExcludeFocus(child:widget.builder(context,_focused))))))));
}
