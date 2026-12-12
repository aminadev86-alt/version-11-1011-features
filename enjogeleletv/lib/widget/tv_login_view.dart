import 'package:enjogerere/services/tv_presentation.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/widget/tv_glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TvLoginView extends StatefulWidget {
  final String dialCode, number, code;
  final VoidCallback onCountry,onContinue,onBack,onRefresh,onDelete,onClear;
  final ValueChanged<String> onDigit;
  final bool valid;
  final FocusNode? initialFocus;
  final bool otpStage,busy;final String otp,error;
  final VoidCallback? onVerify,onOtpDelete,onOtpClear,onResend,onEditNumber;
  final ValueChanged<String>? onOtpDigit;final ValueChanged<bool>? onPhoneMode;
  const TvLoginView({super.key,required this.dialCode,required this.number,required this.code,
    required this.onCountry,required this.onContinue,required this.onBack,required this.onRefresh,
    this.initialFocus,this.otpStage=false,this.busy=false,this.otp='',this.error='',this.onVerify,this.onOtpDelete,this.onOtpClear,this.onResend,this.onEditNumber,this.onOtpDigit,this.onPhoneMode,required this.onDelete,required this.onClear,required this.onDigit,required this.valid});
  @override State<TvLoginView> createState()=>_TvLoginViewState();
}
class _TvLoginViewState extends State<TvLoginView> {
  bool _phone=false;
  final _digitFocus=FocusNode(debugLabel:'Inline phone keypad');
  @override void dispose(){_digitFocus.dispose();super.dispose();}
  @override void didUpdateWidget(covariant TvLoginView old){super.didUpdateWidget(old);if(old.otpStage!=widget.otpStage||old.busy&&!widget.busy)WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&_phone)_digitFocus.requestFocus();});}
  void _showPhone(bool value) {
    setState(()=>_phone=value);widget.onPhoneMode?.call(value);
    WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted)(value?_digitFocus:widget.initialFocus)?.requestFocus();});
  }
  @override Widget build(BuildContext context) {
    return PopScope(canPop:!_phone,onPopInvokedWithResult:(didPop,result){if(!didPop){if(widget.otpStage)widget.onEditNumber?.call();else _showPhone(false);}},child:Scaffold(backgroundColor:const Color(0xff0b2a56),body:DecoratedBox(decoration:const BoxDecoration(
      gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xff0e2b5b),Color(0xff091b39),Color(0xff31374c)])),
      child:SafeArea(child:Padding(
      padding:EdgeInsets.symmetric(horizontal:36,vertical:MediaQuery.sizeOf(context).height*.05),child:Column(children:[
        Row(children:[TvActionButton(label:'Back',icon:Icons.arrow_back_rounded,onPressed:()=>_phone?(widget.otpStage?widget.onEditNumber?.call():_showPhone(false)):widget.onBack()),
          const Spacer(),Image.asset('assets/images/appicon.png',width:76,height:30,fit:BoxFit.contain)]),
        Expanded(child:Row(children:[Expanded(child:Center(child:AspectRatio(aspectRatio:16/9,child:LayoutBuilder(builder:(context,bounds)=>Stack(children:[
          Positioned.fill(child:Image.asset(MediaQuery.disableAnimationsOf(context)?'assets/images/phone-scanning-qr-still.png':'assets/images/phone-scanning-qr.gif',
            key:const ValueKey('tv-qr-scan-illustration'),fit:BoxFit.contain,excludeFromSemantics:true)),
          Positioned(left:bounds.maxWidth*.238,top:bounds.maxHeight*.248,width:bounds.maxWidth*.235,height:bounds.maxHeight*.405,
            child:Semantics(label:'TV activation QR',image:true,child:ColoredBox(color:Colors.white,child:QrImageView(
              key:const ValueKey('tv-activation-qr'),data:widget.code.trim().isEmpty
                ? 'https://enjogerere.com/tvactivate'
                : Uri.https('enjogerere.com','/tvactivate',{'code':widget.code.trim()}).toString(),padding:const EdgeInsets.all(10),backgroundColor:Colors.white)))),
          Positioned(left:bounds.maxWidth*.225,top:bounds.maxHeight*.66,width:bounds.maxWidth*.27,height:bounds.maxHeight*.075,
            child:ColoredBox(color:const Color(0xff061634),child:Center(child:widget.code.isEmpty
              ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white))
              : FittedBox(fit:BoxFit.scaleDown,child:Text(widget.code,key:const ValueKey('tv-activation-code'),
                style:GoogleFonts.inter(color:Colors.white,fontSize:22,fontWeight:FontWeight.w500,letterSpacing:5)))))),
        ]))))),AnimatedContainer(duration:MediaQuery.disableAnimationsOf(context)?Duration.zero:const Duration(milliseconds:220),curve:Curves.easeOutCubic,width:0,child:ClipRect(child:OverflowBox(alignment:Alignment.centerRight,minWidth:(MediaQuery.sizeOf(context).width*.34).clamp(260.0,340.0),maxWidth:(MediaQuery.sizeOf(context).width*.34).clamp(260.0,340.0),child:SizedBox(width:(MediaQuery.sizeOf(context).width*.34).clamp(260.0,340.0),child:_phone?_phonePanel(context):null))))])),
        Text(TvPresentationScope.of(context)?.label('login.camera_hint','Use your phone camera to connect your TV') ?? 'Use your phone camera to connect your TV',
          style:GoogleFonts.inter(color:Colors.white,fontSize:16,fontWeight:FontWeight.w500)),
        const SizedBox(height:6),
        Text(TvPresentationScope.of(context)?.label('login.approval_hint','Continue in Enjogerere on your phone') ?? 'Continue in Enjogerere on your phone',
          style:GoogleFonts.inter(color:Colors.white60,fontSize:12)),
        Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          // Phone-number login is intentionally unavailable for this release.
          // Re-enable only through a separately approved admin-controlled feature.
          TvActionButton(label:'Refresh code',iconOnly:true,icon:Icons.refresh_rounded,
            focusNode:widget.initialFocus,autofocus:true,onPressed:widget.onRefresh),
        ]),
      ]))))));
  }
  Widget _phonePanel(BuildContext context){
    final digits=widget.otpStage?widget.otp:widget.number;
    final height=MediaQuery.textScalerOf(context).scale(14)>17?44.0:36.0;
    Widget action(String label,VoidCallback? onPressed,{FocusNode? focus})=>SizedBox(height:height,child:TvActionButton(label:label,focusNode:focus,revealOnFocus:true,onPressed:onPressed));
    return SingleChildScrollView(padding:const EdgeInsets.fromLTRB(16,8,12,8),child:FocusTraversalGroup(policy:ReadingOrderTraversalPolicy(),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
      Text(widget.otpStage?'Enter verification code':'Mobile number',style:GoogleFonts.inter(color:Colors.white,fontSize:19,fontWeight:FontWeight.w600)),
      const SizedBox(height:10),
      if(!widget.otpStage)Align(alignment:Alignment.centerLeft,child:action(widget.dialCode.isEmpty?'Country':widget.dialCode,widget.busy?null:widget.onCountry)),
      Container(key:const ValueKey('tv-inline-phone-value'),constraints:const BoxConstraints(minHeight:32),padding:const EdgeInsets.symmetric(vertical:4),child:Text(digits.isEmpty?(widget.otpStage?'— — — — — —':'Enter number'):digits,style:GoogleFonts.inter(color:Colors.white,fontSize:22,letterSpacing:widget.otpStage?6:2))),
      if(widget.error.isNotEmpty)Text(widget.error,maxLines:3,style:GoogleFonts.inter(color:const Color(0xffffb4a9),fontSize:12)),
      for(final row in const [['1','2','3'],['4','5','6'],['7','8','9'],['Clear','0','Delete']])Row(children:[for(final key in row)Expanded(child:Padding(padding:const EdgeInsets.all(2),child:action(key,widget.busy?null:(){
        if(key=='Clear'){(widget.otpStage?widget.onOtpClear:widget.onClear)?.call();}
        else if(key=='Delete'){(widget.otpStage?widget.onOtpDelete:widget.onDelete)?.call();}
        else if(widget.otpStage){widget.onOtpDigit?.call(key);}else{widget.onDigit(key);}
      },focus:key=='1'?_digitFocus:null)))]),
      if(widget.busy)const Padding(padding:EdgeInsets.all(8),child:LinearProgressIndicator())
      else action(widget.otpStage?'Verify code':'Continue',widget.otpStage?(digits.length==6?widget.onVerify:null):(widget.valid?widget.onContinue:null)),
      if(widget.otpStage)Row(children:[Expanded(child:action('Edit number',widget.busy?null:widget.onEditNumber)),Expanded(child:action('Resend',widget.busy?null:widget.onResend))]),
    ])));
  }
}
