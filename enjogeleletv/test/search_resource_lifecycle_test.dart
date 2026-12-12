import 'dart:async';
import 'package:enjogerere/model/searchmodel.dart';
import 'package:enjogerere/provider/tv_search_controller.dart';
import 'package:flutter_test/flutter_test.dart';
SearchModel result(int id)=>SearchModel(status:200,result:[Result(id:id,videoType:1,name:'Result')]);
void main(){
 test('rapid edits dispatch only active plus newest query; no overlapping response parsing',()async{
   final first=Completer<SearchModel>();final calls=<String>[];
   var active=0,peak=0;
   final c=TvSearchController(load:(query,page)async{
     calls.add(query);active++;if(active>peak)peak=active;
     try{return query=='first'?await first.future:result(2);}finally{active--;}
   });
   final requests=<Future<void>>[c.search('first')];
   for(var i=0;i<40;i++){c.prepareQuery('query$i');requests.add(c.search('query$i'));}
   expect(calls,['first']);first.complete(result(1));await Future.wait(requests);
   expect(calls,['first','query39']);expect(peak,1);
   expect(c.lastQuery,'query39');expect(c.searchModel.result!.single.id,2);c.dispose();
 });
 test('leaving Search releases result graph and prevents queued or late work repopulating it',()async{
   final first=Completer<SearchModel>();final calls=<String>[];
   final c=TvSearchController(load:(query,page){calls.add(query);return first.future;});
   final a=c.search('first'),b=c.search('second');c.releasePage();
   expect(c.searchModel.result,isNull);first.complete(result(1));await Future.wait([a,b]);
   expect(calls,['first']);expect(c.searchModel.result,isNull);expect(c.loading,isFalse);c.dispose();
 });
 test('disposed provider neither dispatches waiting work nor notifies late results',()async{
   final first=Completer<SearchModel>();var calls=0,notifications=0;
   final c=TvSearchController(load:(_,__) {calls++;return first.future;})..addListener(()=>notifications++);
   final a=c.search('first'),b=c.search('second');c.dispose();final before=notifications;
   first.complete(result(1));await Future.wait([a,b]);
   expect(calls,1);expect(notifications,before);
 });
}
