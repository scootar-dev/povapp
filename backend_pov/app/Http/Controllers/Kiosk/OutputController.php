<?php

namespace App\Http\Controllers\Kiosk;

use App\Http\Controllers\Controller;
use App\Jobs\RenderOutputJob;
use App\Models\Session;

class OutputController extends Controller
{
    /**
     * Render gabungan foto+frame (300 DPI) secara sinkron.
     */
    public function render(\Illuminate\Http\Request $request, Session $session)
    {
        $this->ensureStudioScope($request, $session);

        // Validasi kelengkapan foto sebelum render
        $frame = $session->frame;
        if ($frame) {
            $expected = (int) $frame->photo_count;
            $actual = $session->selectedPhotos()->count();
            if ($actual < $expected) {
                return response()->json([
                    'message' => "Foto belum lengkap: {$actual}/{$expected} slot terisi.",
                ], 422);
            }
        }

        $session->update(['status' => 'rendering']);

        try {
            RenderOutputJob::dispatchSync($session);
        } catch (\Throwable $e) {
            \Illuminate\Support\Facades\Log::error("Render gagal untuk sesi {$session->id}: {$e->getMessage()}");

            return response()->json(['message' => 'Render gagal: '.$e->getMessage()], 500);
        }

        if (! $session->fresh()->outputs()->exists()) {
            return response()->json(['message' => 'Render gagal: output tidak dihasilkan.'], 500);
        }

        return response()->json(['message' => 'Render selesai.'], 200);
    }

    public function index(\Illuminate\Http\Request $request, Session $session)
    {
        $this->ensureStudioScope($request, $session);

        return response()->json(['data' => $session->outputs]);
    }

    private function ensureStudioScope(\Illuminate\Http\Request $request, Session $session): void
    {
        $studioId = $request->attributes->get('studio_id');
        if ((int) $session->studio_id !== (int) $studioId) {
            abort(403, 'Sesi tidak termasuk studio ini.');
        }
    }
}
