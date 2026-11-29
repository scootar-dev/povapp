<?php

namespace App\Http\Controllers\Kiosk;

use App\Http\Controllers\Controller;
use App\Jobs\RenderOutputJob;
use App\Models\Session;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;

class OutputController extends Controller
{
    public function render(Request $request, Session $session)
    {
        $frame = $session->frame;
        if ($frame) {
            $expected = (int) $frame->photo_count;
            $actual = $session->selectedPhotos()->count();
            if ($actual < $expected) {
                return response()->json([
                    'message' => 'Foto belum lengkap: ' . $actual . '/' . $expected . ' slot terisi.',
                ], 422);
            }
        }

        $session->update(['status' => 'rendering']);

        try {
            RenderOutputJob::dispatchSync($session);
        } catch (\Throwable $e) {
            Log::error("Render gagal untuk sesi {$session->id}: {$e->getMessage()}");

            return response()->json(['message' => 'Render gagal: '.$e->getMessage()], 500);
        }

        if (! $session->fresh()->outputs()->exists()) {
            return response()->json(['message' => 'Render gagal: output tidak dihasilkan.'], 500);
        }

        return response()->json([
            'message' => 'Render selesai.',
            'download_url' => $this->downloadUrl($session),
        ], 200);
    }

    public function index(Request $request, Session $session)
    {
        return response()->json([
            'data' => $session->outputs,
            'download_url' => $this->downloadUrl($session),
        ]);
    }

    private function downloadUrl(Session $session): string
    {
        $base = rtrim((string) (config('app.public_url') ?: request()->getSchemeAndHttpHost()), '/');

        return $base.'/download/'.$session->session_code;
    }
}