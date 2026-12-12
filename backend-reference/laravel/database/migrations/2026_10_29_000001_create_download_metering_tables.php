<?php

// Reference Laravel migration. Integrate into the actual backend after
// confirming its schema, subscription identity, and deployment process.
// Do not execute automatically in the Flutter repository.

use Illuminate\\Database\\Migrations\\Migration;
use Illuminate\\Database\\Schema\\Blueprint;
use Illuminate\\Support\\Facades\\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('download_plan_policies', function (Blueprint $table) {
            $table->id();
            $table->string('plan_key')->unique();
            $table->unsignedBigInteger('weekly_limit_bytes')->default(0);
            $table->unsignedSmallInteger('max_quality_height')->default(0);
            $table->unsignedSmallInteger('max_concurrent_transfers')->default(1);
            $table->boolean('allow_offline_playback')->default(false);
            $table->boolean('allow_sequential')->default(false);
            $table->boolean('allow_export')->default(false);
            $table->timestamps();
        });

        Schema::create('download_quota_windows', function (Blueprint $table) {
            $table->id();
            $table->string('account_key');
            $table->timestamp('window_start_utc');
            $table->unsignedBigInteger('consumed_bytes')->default(0);
            $table->unsignedBigInteger('reserved_bytes')->default(0);
            $table->timestamps();
            $table->unique(['account_key', 'window_start_utc'], 'download_window_unique');
        });

        Schema::create('download_reservations', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('account_key');
            $table->string('idempotency_key', 128);
            $table->foreignId('quota_window_id')
                ->constrained('download_quota_windows');
            $table->string('content_key');
            $table->string('rendition_key');
            $table->unsignedBigInteger('reserved_bytes');
            $table->unsignedBigInteger('settled_bytes')->nullable();
            $table->string('state', 24); // reserved, settled, cancelled, expired
            $table->timestamp('expires_at');
            $table->timestamps();
            $table->unique(['account_key', 'idempotency_key'], 'download_idempotency_unique');
            $table->index(['account_key', 'state']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('download_reservations');
        Schema::dropIfExists('download_quota_windows');
        Schema::dropIfExists('download_plan_policies');
    }
};
