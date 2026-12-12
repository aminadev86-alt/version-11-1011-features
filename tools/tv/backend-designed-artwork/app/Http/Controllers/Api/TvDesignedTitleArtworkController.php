<?php
namespace App\Http\Controllers\Api;
use App\Http\Controllers\Controller;
final class TvDesignedTitleArtworkController extends Controller {
 public function show(string$kind,string$id){
  $path=ctype_digit($id)?\App\Services\TvDesignedTitleArtwork::path($kind,(int)$id):null;
  abort_unless($path&&is_file($path),404);
  return response()->file($path,['Content-Type'=>'image/png','Cache-Control'=>'public, max-age=300','X-Content-Type-Options'=>'nosniff']);
 }
}
