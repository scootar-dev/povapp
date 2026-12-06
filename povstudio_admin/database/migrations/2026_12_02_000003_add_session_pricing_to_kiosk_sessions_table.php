<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('kiosk_sessions', function (Blueprint $table) {
            $table->unsignedSmallInteger('duration_minutes')
                ->default(10)
                ->after('retake_quota');
            $table->unsignedInteger('price')
                ->default(15000)
                ->after('duration_minutes');
        });
    }

    public function down(): void
    {
        Schema::table('kiosk_sessions', function (Blueprint $table) {
            $table->dropColumn(['duration_minutes', 'price']);
        });
    }
};
