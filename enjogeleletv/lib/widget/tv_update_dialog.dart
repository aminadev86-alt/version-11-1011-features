import 'dart:io';
import 'package:flutter/material.dart';
import '../services/tv_app_updates.dart';
import 'tv_dialog.dart';
import 'tv_action_button.dart';
class TvUpdateDialog extends StatefulWidget {
  const TvUpdateDialog({super.key});
  @override State<TvUpdateDialog> createState()=>_TvUpdateDialogState();
}
class _TvUpdateDialogState extends State<TvUpdateDialog>{
  final updater=TvAppUpdates.instance;
  TvUpdateRelease? release;File? apk;bool busy=true;double? progress;
  String status='Checking for updates…';
  @override void initState(){super.initState();_check();}
  Future<void> _check()async {try{final value=await updater.check();if(mounted)setState((){release=value;
    status=value==null?'No newer published update is available.':'Version ${value.versionName} · build ${value.versionCode}\n${value.notes}';busy=false;});}
    catch(_){if(mounted)setState((){busy=false;status='Could not check for updates. Try again later.';});}}
  Future<void> _download()async{setState((){busy=true;status='Downloading update…';});
    try{final file=await updater.download(release!,(value){if(mounted)setState(()=>progress=value);});
      if(mounted)setState((){apk=file;busy=false;status='Download verified. Ready to install.';});}
    catch(_){if(mounted)setState((){busy=false;status='Download failed or could not be verified. Please retry.';});}}
  Future<void> _install()async{try{final result=await updater.install(apk!,release!);
    if(mounted)setState(()=>status=result=='permission_required'?'Allow updates from this app in Android Settings, then choose Install again.':'Confirm the update in Android’s installer.');}
    catch(_){if(mounted)setState(()=>status='Android could not verify or open this update. Your installed app is unchanged.');}}
  @override Widget build(BuildContext context)=>TvDialogShell(title:const Text('App updates'),
    content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[Text(status),
      if(busy)...[const SizedBox(height:16),LinearProgressIndicator(value:progress)] ]),
    actions:[if(!busy&&release!=null)TvActionButton(label:apk==null?'Download update':'Install update',onPressed:apk==null?_download:_install),
      TvActionButton(autofocus:true,label:'Close',onPressed:()=>Navigator.pop(context))]);
}
