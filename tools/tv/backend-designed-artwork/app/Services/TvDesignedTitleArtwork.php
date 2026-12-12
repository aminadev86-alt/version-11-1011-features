<?php
namespace App\Services;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;

/** Authentic uploaded/TMDB logo art only. Never generates a title from text. */
final class TvDesignedTitleArtwork {
 public static function path(string$kind,int$id):?string {
  if(!in_array($kind,['movie','series','channel','category','language'],true)||$id<1)return null;
  $upload=TvTitleArtwork::uploadedPath($kind,$id);if(is_file($upload))return$upload;
  $table=['movie'=>'tbl_video','series'=>'tbl_tv_show'][$kind]??null;if(!$table)return null;
  $row=DB::table($table)->where('id',$id)->first();$tmdb=(int)($row->tmdb_id??0);
  if(!function_exists('TMDB_API_Key'))return null;
  $key=(string)TMDB_API_Key();if($key==='')return null;
  $type=$kind==='series'?'tv':'movie';
  try {
   if($tmdb<1){
    $name=trim((string)($row->name??''));$year=preg_match('/^(19|20)[0-9]{2}/',(string)($row->release_date??''),$m)?$m[0]:null;
    if($name===''||$year===null)return null;
    $tmdb=(int)Cache::remember('tv.exact-logo-id.v2.'.hash('sha256',$type.'|'.$name.'|'.$year),86400,function()use($type,$name,$year,$key){
     $params=['api_key'=>$key,'query'=>$name,'include_adult'=>'false',($type==='tv'?'first_air_date_year':'primary_release_year')=>$year];
     $r=Http::connectTimeout(2)->timeout(5)->withOptions(['allow_redirects'=>false])->get('https://api.themoviedb.org/3/search/'.$type,$params);
     if(!$r->successful())throw new \RuntimeException('Artwork search unavailable');
     if((int)$r->json('total_pages')!==1)return 0;
     return self::exactMatch((array)$r->json('results'),$name,$year,$type);
    });
    if($tmdb<1)return null;
   }
   $file=Cache::remember('tv.designed-logo.v1.'.$type.'.'.$tmdb,86400,function()use($type,$tmdb,$key){
    $r=Http::connectTimeout(2)->timeout(5)->withOptions(['allow_redirects'=>false])
     ->get('https://api.themoviedb.org/3/'.$type.'/'.$tmdb.'/images',['api_key'=>$key,'include_image_language'=>'en,null']);
    if(!$r->successful())throw new \RuntimeException('Artwork images unavailable');
    $logos=array_values(array_filter((array)$r->json('logos'),fn($a)=>is_array($a)&&
     preg_match('/^\/[a-zA-Z0-9_-]+\.png$/D',$a['file_path']??'')&&in_array($a['iso_639_1']??null,['en',null],true)));
    usort($logos,fn($a,$b)=>((int)(($b['iso_639_1']??null)==='en')<=>(int)(($a['iso_639_1']??null)==='en'))?:((int)($b['vote_count']??0)<=>(int)($a['vote_count']??0)));
    return$logos[0]['file_path']??'';
   });
   if(!$file)return null;
   $path=TvTitleArtwork::root().'/designed_'.hash('sha256',$type.'|'.$tmdb.'|'.$file).'.png';if(is_file($path))return$path;
   $r=Http::connectTimeout(2)->timeout(5)->withOptions(['allow_redirects'=>false])->get('https://image.tmdb.org/t/p/w500'.$file);
   if(!$r->successful())return null;$bytes=$r->body();if(strlen($bytes)>2097152)return null;
   $size=@getimagesizefromstring($bytes);if(!$size||$size['mime']!=='image/png'||$size[0]>4096||$size[1]>2048||$size[0]*$size[1]>4194304)return null;
   $tmp=tempnam(TvTitleArtwork::root(),'designed_');try{if(file_put_contents($tmp,$bytes)===false||!rename($tmp,$path))return null;chmod($path,0644);}finally{if(is_file($tmp))unlink($tmp);}
   return$path;
  }catch(\Throwable$e){return null;}
 }
 /** Pure matching gate: unique exact normalized title AND release year only. */
 public static function exactMatch(array$results,string$name,string$year,string$type):int {
  $normal=fn($s)=>trim(preg_replace('/[^\pL\pN]+/u',' ',mb_strtolower((string)$s)));
  $matches=[];
  foreach($results as$r){
   if(!is_array($r))continue;
   $titles=$type==='tv'?[$r['name']??'', $r['original_name']??'']:[$r['title']??'', $r['original_title']??''];
   $date=(string)($r[$type==='tv'?'first_air_date':'release_date']??'');$id=(int)($r['id']??0);
   if($id>0&&substr($date,0,4)===$year&&in_array($normal($name),array_map($normal,$titles),true))$matches[$id]=true;
  }
  return count($matches)===1?(int)array_key_first($matches):0;
 }

}
