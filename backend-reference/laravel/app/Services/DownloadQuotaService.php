<?php

namespace App\\Services;

use Illuminate\\Support\\Facades\\DB;
use Illuminate\\Support\\Str;
use RuntimeException;

/**
 * Reference implementation. The caller MUST authenticate the account,
 * resolve its active plan on the server, validate the licensed rendition
 * and its actual byte size, and provision the quota window row first.
 * No client-supplied entitlement or size is trusted.
 */
final class DownloadQuotaService
{
    public function reserve(
        string $accountKey,
        string $idempotencyKey,
        string $contentKey,
        string $renditionKey,
        int $serverKnownBytes,
        int $planLimitBytes,
        string $windowStartUtc
    ): array {
        if ($serverKnownBytes <= 0 || $planLimitBytes < 0 ||
            $accountKey === '' || $idempotencyKey === '') {
            throw new RuntimeException('Invalid reservation');
        }

        return DB::transaction(function () use (
            $accountKey, $idempotencyKey, $contentKey, $renditionKey,
            $serverKnownBytes, $planLimitBytes, $windowStartUtc
        ) {
            // A unique account/window row must be created before calling reserve.
            // Locking this row serializes all concurrent quota modifications.
            $window = DB::table('download_quota_windows')
                ->where('account_key', $accountKey)
                ->where('window_start_utc', $windowStartUtc)
                ->lockForUpdate()->first();
            if (!$window) throw new RuntimeException('Quota window unavailable');

            $existing = DB::table('download_reservations')
                ->where('account_key', $accountKey)
                ->where('idempotency_key', $idempotencyKey)->first();
            if ($existing) {
                if ($existing->content_key !== $contentKey ||
                    $existing->rendition_key !== $renditionKey ||
                    (int) $existing->reserved_bytes !== $serverKnownBytes) {
                    throw new RuntimeException('Idempotency key reused for different request');
                }
                return (array) $existing;
            }

            if ($serverKnownBytes > $planLimitBytes ||
                (int) $window->consumed_bytes > $planLimitBytes - $serverKnownBytes ||
                (int) $window->reserved_bytes >
                    $planLimitBytes - $serverKnownBytes - (int) $window->consumed_bytes) {
                throw new RuntimeException('Download quota exceeded');
            }

            $id = (string) Str::uuid();
            DB::table('download_reservations')->insert([
                'id' => $id, 'account_key' => $accountKey,
                'idempotency_key' => $idempotencyKey,
                'quota_window_id' => $window->id,
                'content_key' => $contentKey,
                'rendition_key' => $renditionKey,
                'reserved_bytes' => $serverKnownBytes,
                'state' => 'reserved',
                'expires_at' => now()->addHours(4),
                'created_at' => now(), 'updated_at' => now(),
            ]);
            DB::table('download_quota_windows')->where('id', $window->id)
                ->increment('reserved_bytes', $serverKnownBytes);
            return (array) DB::table('download_reservations')->where('id', $id)->first();
        }, 3);
    }

    public function settle(string $accountKey, string $reservationId, int $actualBytes): void
    {
        if ($actualBytes < 0) throw new RuntimeException('Invalid usage');
        DB::transaction(function () use ($accountKey, $reservationId, $actualBytes) {
            $reservation = DB::table('download_reservations')
                ->where('id', $reservationId)->where('account_key', $accountKey)
                ->lockForUpdate()->first();
            if (!$reservation) throw new RuntimeException('Reservation not found');
            if ($reservation->state === 'settled') {
                if ((int) $reservation->settled_bytes !== $actualBytes) {
                    throw new RuntimeException('Conflicting settlement');
                }
                return;
            }
            if ($reservation->state !== 'reserved' ||
                $actualBytes > (int) $reservation->reserved_bytes) {
                throw new RuntimeException('Invalid settlement');
            }
            $window = DB::table('download_quota_windows')
                ->where('id', $reservation->quota_window_id)
                ->lockForUpdate()->first();
            if (!$window) throw new RuntimeException('Quota window unavailable');
            DB::table('download_quota_windows')->where('id', $window->id)->update([
                'reserved_bytes' => (int) $window->reserved_bytes - (int) $reservation->reserved_bytes,
                'consumed_bytes' => (int) $window->consumed_bytes + $actualBytes,
                'updated_at' => now(),
            ]);
            DB::table('download_reservations')->where('id', $reservationId)->update([
                'state' => 'settled', 'settled_bytes' => $actualBytes, 'updated_at' => now(),
            ]);
        }, 3);
    }
}
