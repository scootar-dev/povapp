<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Str;

class Session extends Model
{
    use HasFactory;

    public const DEFAULT_DURATION_MINUTES = 10;

    public const DEFAULT_PRICE = 15000;

    protected $table = 'kiosk_sessions';

    protected $fillable = [
        'session_code', 'frame_id', 'filter_applied',
        'retake_quota', 'retake_used', 'duration_minutes', 'price',
        'status', 'started_at', 'completed_at',
    ];

    protected $casts = [
        'duration_minutes' => 'integer',
        'price' => 'integer',
        'started_at' => 'datetime',
        'completed_at' => 'datetime',
    ];

    protected static function booted()
    {
        static::creating(function (Session $session) {
            $session->session_code = $session->session_code ?? (string) Str::uuid();
            $session->started_at = $session->started_at ?? now();
        });
    }

    public function frame()
    {
        return $this->belongsTo(Frame::class);
    }

    public function photos()
    {
        return $this->hasMany(Photo::class);
    }

    public function selectedPhotos()
    {
        return $this->hasMany(Photo::class)->where('is_selected', true)->orderBy('slot_index');
    }

    public function outputs()
    {
        return $this->hasMany(Output::class);
    }

    public function stickerPlacements()
    {
        return $this->hasMany(SessionSticker::class);
    }

    public function printLogs()
    {
        return $this->hasMany(PrintLog::class);
    }

    public function shareLogs()
    {
        return $this->hasMany(ShareLog::class);
    }

    public function retakeRemaining(): int
    {
        return max(0, $this->retake_quota - $this->retake_used);
    }
}