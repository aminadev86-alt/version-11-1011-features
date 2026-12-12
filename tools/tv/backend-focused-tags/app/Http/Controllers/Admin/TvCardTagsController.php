<?php
namespace App\Http\Controllers\Admin;
use App\Http\Controllers\Controller;
use App\Services\TvCardTags;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
final class TvCardTagsController extends Controller {
 private function actor():int {abort_unless(Auth::guard('admin')->check(),403);return(int)Auth::guard('admin')->id();}
 public function index(Request$r){$this->actor();$a=$r->query('audience','adult');abort_unless(in_array($a,['adult','kids'],true),422);$raw=TvCardTags::raw($a);
 return view('admin.tv_tags.index',['audience'=>$a,'rules'=>json_decode($raw,true)??[],'etag'=>hash('sha256',$raw)]);}
 public function update(Request$r){$actor=$this->actor();$v=$r->validate(['audience'=>'required|in:adult,kids','scope'=>'required|string|max:100','action'=>'required|in:save,inherit','etag'=>'required|regex:/^[a-f0-9]{64}$/','source'=>'required|in:none,custom,rating,quality,language','label'=>'nullable|string|max:40','anchor'=>'required|in:topLeft,topRight,bottomLeft,bottomRight','inset_x'=>'required|numeric|between:6,48','inset_y'=>'required|numeric|between:6,48','font_size'=>'required|numeric|between:9,18']);
 try{
  $scope=$v['scope'];TvCardTags::validate([$scope=>[]]);
  // Resolve requested catalogue identities server-side; no tag for a mistyped ID.
  if(preg_match('/^content\.(movie|series|episode)\.([0-9]+)$/D',$scope,$m)){
   $table=['movie'=>'tbl_video','series'=>'tbl_tv_show','episode'=>'tbl_tv_show_video'][$m[1]];if(!DB::table($table)->where('id',(int)$m[2])->exists())throw new \InvalidArgumentException('Content ID does not exist');
  }
  if(preg_match('/^section\.([0-9]+)$/D',$scope,$m)&&!DB::table('tbl_home_section')->where('id',(int)$m[1])->exists())throw new \InvalidArgumentException('Section ID does not exist');
  $rule=['enabled'=>$r->boolean('enabled'),'source'=>$v['source'],'label'=>trim($v['label']??''),'anchor'=>$v['anchor'],'inset_x'=>(float)$v['inset_x'],'inset_y'=>(float)$v['inset_y'],'font_size'=>(float)$v['font_size']];
  TvCardTags::save($v['audience'],$scope,$v['action']==='inherit'?null:$rule,$v['etag'],$actor);
 }catch(\InvalidArgumentException|\RuntimeException$e){return back()->withErrors([$e->getMessage()])->withInput();}
 return redirect()->route('admin.tvtags.index',['audience'=>$v['audience']])->with('tag_status','Tag rule saved. Reopen the TV app to refresh.');
 }
}
