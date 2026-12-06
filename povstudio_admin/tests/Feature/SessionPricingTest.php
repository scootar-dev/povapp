<?php

namespace Tests\Feature;

use App\Models\Frame;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SessionPricingTest extends TestCase
{
    use RefreshDatabase;

    public function test_session_gets_default_duration_and_price(): void
    {
        $frame = Frame::create([
            'nama' => 'Frame Test',
            'gambar' => 'frames/test.png',
        ]);

        $response = $this->postJson('/api/kiosk/sessions', [
            'frame_id' => $frame->id,
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.duration_minutes', 10)
            ->assertJsonPath('data.price', 15000);

        $this->assertDatabaseHas('kiosk_sessions', [
            'id' => $response->json('data.id'),
            'duration_minutes' => 10,
            'price' => 15000,
        ]);
    }

    public function test_config_exposes_session_pricing_defaults(): void
    {
        $this->getJson('/api/kiosk/config')
            ->assertOk()
            ->assertJsonPath('data.session_duration_minutes', 10)
            ->assertJsonPath('data.session_price', 15000);
    }

    public function test_session_accepts_custom_duration_and_price(): void
    {
        $frame = Frame::create([
            'nama' => 'Frame Custom',
            'gambar' => 'frames/custom.png',
        ]);

        $response = $this->postJson('/api/kiosk/sessions', [
            'frame_id' => $frame->id,
            'duration_minutes' => 15,
            'price' => 25000,
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.duration_minutes', 15)
            ->assertJsonPath('data.price', 25000);
    }
}
