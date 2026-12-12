import 'package:enjogerere/model/sectionlistmodel.dart' as shelf;
import 'package:enjogerere/widget/tv_focus_highlight.dart';
import 'package:enjogerere/widget/tv_dialog.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/services/tv_artwork_cache.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'package:enjogerere/model/poster_presentation.dart';
// ignore_for_file: deprecated_member_use

import 'package:enjogerere/pages/confirmactiondialog.dart';
import 'package:enjogerere/pages/home.dart';
//import 'package:enjogerere/pages/parentcontroldialog.dart';
import 'package:enjogerere/provider/generalprovider.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/profileprovider.dart';
import 'package:enjogerere/provider/sectiondataprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/widget/mynetworkimg.dart';
// import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:progress_dialog_null_safe/progress_dialog_null_safe.dart';
import 'package:provider/provider.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:sidebarx/sidebarx.dart';

class Settings extends StatefulWidget {
  final SidebarXController controller;
  final Future<void> Function()? clearArtworkCache;
  const Settings({super.key, required this.controller,this.clearArtworkCache});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  int focusedIndex = 0;
  late ProgressDialog prDialog;
  late HomeProvider homeProvider;
  final FocusNode _settingFocusNode = FocusNode();
  late ProfileProvider profileProvider;
  late GeneralProvider generalProvider;
  String? strDeviceToken = "";
  List<_SettingItem> get items => [
        _SettingItem(Icons.label_outline,'vj_tags',(context) async {
          await PosterPresentation.toggleVjTags();
          if (mounted) setState(() {});
        }),
        _SettingItem(Icons.cleaning_services_outlined,'clear_cache',(context) async {
          if(_clearingCache)return;
          _clearingCache=true;
          try{if(widget.clearArtworkCache!=null){await widget.clearArtworkCache!();}else{await DefaultCacheManager().emptyCache();await TvArtworkCache.instance.emptyCache();PaintingBinding.instance.imageCache.clear();}
            if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:const Text('Cache cleared')));}
          catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_copy('settings.cache.failed','Could not clear the cache. Try again.'))));}
          finally{_clearingCache=false;}
        }),
        _SettingItem(
          Icons.power_settings_new,
          "logout",
          (context) async {
            final homeProvider =
                Provider.of<HomeProvider>(context, listen: false);
            final profileProvider =
                Provider.of<ProfileProvider>(context, listen: false);
            homeProvider.setSidebarExpanded(2);
            await _showSettingsDialog<void>((_)=>ConfirmActionDialog(
                      icon: Icons.logout,
                      subtitle: "logout_subtitle",
                      title: "logout_title",
                      onConfirm: () async {
                        SectionDataProvider sectionDataProvider =
                            Provider.of<SectionDataProvider>(context,
                                listen: false);

                        // Start server revocation, but do not make offline sign-out wait.
                        unawaited(ApiService().logoutResponse("")
                            .timeout(const Duration(seconds: 3))
                            .then<void>((_) {}, onError: (Object _, StackTrace __) {}));
                        await Utils.setUserId(null);
                        await homeProvider.updateSideMenu();
                        profileProvider.clearProvider();
                        homeProvider.clearLoadedData();
                        sectionDataProvider.clearLoadedData();

                        if (!context.mounted) return;

                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const Home(pageName: ''),
                          ),
                          (route) => false,
                        );
                      },
                    ));
          },
        ),
      ];
  final List<List<String>> keyboardRows = [
    ["A", "B", "C", "D", "E", "F", "G", "H"],
    ["I", "J", "K", "L", "M", "N", "O", "P"],
    ["Q", "R", "S", "T", "U", "V", "W", "X"],
    ["Y", "Z", "SPACE", "⇧"],
    ["CLEAR", "⌫"],
    ["SAVE", "CLOSE"],
  ];

  void _leaveSettings(){
    if(profileProvider.editProfile==1){profileProvider.setEditProfile(0);return;}
    final index=homeProvider.homePageIndex;
    if(index>=0){homeProvider.setSelectedTab(index);widget.controller.selectIndex(index);homeProvider.setSidebarExpanded(1);homeProvider.setContentFocusNode();}
    else if(Navigator.canPop(context)){Navigator.pop(context);}
    else {homeProvider.setSidebarExpanded(0);homeProvider.setSidebarFocusNode();}
  }
  bool _dialogOpen=false;
  String _copy(String id,String fallback)=>context.getInheritedWidgetOfExactType<TvPresentationScope>()?.notifier?.active?.label(id,fallback) ?? fallback;
  Future<T?> _showSettingsDialog<T>(WidgetBuilder builder)async{
    if(_dialogOpen)return null;
    _dialogOpen=true;
    try{return await showDialog<T>(context:context,barrierDismissible:false,builder:builder);}
    finally{
      _dialogOpen=false;
      if(mounted){homeProvider.setSidebarExpanded(1);
        WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&ModalRoute.of(context)?.isCurrent!=false)_settingFocusNode.requestFocus();});}
    }
  }

  late final Future<shelf.SectionListModel> _continueWatchingFuture;
  int _resumeIndex=0;
  bool _clearingCache=false;
  bool _restoreQueued=false;
  void _restorePageFocus(){
    if(!mounted||_restoreQueued||_dialogOpen||homeProvider.isSidebarExpanded!=1||!homeProvider.contentFocusNode.hasPrimaryFocus)return;
    _restoreQueued=true;WidgetsBinding.instance.addPostFrameCallback((_){
      _restoreQueued=false;
      if(mounted&&!_dialogOpen&&homeProvider.isSidebarExpanded==1&&homeProvider.contentFocusNode.hasPrimaryFocus&&ModalRoute.of(context)?.isCurrent!=false)_settingFocusNode.requestFocus();
    });
  }

  @override
  void initState() {
    super.initState();
    profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    homeProvider = Provider.of<HomeProvider>(context, listen: false);
    generalProvider = Provider.of<GeneralProvider>(context, listen: false);
    _continueWatchingFuture = (Constant.userID ?? '').trim().isEmpty
        ? Future.value(shelf.SectionListModel(result: <shelf.Result>[]))
        : ApiService().sectionList(0, '1', 1);
    homeProvider.addListener(_restorePageFocus);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if(!mounted||ModalRoute.of(context)?.isCurrent==false)return;
      context.read<ProfileProvider>().getProfile();
      homeProvider.setSidebarExpanded(1);
      _settingFocusNode.requestFocus();
      prDialog = ProgressDialog(context);
      // Kids mode disabled

    });
  }

  Future<void> getData() async {
    debugPrint("userID ===========> ${Constant.userID}");
    if (Constant.userID != null) {
      final profileProvider =
          Provider.of<ProfileProvider>(context, listen: false);
      await profileProvider.getProfile();
    }
    Future.delayed(Duration.zero).then((value) {
      setState(() {
        widget.controller.setExtended(true);
      });
    });
  }

  @override
  void dispose(){homeProvider.removeListener(_restorePageFocus);_settingFocusNode.dispose();super.dispose();}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tvUiColor(context,'background',appBgColor),
      body: SafeArea(
        child: Focus(
          autofocus: true,
          focusNode: _settingFocusNode,
          onFocusChange: (value) {
            profileProvider.setSettingPageFocus(value);
          },
          onKeyEvent: (node, event) {
            if (_dialogOpen||ModalRoute.of(context)?.isCurrent == false)
              return KeyEventResult.ignored;
            if (event is KeyRepeatEvent && !isTvArrow(event.logicalKey))
              return KeyEventResult.handled;

            if (!tvRemotePress(event)) return KeyEventResult.ignored;

            final p = context.read<ProfileProvider>();
            final key = event.logicalKey;

            final int maxIndex = items.length - 1;
            if(p.settingFocusedIndex < -2 || p.settingFocusedIndex > maxIndex)p.setSettingFocusedIndex(p.settingFocusedIndex.clamp(-2,maxIndex));

            if(isTvBack(key)){if(p.editProfile==1)p.setEditProfile(0);else _leaveSettings();return KeyEventResult.handled;}
            if(key==LogicalKeyboardKey.arrowLeft&&p.editProfile!=1&&p.settingFocusedIndex==-2){setState(() => _resumeIndex=(_resumeIndex-1).clamp(0,999));return KeyEventResult.handled;}
            if(key==LogicalKeyboardKey.arrowLeft&&p.editProfile!=1){
              homeProvider.setSidebarExpanded(0);homeProvider.setSidebarFocusNode();return KeyEventResult.handled;
            }
            if (p.editProfile == 1) {
              int row = p.keyboardRow.clamp(0,keyboardRows.length-1);
              int col = p.keyboardCol.clamp(0,keyboardRows[row].length-1);

              /// ▶ OK / ENTER
              if (isTvActivate(key)) {
                _onKeyboardKeyPress(
                  keyboardRows[row][col],
                  p,
                );
                return KeyEventResult.handled;
              }

              if (key == LogicalKeyboardKey.goBack ||
                  key == LogicalKeyboardKey.exit) {
                p.setEditProfile(0);
                return KeyEventResult.handled;
              }

              /// ⬅ LEFT
              if (key == LogicalKeyboardKey.arrowLeft) {
                if (col > 0) {
                  col--;
                }
                p.setKeyboardPosition(row, col);
                return KeyEventResult.handled;
              }

              /// ➡ RIGHT
              if (key == LogicalKeyboardKey.arrowRight) {
                if (col < keyboardRows[row].length - 1) {
                  col++;
                }
                p.setKeyboardPosition(row, col);
                return KeyEventResult.handled;
              }

              /// ⬆ UP
              if (key == LogicalKeyboardKey.arrowUp) {
                if (row > 0) {
                  row--;
                  col = col.clamp(0, keyboardRows[row].length - 1);
                }
                p.setKeyboardPosition(row, col);
                return KeyEventResult.handled;
              }

              /// ⬇ DOWN
              if (key == LogicalKeyboardKey.arrowDown) {
                if (row < keyboardRows.length - 1) {
                  row++;
                  col = col.clamp(0, keyboardRows[row].length - 1);
                }
                p.setKeyboardPosition(row, col);
                return KeyEventResult.handled;
              }
            } else {
              /// ▶ CENTER / OK
              if (isTvActivate(key)) {
                if (p.settingFocusedIndex == -2) {
                  _openResumeItem();
                } else if (p.settingFocusedIndex == -1) {
                  // EDIT BUTTON
                  p.setEditProfile(1);
                  p.setProfileName(p.profileModel.result?.first.fullName ?? "");
                } else {
                  if(items.isNotEmpty)items[p.settingFocusedIndex.clamp(0,maxIndex)].onTap(context);
                }
                return KeyEventResult.handled;
              }

              /// ⬆ UP
              if (key == LogicalKeyboardKey.arrowUp) {
                if (p.settingFocusedIndex >= -1) {
                  // go back to Edit button
                  p.setSettingFocusedIndex(p.settingFocusedIndex-1);
                }
                return KeyEventResult.handled;
              }

              /// ⬇ DOWN
              if (key == LogicalKeyboardKey.arrowRight && p.settingFocusedIndex == -2) { setState(() => _resumeIndex++); return KeyEventResult.handled; }
              if (key == LogicalKeyboardKey.arrowDown &&
                  p.settingFocusedIndex < maxIndex &&
                  items.isNotEmpty) {
                // move from Edit → first setting tile
                p.setSettingFocusedIndex(p.settingFocusedIndex+1);
                return KeyEventResult.handled;
              }
            }

            return KeyEventResult.ignored;
          },
          child: Consumer<ProfileProvider>(
            builder: (context, p, _) {
              if (p.loading) {
                return const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                );
              }

              if (p.editProfile == 1) {
                return _editProfileUI(context, p);
              }

              return _settingsContent(p);
            },
          ),
        ),
      ),
    );
  }


  List<shelf.Data> _resumeEntries = <shelf.Data>[];
  void _openResumeItem() {
    if (_resumeEntries.isEmpty) return;
    final item = _resumeEntries[_resumeIndex.clamp(0, _resumeEntries.length-1)];
    Utils.openDetails(context:context,controller:widget.controller,
      videoId:item.id??0,subVideoType:item.subVideoType??0,
      videoType:item.videoType??0,typeId:item.typeId??0,
      title:item.name,thumbnail:item.thumbnail,landscape:item.landscape);
  }

  Widget _continueWatchingSection(ProfileProvider p) =>
    FutureBuilder<shelf.SectionListModel>(
      future:_continueWatchingFuture,
      builder:(context,snapshot) {
        final entries=<shelf.Data>[
          for(final row in snapshot.data?.result ?? <shelf.Result>[])
            if(row.videoType==Constant.continueWatchType) ...?row.data,
        ];
        _resumeEntries=entries;
        final selected=_resumeIndex.clamp(0, entries.isEmpty?0:entries.length-1);
        return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('Continue Watching',style:GoogleFonts.inter(color:Colors.white,fontSize:21,fontWeight:FontWeight.w600)),
          const SizedBox(height:14),
          if(snapshot.connectionState!=ConnectionState.done)
            const SizedBox(height:95,child:Center(child:CircularProgressIndicator()))
          else if(snapshot.hasError || entries.isEmpty)
            Padding(padding:const EdgeInsets.symmetric(vertical:18),
              child:Text(snapshot.hasError?'Continue Watching is unavailable.':'Start watching a title to see it here.',
                style:GoogleFonts.inter(color:Colors.white60,fontSize:15)))
          else SizedBox(height:158,child:ListView.separated(
            scrollDirection:Axis.horizontal,itemCount:entries.length,
            separatorBuilder:(_,__)=>const SizedBox(width:16),
            itemBuilder:(context,index) {
              final item=entries[index];
              final image=(item.landscapeImg?.isNotEmpty==true?item.landscapeImg:
                item.landscape?.isNotEmpty==true?item.landscape:
                item.thumbnail?.isNotEmpty==true?item.thumbnail:item.portraitImg)??'';
              final focused=p.settingPageFocus&&p.settingFocusedIndex==-2&&selected==index;
              return Semantics(button:true,label:'Resume ${item.name??"title"}',
                focused:focused,child:GestureDetector(
                  onTap:(){setState(()=>_resumeIndex=index);_settingFocusNode.requestFocus();_openResumeItem();},
                  child:TvFocusHighlight(focused:focused,child:Container(width:220,
                    decoration:BoxDecoration(color:const Color(0xff1a2b3e),borderRadius:BorderRadius.circular(12)),
                    clipBehavior:Clip.antiAlias,
                    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                      SizedBox(height:112,width:220,child:image.isEmpty
                        ?const Center(child:Icon(Icons.movie_outlined,size:36,color:Colors.white54))
                        :MyNetworkImage(imageUrl:image,fit:BoxFit.cover,imgWidth:220,imgHeight:112)),
                      Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:9),
                        child:Text(item.name??'Continue watching',maxLines:1,overflow:TextOverflow.ellipsis,
                          style:GoogleFonts.inter(color:Colors.white,fontSize:14,fontWeight:FontWeight.w600))),
                    ])))));
            },
          )),
        ]);
      });

  Widget _settingsContent(ProfileProvider p) {
    final profile=p.profileModel.result?.firstOrNull;
    final name=profile?.fullName?.trim().isNotEmpty==true?profile!.fullName!:'My profile';
    Widget settingCard(_SettingItem item,int index) => Expanded(child:_settingTile(item,index,p));
    return LayoutBuilder(builder:(context,limits) {
      final compact=limits.maxHeight<610;
      return SingleChildScrollView(key:const ValueKey('tv-profile-scroll'),
        padding:EdgeInsets.fromLTRB(44,compact?20:34,44,30),
        child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:1080),
          child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('My Profile',style:GoogleFonts.inter(color:Colors.white,fontSize:27,fontWeight:FontWeight.w700)),
            SizedBox(height:compact?16:24),
            Container(padding:const EdgeInsets.all(18),
              decoration:BoxDecoration(color:const Color(0xff15263a),borderRadius:BorderRadius.circular(16)),
              child:Row(children:[
                ClipOval(child:SizedBox(width:66,height:66,child:profile?.image?.isNotEmpty==true
                  ?MyNetworkImage(imageUrl:profile!.image!,fit:BoxFit.cover,imgWidth:66,imgHeight:66)
                  :const ColoredBox(color:Color(0xff087f91),child:Icon(Icons.person,color:Colors.white,size:38)))),
                const SizedBox(width:18),
                Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text(name,maxLines:1,overflow:TextOverflow.ellipsis,
                    style:GoogleFonts.inter(color:Colors.white,fontSize:23,fontWeight:FontWeight.w700)),
                  if(profile?.mobileNumber?.isNotEmpty==true)
                    Text(profile!.mobileNumber!,style:GoogleFonts.inter(color:Colors.white60,fontSize:13)),
                ])),
                Semantics(button:true,label:'Edit profile',focused:p.settingFocusedIndex==-1&&p.settingPageFocus,
                  child:GestureDetector(onTap:(){p.setSettingFocusedIndex(-1);_settingFocusNode.requestFocus();p.setEditProfile(1);p.setProfileName(profile?.fullName??'');},
                    child:TvFocusHighlight(focused:p.settingFocusedIndex==-1&&p.settingPageFocus,
                      child:Container(padding:const EdgeInsets.symmetric(horizontal:22,vertical:16),
                        decoration:BoxDecoration(color:const Color(0xff24394f),borderRadius:BorderRadius.circular(10)),
                        child:Text('Edit profile',style:GoogleFonts.inter(color:Colors.white,fontSize:16)))))),
              ])),
            SizedBox(height:compact?20:28),
            _continueWatchingSection(p),
            SizedBox(height:compact?20:28),
            Text('Settings',style:GoogleFonts.inter(color:Colors.white,fontSize:21,fontWeight:FontWeight.w600)),
            const SizedBox(height:12),
            Row(children:[settingCard(items[0],0),const SizedBox(width:12),
              settingCard(items[1],1),const SizedBox(width:12),settingCard(items[2],2)]),
          ]))));
    });
  }

  Widget _settingTile(_SettingItem item,int index,ProfileProvider p) {
    final focused=p.settingFocusedIndex==index&&p.settingPageFocus;
    final logout=item.title=='logout';
    final label=switch(item.title){'clear_cache'=>'Clear cache','logout'=>'Sign out',_=>'Show VJ tags'};
    return Semantics(button:true,label:label,focused:focused,
      child:GestureDetector(onTap:(){p.setSettingFocusedIndex(index);_settingFocusNode.requestFocus();item.onTap(context);},
        child:TvFocusHighlight(focused:focused,child:Container(
          constraints:const BoxConstraints(minHeight:82),
          padding:const EdgeInsets.symmetric(horizontal:15,vertical:14),
          decoration:BoxDecoration(color:const Color(0xff1a2b3e),borderRadius:BorderRadius.circular(12)),
          child:Row(children:[
            Icon(item.icon,size:22,color:logout?const Color(0xffff7373):const Color(0xff30d5e9)),
            const SizedBox(width:12),
            Expanded(child:Text(label,maxLines:2,overflow:TextOverflow.ellipsis,
              style:GoogleFonts.inter(color:Colors.white,fontSize:15,fontWeight:FontWeight.w600))),
            if(index==0)ExcludeFocus(child:Switch(value:PosterPresentation.showVjTags,
              onChanged:(_)=>item.onTap(context),activeThumbColor:Colors.white,
              activeTrackColor:const Color(0xff4f7388))),
          ])))));
  }

  Widget _editProfileUI(BuildContext context, ProfileProvider p) {
    return Center(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(), // TV safe
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              /// PROFILE IMAGE
              Container(
                width: 100,
                height: 100,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.redAccent,
                ),
                child: ClipOval(
                  child: p.profileModel.result?.first.image != null
                      ? MyNetworkImage(
                          imageUrl:
                              p.profileModel.result!.first.image.toString(),
                          fit: BoxFit.cover,
                        )
                      : const Icon(Icons.person, color: Colors.white, size: 50),
                ),
              ),

              const SizedBox(height: 8),

              /// INPUT PREVIEW
              Container(
                width: 400,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.white54),
                  ),
                ),
                child: Text(
                  p.editName.isEmpty ? " " : p.editName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    letterSpacing: 1.2,
                  ),
                ),
              ),

              const SizedBox(height: 10),

              /// KEYBOARD
              _tvKeyboard(p),

              const SizedBox(height: 10),

              /// SAVE BUTTON
              // FocusBase(
              //   onFocus: (a) {},
              //   focusColor: Colors.greenAccent,
              //   onPressed: () async {
              //     if (p.editName.trim().isEmpty) return;
              //     if (!prDialog.isShowing()) {
              //       Utils.showProgress(context, prDialog);
              //     }
              //     await p.getUpdateProfile(p.editName);
              //     prDialog.hide();
              //   },
              //   child: Container(
              //     width: 180,
              //     height: 50,
              //     alignment: Alignment.center,
              //     decoration: BoxDecoration(
              //       color:
              //           p.editName.isEmpty ? Colors.grey : Colors.greenAccent,
              //       borderRadius: BorderRadius.zero,
              //     ),
              //     child: const Text(
              //       "Save",
              //       style: TextStyle(
              //         color: Colors.black,
              //         fontSize: 18,
              //         fontWeight: FontWeight.bold,
              //       ),
              //     ),
              //   ),
              // ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tvKeyboard(ProfileProvider p) {
    return _keyboardGrid(p);
  }

  Widget _keyboardGrid(ProfileProvider p) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(keyboardRows.length, (rowIndex) {
        final row = keyboardRows[rowIndex];

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(row.length, (colIndex) {
              final label = row[colIndex];
              final bool isFocused =
                  p.keyboardRow == rowIndex && p.keyboardCol == colIndex;

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _keyboardKey(
                  label: label,
                  isFocused: isFocused,
                  p: p,
                ),
              );
            }),
          ),
        );
      }),
    );
  }

  Widget _keyboardKey({
    required String label,
    required bool isFocused,
    required ProfileProvider p,
  }) {
    return TvFocusHighlight(focused:isFocused,child:Container(
      width: _keyWidth(label),
      height: 45,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isFocused ? white : const Color(0xff203044),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isFocused ? Colors.black : Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    ));
  }

  Future<void> _onKeyboardKeyPress(String label, ProfileProvider p) async {
    switch (label) {
      case "SPACE":
        p.addChar(" ");
        break;
      case "⇧":
        p.toggleCase();
        break;
      case "CLEAR":
        p.clearText();
        break;
      case "⌫":
        p.backspace();
        break;
      case "SAVE":
        if (p.editName.trim().isEmpty) return;
        if (!prDialog.isShowing()) {
          Utils.showProgress(context, prDialog);
        }
        await p.getUpdateProfile("full_name", p.editName);
        if(!mounted)return;
        if(p.successNameModel.status==200)context.read<SectionDataProvider>().retirePromotionalBanner();
        prDialog.hide();
        break;
      case "CLOSE":
        p.setEditProfile(0);
        p.setKeyboardPosition(0, 0);
        break;
      default:
        p.addChar(label);
    }
  }

  double _keyWidth(String label) {
    switch (label) {
      case "SPACE":
        return 285;
      case "CLEAR":
        return 350;
      case "⌫":
        return 80;
      case "⇧":
        return 50;
      case "SAVE":
      case "CLOSE":
        return 100;
      default:
        return 50; // normal letter key
    }
  }
}

// ---------------------------------------------------------------------------
// MODEL
// ---------------------------------------------------------------------------

class _SettingItem {
  final IconData icon;
  final String title;
  final Function onTap;

  _SettingItem(this.icon, this.title, this.onTap);
}

