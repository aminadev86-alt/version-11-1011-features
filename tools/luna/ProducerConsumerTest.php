<?php
namespace Tests\Luna;

use App\Http\Controllers\Api\HomeController;
use App\Http\Controllers\Luna\AuthController;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

/** Real HTTP controller responses, with a synthetic catalogue/database only. */
final class ProducerConsumerTest extends TestCase
{
    public function test_export_actual_luna_transport_for_flutter(): void
    {
        config(['luna.enabled' => true]);
        Schema::create('tbl_user', function (Blueprint $t) {
            $t->id(); $t->string('email'); $t->string('password');
            $t->integer('status'); $t->string('full_name');
        });
        foreach (['tbl_video', 'tbl_tv_show'] as $name) {
            Schema::create($name, function (Blueprint $t) {
                $t->id(); $t->string('name'); $t->integer('status');
                $t->integer('video_type'); $t->integer('type_id')->default(1);
                $t->integer('is_premium')->default(0); $t->integer('is_rent')->default(0);
                foreach (['thumbnail','landscape','storage_type','video_upload_type',
                    'video_storage_type','subtitle_type','subtitle_storage_type',
                    'trailer_type','trailer_url','trailer_storage_type',
                    'video_320','video_480','video_720','video_1080',
                    'subtitle_1','subtitle_2','subtitle_3','subtitle_lang_1','subtitle_lang_2','subtitle_lang_3'] as $field) {
                    $t->string($field)->default('');
                }
            });
        }
        (require database_path('migrations/2026_10_18_190000_create_luna_systems_tables.php'))->up();
        DB::table('tbl_user')->insert(['id'=>1,'email'=>'fixture@example.invalid',
            'password'=>Hash::make('fixture-only-password'),'status'=>1,'full_name'=>'Fixture']);
        DB::table('tbl_video')->insert(['id'=>1,'name'=>'Film','status'=>1,'video_type'=>1,
            'video_upload_type'=>'external','video_320'=>'https://example.invalid/fixture.mp4']);
        $auth=app(AuthController::class)->issue(1,['low_memory'=>true]);
        $headers=['Authorization'=>'Bearer '.$auth['access_token']];
        $legacy=\Mockery::mock(HomeController::class);
        $legacy->shouldReceive('section_list')->andReturn(response()->json(['status'=>200,
            'result'=>[['id'=>9,'title'=>'First','screen_layout'=>'landscape',
                'data'=>[['id'=>1,'name'=>'Film','video_type'=>1]]]],'more_page'=>false]));
        $this->app->instance(HomeController::class,$legacy);
        $samples=[];
        foreach (['layout'=>'/api/luna/v1/layout','search'=>'/api/luna/v1/search?query=Film',
            'player'=>'/api/luna/v1/content/movie/1/player'] as $key=>$path) {
            $samples[$key]=$this->getJson($path,$headers)->assertOk()->json();
        }
        $samples['unauthorized']=$this->getJson('/api/luna/v1/profile')->assertStatus(401)->json();
        file_put_contents(storage_path('framework/luna-dart-fixtures.json'),json_encode($samples,JSON_THROW_ON_ERROR));
        $this->assertSame('milliseconds',$samples['player']['position_unit']);
        $this->assertSame('conservative',$samples['player']['profile']);
    }
}
