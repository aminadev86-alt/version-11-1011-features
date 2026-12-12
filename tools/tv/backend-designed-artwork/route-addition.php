<?php
// Add to each site's existing API routes; staged only, not deployed.
Route::get('designed-title/{kind}/{id}.png', [\App\Http\Controllers\Api\TvDesignedTitleArtworkController::class, 'show'])
 ->where('kind','movie|series|channel|category|language')->where('id','[0-9]+');
