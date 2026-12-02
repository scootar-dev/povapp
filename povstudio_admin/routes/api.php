<?php

use App\Http\Controllers\Api\ChatController;
use App\Http\Controllers\Api\ConfigController;
use App\Http\Controllers\Api\FrameController;
use App\Http\Controllers\Api\StickerController;
use App\Http\Controllers\Kiosk\OutputController;
use App\Http\Controllers\Kiosk\PhotoController;
use App\Http\Controllers\Kiosk\PrintController;
use App\Http\Controllers\Kiosk\SessionController;
use App\Http\Controllers\Kiosk\ShareController;
use Illuminate\Support\Facades\Route;

Route::middleware('throttle:chat')->prefix('chat')->group(function () {
    Route::get('/', [ChatController::class, 'show']);
    Route::post('/messages', [ChatController::class, 'store']);
    Route::post('/reset', [ChatController::class, 'reset']);
});

Route::middleware('throttle:kiosk')->prefix('kiosk')->group(function () {
    Route::get('/config', [ConfigController::class, 'index']);
    Route::get('/frames', [FrameController::class, 'index']);
    Route::get('/frames/{frame}', [FrameController::class, 'show']);

    Route::get('/stickers', [StickerController::class, 'index']);
    Route::get('/stickers/{sticker}', [StickerController::class, 'show']);

    Route::post('/sessions', [SessionController::class, 'store'])
        ->middleware('throttle:kiosk-heavy');
    Route::patch('/sessions/{session}/status', [SessionController::class, 'updateStatus']);
    Route::post('/sessions/{session}/photos', [PhotoController::class, 'store']);
    Route::get('/sessions/{session}/photos', [PhotoController::class, 'index']);
    Route::post('/sessions/{session}/photos/{photo}/retake', [PhotoController::class, 'retake']);
    Route::put('/sessions/{session}/stickers', [StickerController::class, 'storePlacements']);

    Route::post('/sessions/{session}/render', [OutputController::class, 'render'])
        ->middleware('throttle:kiosk-heavy');
    Route::get('/sessions/{session}/outputs', [OutputController::class, 'index']);

    Route::post('/sessions/{session}/print', [PrintController::class, 'store'])
        ->middleware('throttle:kiosk-heavy');
    Route::patch('/print-jobs/{printLog}', [PrintController::class, 'update']);
    Route::post('/sessions/{session}/share', [ShareController::class, 'store']);

    Route::post('/sessions/{session}/complete', [SessionController::class, 'complete']);
});
