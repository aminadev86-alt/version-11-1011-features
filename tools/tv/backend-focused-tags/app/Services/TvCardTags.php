<?php
namespace App\Services;
use Illuminate\Support\Facades\DB;
final class TvCardTags {
 public static function validate(array $rules):array {
  if(count($rules)>400)throw new \InvalidArgumentException('At most 400 tag scopes');
  foreach($rules as$scope=>$r){
   if(!preg_match('/^(default|screen\.[a-z_]+|section\.[0-9]+|content\.(movie|series|episode)\.[0-9]+)$/D',(string)$scope)||!is_array($r))throw new \InvalidArgumentException('Invalid scope');
   if(array_diff(array_keys($r),['enabled','source','label','anchor','inset_x','inset_y','font_size']))throw new \InvalidArgumentException('Unknown tag field');
   if(isset($r['enabled'])&&!is_bool($r['enabled']))throw new \InvalidArgumentException('Invalid visibility');
   if(isset($r['source'])&&!in_array($r['source'],['none','custom','rating','quality','language'],true))throw new \InvalidArgumentException('Invalid source');
   if(isset($r['label'])&&(!is_string($r['label'])||mb_strlen($r['label'])>40||preg_match('/[\x00-\x1f]/u',$r['label'])))throw new \InvalidArgumentException('Invalid label');
   if(isset($r['anchor'])&&!in_array($r['anchor'],['topLeft','topRight','bottomLeft','bottomRight'],true))throw new \InvalidArgumentException('Invalid corner');
   foreach(['inset_x','inset_y','font_size']as$k){if(isset($r[$k])&&(!is_numeric($r[$k])||!is_finite((float)$r[$k])||$r[$k]<($k==='font_size'?9:6)||$r[$k]>($k==='font_size'?18:48)))throw new \InvalidArgumentException('Invalid spacing');}
  }
  return$rules;
 }
 public static function raw(string$a):string {return(string)(DB::table('tbl_general_setting')->where('key','tv_card_tags_'.$a)->value('value')??'{}');}
 public static function save(string$a,string$scope,?array$rule,string$expected,int$actor):void {
  $lock='tv_card_tags_'.$a;
  if((int)DB::selectOne('SELECT GET_LOCK(?,10) AS acquired',[$lock])->acquired!==1)throw new \RuntimeException('Tag editor busy; retry');
  try{DB::transaction(function()use($a,$scope,$rule,$expected,$actor){
   $raw=self::raw($a);if(!hash_equals(hash('sha256',$raw),$expected))throw new \RuntimeException('Another admin changed tags. Reload before saving.');
   $rules=json_decode($raw,true,512,JSON_THROW_ON_ERROR);if(!is_array($rules))throw new \RuntimeException('Invalid stored rules');
   if($rule===null)unset($rules[$scope]);else$rules[$scope]=$rule;self::validate($rules);
   $dir=storage_path('app/tv_card_tags');if(!is_dir($dir)&&!mkdir($dir,0700,true)&&!is_dir($dir))throw new \RuntimeException('Audit storage unavailable');
   $audit=['audience'=>$a,'actor'=>$actor,'time'=>gmdate('c'),'before'=>(object)json_decode($raw,true),'after'=>(object)$rules];
   if(file_put_contents($dir.'/'.gmdate('YmdHis').'_'.bin2hex(random_bytes(8)).'.json',json_encode($audit,JSON_THROW_ON_ERROR),LOCK_EX)===false)throw new \RuntimeException('Could not retain rollback record');
   DB::table('tbl_general_setting')->updateOrInsert(['key'=>'tv_card_tags_'.$a],['value'=>json_encode((object)$rules,JSON_THROW_ON_ERROR|JSON_UNESCAPED_UNICODE)]);
  });}finally{DB::selectOne('SELECT RELEASE_LOCK(?)',[$lock]);}
 }
}
