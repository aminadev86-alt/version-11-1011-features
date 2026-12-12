import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'package:flutter/services.dart';
import 'package:enjogerere/provider/profileprovider.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class TvAccountAccess extends StatefulWidget {
  const TvAccountAccess({super.key});
  @override State<TvAccountAccess> createState()=>_TvAccountAccessState();
}
class _TvAccountAccessState extends State<TvAccountAccess> {
  final FocusNode _backFocus=FocusNode();
  final FocusNode _primaryFocus=FocusNode();
  final FocusNode _refreshFocus=FocusNode();
  @override void dispose(){_backFocus.dispose();_primaryFocus.dispose();_refreshFocus.dispose();super.dispose();}
  void _back(){
    final home=context.read<HomeProvider>();
    if(Navigator.canPop(context)){Navigator.pop(context);}
    else{home.setSidebarExpanded(0);home.setSidebarFocusNode();}
  }
  @override void initState(){
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)context.read<ProfileProvider>().getProfile();});
  }
  String _expiry(String? raw){
    final date=DateTime.tryParse(raw??'');
    if(date==null)return '';
    const months=['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${date.day} ${months[date.month-1]} ${date.year}';
  }

  void _membershipDialog(String action)=>showDialog<void>(
    context:context,builder:(dialog)=>AlertDialog(
      title:Text(action),
      content:const Text('Manage your membership in Enjogerere on your phone.'),
      actions:[TextButton(autofocus:true,onPressed:()=>Navigator.pop(dialog),child:const Text('OK'))]));

  @override Widget build(BuildContext context)=>Scaffold(
    backgroundColor:tvUiColor(context,'background',const Color(0xff080f18)),
    body:SafeArea(child:Focus(
      onKeyEvent:(_,event){
        if(event is! KeyDownEvent)return KeyEventResult.ignored;
        if(isTvBack(event.logicalKey)){_back();return KeyEventResult.handled;}
        return KeyEventResult.ignored;
      },
      child:Consumer<ProfileProvider>(builder:(context,p,_){
        final account=p.profileModel.result?.firstOrNull;
        final active=account?.isBuy==1;
        final plan=(account?.packageName??'').trim();
        final monthly=active&&plan.toLowerCase()=='monthly';
        final expiry=_expiry(account?.expiryDate);
        final action=active?'Upgrade':'Subscribe';
        if(p.loading)return const Center(child:CircularProgressIndicator());
        return LayoutBuilder(builder:(context,space){
          final compact=space.maxHeight<610;
          return Padding(padding:EdgeInsets.fromLTRB(48,compact?14:22,48,18),
            child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              FocusTraversalGroup(policy:OrderedTraversalPolicy(),child:FocusTraversalOrder(
                order:const NumericFocusOrder(0),
                child:TvActionButton(label:'Back',icon:Icons.arrow_back,onPressed:_back))),
              const SizedBox(height:12),
              Expanded(child:SingleChildScrollView(child:Center(child:ConstrainedBox(
                constraints:const BoxConstraints(maxWidth:1040),
                child:TvConfiguredSections(page:'account',sections:{
                  'membership':Container(
                    decoration:BoxDecoration(
                      gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
                        colors:[Color(0xff173b57),Color(0xff10273b),Color(0xff091622)]),
                      borderRadius:BorderRadius.circular(22),
                      border:Border.all(color:const Color(0xff237e98),width:1)),
                    padding:EdgeInsets.all(compact?24:36),
                    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                      Row(children:[
                        const Icon(Icons.workspace_premium_outlined,color:Color(0xff4be0f1),size:32),
                        const SizedBox(width:14),
                        Text('ENJOGERERE MEMBERSHIP',style:GoogleFonts.inter(
                          color:const Color(0xffa8eaf2),fontSize:15,fontWeight:FontWeight.w700,letterSpacing:1.4)),
                      ]),
                      SizedBox(height:compact?14:22),
                      Text(monthly?'Your entertainment, on the big screen':
                        'Bring Enjogerere to your TV',
                        style:GoogleFonts.inter(color:Colors.white,
                          fontSize:compact?29:36,fontWeight:FontWeight.w700,height:1.15)),
                      const SizedBox(height:10),
                      Text(monthly?'Your Monthly membership includes TV viewing.':
                        'Enjoy your favourite movies and series on TV with a Monthly membership.',
                        style:GoogleFonts.inter(color:const Color(0xffc0d2de),fontSize:16,height:1.4)),
                      SizedBox(height:compact?18:26),
                      Container(width:double.infinity,padding:const EdgeInsets.all(20),
                        decoration:BoxDecoration(color:const Color(0x88101c2d),
                          borderRadius:BorderRadius.circular(14),
                          border:Border.all(color:const Color(0xff35546b))),
                        child:Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
                          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                            Text(active?'YOUR CURRENT PLAN':'MEMBERSHIP',
                              style:GoogleFonts.inter(color:const Color(0xff8eafc2),
                                fontSize:12,letterSpacing:1.2,fontWeight:FontWeight.w700)),
                            const SizedBox(height:7),
                            Text(active&&plan.isNotEmpty?plan.toUpperCase():'MONTHLY',
                              style:GoogleFonts.inter(color:Colors.white,fontSize:27,fontWeight:FontWeight.w700)),
                            const SizedBox(height:5),
                            Text(monthly?'TV access active':active?'Active · Phone access':'Monthly unlocks TV access',
                              style:GoogleFonts.inter(color:const Color(0xff69e0d4),fontSize:14)),
                            if(expiry.isNotEmpty)...[
                              const SizedBox(height:5),
                              Text('Expires $expiry',style:GoogleFonts.inter(color:Colors.white70,fontSize:13)),
                            ],
                          ])),
                          const SizedBox(width:18),
                          if(account!=null&&!monthly)
                            FocusTraversalOrder(order:const NumericFocusOrder(1),
                              child:TvActionButton(label:action,icon:Icons.arrow_forward,
                                onPressed:()=>_membershipDialog(action)))
                          else const Icon(Icons.verified_rounded,color:Color(0xff56d8e9),size:38),
                        ])),
                      const SizedBox(height:16),
                      Row(children:[
                        const Icon(Icons.info_outline,color:Color(0xffa5c0d0),size:19),
                        const SizedBox(width:9),
                        Expanded(child:Text('Membership changes are managed securely on your phone.',
                          style:GoogleFonts.inter(color:Colors.white70,fontSize:13))),
                      ]),
                    ])),
                  'management':Padding(padding:const EdgeInsets.only(top:18),
                    child:FocusTraversalOrder(order:const NumericFocusOrder(2),
                      child:TvActionButton(label:'Refresh membership',icon:Icons.refresh,
                        onPressed:()=>p.getProfile()))),
                }),
              )))),
            ]));
        });
      }),
    )),
  );
}
