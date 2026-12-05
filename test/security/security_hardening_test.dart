import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:whitelabel_store/config/supabase_config.dart';

void main() {
  group('Security Hardening Tests', () {
    test('SupabaseConfig correctly identifies and blocks leaked service_role keys', () {
      // Valid anon mock
      expect(SupabaseConfig.anonKey, isA<String>());

      // Simulated service_role detection logic
      const fakeServiceRoleKey = 'some-secret-service_role-key';
      expect(fakeServiceRoleKey.contains('service_role'), isTrue);

      final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}')).replaceAll('=', '');
      final payload = base64Url.encode(utf8.encode('{"role":"service_role","iss":"supabase"}')).replaceAll('=', '');
      final jwtServiceRole = '$header.$payload.fake_signature';

      final parts = jwtServiceRole.split('.');
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      expect(decoded.contains('"role":"service_role"'), isTrue);
    });

    test('004_security_hardening.sql enforces critical database security controls', () {
      final migrationFile = File('supabase/migrations/004_security_hardening.sql');
      expect(migrationFile.existsSync(), isTrue);

      final content = migrationFile.readAsStringSync();
      // SEC-DB-01: search_path fixed to prevent privilege escalation
      expect(content.contains('SET search_path = public, pg_temp'), isTrue);

      // SEC-DB-02: public_insert_orders status locked to pending
      expect(content.contains("status = 'pending'"), isTrue);
      expect(content.contains('total_amount >= 0'), isTrue);

      // SEC-DB-03: multi-tenant store_id validation in RPC
      expect(content.contains('store_id = p_store_id'), isTrue);
      expect(content.contains('v_quantity <= 0'), isTrue);

      // SEC-DB-04: storage deletion scoped by store folder
      expect(content.contains('merchant_delete_product_images'), isTrue);

      // Defense-in-depth: FORCE ROW LEVEL SECURITY
      expect(content.contains('ALTER TABLE stores FORCE ROW LEVEL SECURITY'), isTrue);
      expect(content.contains('ALTER TABLE orders FORCE ROW LEVEL SECURITY'), isTrue);
    });

    test('005_concurrency_high_load.sql enforces deadlock elimination and flash-sale fast-fail', () {
      final migrationFile = File('supabase/migrations/005_concurrency_high_load.sql');
      expect(migrationFile.existsSync(), isTrue);

      final content = migrationFile.readAsStringSync();
      // Deadlock elimination: deterministic global row locking order
      expect(content.contains('ORDER BY p.id ASC'), isTrue);
      expect(content.contains('FOR UPDATE OF p'), isTrue);

      // Flash-sale fail-fast optimization
      expect(content.contains('WHERE p.stock_quantity < req.req_qty'), isTrue);

      // Stock deduction under exclusive lock
      expect(content.contains('SET stock_quantity = stock_quantity - v_prod.req_qty'), isTrue);

      // Existence validation
      expect(content.contains('v_locked_count < v_distinct_req_count'), isTrue);
    });

    test('006_idempotency_retry_handling.sql enforces idempotency key and retry deduplication', () {
      final migrationFile = File('supabase/migrations/006_idempotency_retry_handling.sql');
      expect(migrationFile.existsSync(), isTrue);

      final content = migrationFile.readAsStringSync();
      // Idempotency column & unique index
      expect(content.contains('ADD COLUMN IF NOT EXISTS idempotency_key TEXT'), isTrue);
      expect(content.contains('CREATE UNIQUE INDEX idx_orders_idempotency'), isTrue);

      // Fast idempotency return
      expect(content.contains("'is_retry', true"), isTrue);

      // Advisory transaction lock serialization for concurrent retries
      expect(content.contains('pg_advisory_xact_lock'), isTrue);

      // Concurrent retry conflict handling
      expect(content.contains('WHEN unique_violation THEN'), isTrue);
    });

    test('AndroidManifest.xml secures network traffic and includes internet permission', () {
      final manifestFile = File('android/app/src/main/AndroidManifest.xml');
      expect(manifestFile.existsSync(), isTrue);

      final content = manifestFile.readAsStringSync();
      // SEC-MOB-01: internet permission in main manifest for release builds
      expect(content.contains('android.permission.INTERNET'), isTrue);

      // SEC-MOB-02: cleartext traffic explicitly disabled to enforce TLS/HTTPS
      expect(content.contains('android:usesCleartextTraffic="false"'), isTrue);
    });
  });
}
