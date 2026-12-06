<?php

namespace App\Http\Controllers\Kiosk;

use App\Http\Controllers\Controller;
use App\Models\Session;
use App\Models\Frame;
use Illuminate\Http\Request;

class SessionController extends Controller
{
    public function store(Request $request)
    {
        $data = $request->validate([
            'frame_id' => 'required|exists:frames,id',
            'retake_quota' => 'nullable|integer|min:0|max:10',
            'duration_minutes' => 'nullable|integer|min:1|max:60',
            'price' => 'nullable|integer|min:0|max:1000000',
        ]);

        $session = Session::create([
            'frame_id' => $data['frame_id'],
            'retake_quota' => $data['retake_quota'] ?? 2,
            'duration_minutes' => $data['duration_minutes'] ?? Session::DEFAULT_DURATION_MINUTES,
            'price' => $data['price'] ?? Session::DEFAULT_PRICE,
            'status' => 'started',
        ]);

        $data = $session->toArray();
        $data['download_url'] = $this->downloadUrl($session);

        return response()->json(['data' => $data], 201);
    }

    public function updateStatus(Request $request, Session $session)
    {
        $data = $request->validate([
            'status' => 'required|in:started,shooting,reviewing,rendering,printed,shared,completed,abandoned',
        ]);

        $session->update(['status' => $data['status']]);

        if ($data['status'] === 'completed') {
            $session->update(['completed_at' => now()]);
        }

        $data = $session->toArray();
        $data['download_url'] = $this->downloadUrl($session);

        return response()->json(['data' => $data]);
    }

    public function complete(Request $request, Session $session)
    {
        $session->update([
            'status' => 'completed',
            'completed_at' => now(),
        ]);

        $data = $session->toArray();
        $data['download_url'] = $this->downloadUrl($session);

        return response()->json(['data' => $data]);
    }

    private function downloadUrl(Session $session): string
    {
        $base = rtrim((string) (config('app.public_url') ?: request()->getSchemeAndHttpHost()), '/');

        return $base.'/download/'.$session->session_code;
    }
}