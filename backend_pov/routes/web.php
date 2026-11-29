<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\PublicDownloadController;

Route::get('/download/{sessionCode}', [PublicDownloadController::class, 'show'])
    ->name('download.show');

Route::get('/', function () {
    return view('welcome');
});
