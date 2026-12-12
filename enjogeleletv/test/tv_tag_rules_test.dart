import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:enjogerere/services/tv_tag_rules.dart';
import 'package:enjogerere/widget/tv_card_tag.dart';
import 'package:enjogerere/model/tv_tile_metadata.dart';
void main(){
 test('content then section then screen overrides replace broader rules',(){
 final rules={'default':{'source':'quality'},'screen.home':{'source':'language'},'section.7':{'enabled':false},'content.movie.42':{'enabled':true,'source':'custom','label':'Premiere','anchor':'bottomLeft'}};
 TvTagRule.validateAll(rules);
 expect(TvTagRule.resolve(rules,screen:'home').source,'language');
 expect(TvTagRule.resolve(rules,screen:'home',section:'7').enabled,false);
 final rule=TvTagRule.resolve(rules,screen:'home',section:'7',content:'movie.42');
 expect(rule.enabled,true);expect(rule.label,'Premiere');expect(rule.anchor,'bottomLeft');
 });
 test('reject unsupported or unsafe tag configuration',(){
 for(final rule in [{'source':'vj'},{'inset_x':-1},{'font_size':80},{'enabled':'yes'},{'anchor':'outside'},{'extra':true}]){
 expect(()=>TvTagRule.validateAll({'default':rule}),throwsFormatException);
 }
 });
 testWidgets('posters have no automatic rating, VJ or Series tags',(t)async{
 const metadata=TvTileMetadata(vjName:'Legacy VJ',quality:'HD',contentKind:'Series',rating:8.5);
 await t.pumpWidget(const MaterialApp(home:Scaffold(body:SizedBox(width:300,height:180,child:Stack(children:[TvCardTag(metadata:metadata,focused:true,screen:'home')])))));
 expect(find.byType(Text),findsNothing);
 });
}
