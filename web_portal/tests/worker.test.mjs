import test from 'node:test';
import assert from 'node:assert/strict';
import worker, {
  WORKER_VERSION,
  CSV_HEADERS,
  enrichReport,
  csvEscape,
  isValidPeriod,
  isValidSha256,
  isValidHttpsUrl,
  isValidClientUuid,
  validateRoleAndScope,
  validateUserCreate,
  validateUserPatch,
  validateReportPayload,
  scopeWhere,
  canAccessVillage,
  canModifyReport,
  publicUser,
} from '../src/worker.js';

test('CSV_HEADERS maintains 49-column Excel compatibility', () => {
  assert.equal(CSV_HEADERS.length, 49);
});

test('enrichReport keeps dry & green separate and excludes expected production from stock', () => {
  const enriched = enrichReport({
    dry_available: 100,
    dry_required: 150,
    green_available: 80,
    green_required: 40,
    ind_expected_mt: 20,
    comm_expected_mt: 10,
    tank_expected_mt: 5,
    seed_received_kg: 100,
    seed_distributed_kg: 65,
    trough_total: 10,
    trough_water: 6,
    trough_repair: 2,
    tank_proposed_acres: 10,
    tank_sown_acres: 7,
    water_shortage: 1,
  });

  // Expected future production (35 MT) MUST NOT reduce dry deficit (50 MT)
  assert.equal(enriched.dry_gap, -50);
  assert.equal(enriched.dry_deficit, 50);
  assert.equal(enriched.green_gap, 40);
  assert.equal(enriched.green_deficit, 0);
  assert.equal(enriched.expected_production_mt, 35);
  assert.equal(enriched.seed_balance_kg, 35);
  assert.equal(enriched.troughs_empty, 4);
  assert.equal(enriched.water_fill_pct, 60);
  assert.equal(enriched.water_shortage, true);
  assert.equal(enriched.has_deficit, true);
  assert.equal(enriched.deficit_flag, 'DEFICIT');
  assert.equal(enriched.is_critical, false); // 100 is 66.7% of 150
  assert.equal(enriched.data_check, 'OK');
  assert.deepEqual(enriched.review_issues, []);
});

test('enrichReport flags CRITICAL only when strictly below 50% of required', () => {
  const exactHalf = enrichReport({
    dry_available: 50,
    dry_required: 100,
    green_available: 25,
    green_required: 50,
    trough_total: 0,
    trough_water: 0,
  });
  assert.equal(exactHalf.is_critical, false);
  assert.equal(exactHalf.has_deficit, true);
  assert.equal(exactHalf.water_fill_pct, null);

  const criticalDry = enrichReport({
    dry_available: 49.9,
    dry_required: 100,
    green_available: 100,
    green_required: 50,
  });
  assert.equal(criticalDry.is_critical, true);

  const criticalGreen = enrichReport({
    dry_available: 100,
    dry_required: 100,
    green_available: 10,
    green_required: 40,
  });
  assert.equal(criticalGreen.is_critical, true);
});

test('enrichReport triggers all 4 Excel REVIEW checks', () => {
  const r = enrichReport({
    trough_total: 5,
    trough_water: 6,
    trough_repair: 7,
    seed_received_kg: 100,
    seed_distributed_kg: 120,
    tank_proposed_acres: 4,
    tank_sown_acres: 5.5,
  });
  assert.equal(r.data_check, 'REVIEW');
  assert.equal(r.review_issues.length, 4);
  assert.equal(r.troughs_empty, 0);
  assert.equal(r.seed_balance_kg, -20);
});

test('csvEscape handles RFC-4180 quoting and spreadsheet formula neutralization', () => {
  assert.equal(csvEscape(null), '');
  assert.equal(csvEscape(undefined), '');
  assert.equal(csvEscape('plain'), 'plain');
  assert.equal(csvEscape('Kadiri, East'), '"Kadiri, East"');
  assert.equal(csvEscape('Say "OK"'), '"Say ""OK"""');
  assert.equal(csvEscape('line1\nline2'), '"line1\nline2"');
  assert.equal(csvEscape('=SUM(A1:A2)'), "'=SUM(A1:A2)");
  assert.equal(csvEscape('@cmd'), "'@cmd");
  assert.equal(csvEscape('+1+1'), "'+1+1");
  // Numeric strings and negative decimals remain valid numbers
  assert.equal(csvEscape('-12.50'), '-12.50');
  assert.equal(csvEscape(-5), '-5');
});

test('isValidPeriod validates strict YYYY-MM format', () => {
  assert.equal(isValidPeriod('2026-01'), true);
  assert.equal(isValidPeriod('2026-12'), true);
  assert.equal(isValidPeriod('2026-00'), false);
  assert.equal(isValidPeriod('2026-13'), false);
  assert.equal(isValidPeriod('26-12'), false);
  assert.equal(isValidPeriod('2026-1'), false);
  assert.equal(isValidPeriod('2026-12-01'), false);
  assert.equal(isValidPeriod("2026-12' OR 1=1--"), false);
  assert.equal(isValidPeriod(''), false);
});

test('isValidSha256, isValidHttpsUrl, and isValidClientUuid validate strictly', () => {
  assert.equal(isValidSha256(''), true);
  assert.equal(isValidSha256(null), true);
  assert.equal(isValidSha256('a'.repeat(64)), true);
  assert.equal(isValidSha256('A'.repeat(64)), true);
  assert.equal(isValidSha256('a'.repeat(63)), false);
  assert.equal(isValidSha256('z'.repeat(64)), false);

  assert.equal(isValidHttpsUrl('https://github.com/org/repo/releases/download/v1.3.0/app.apk'), true);
  assert.equal(isValidHttpsUrl('http://example.com/app.apk'), false);
  assert.equal(isValidHttpsUrl('javascript:alert(1)'), false);
  assert.equal(isValidHttpsUrl('https://'), false);

  assert.equal(isValidClientUuid('550e8400-e29b-41d4-a716-446655440000'), true);
  assert.equal(isValidClientUuid('bad uuid with spaces'), false);
  assert.equal(isValidClientUuid(''), false);
});

test('RBAC helpers enforce scope and Verified lock for Field users', () => {
  const admin = { role: 'admin', mandal: '', rsk_code: '' };
  const mandal = { role: 'mandal', mandal: 'Puttaparthi', rsk_code: '' };
  const field = { role: 'field', mandal: 'Puttaparthi', rsk_code: 'RSK-PTP-01' };
  const unscoped = { role: 'field', mandal: '', rsk_code: '' };

  assert.deepEqual(scopeWhere(admin), { sql: '', args: [] });
  assert.deepEqual(scopeWhere(mandal), { sql: 'AND v.mandal = ?', args: ['Puttaparthi'] });
  assert.deepEqual(scopeWhere(field), { sql: 'AND v.rsk_code = ?', args: ['RSK-PTP-01'] });
  assert.deepEqual(scopeWhere(unscoped), { sql: 'AND v.rsk_code = ?', args: [''] });
  assert.equal(scopeWhere(null).sql, 'AND 1=0');

  const v1 = { mandal: 'Puttaparthi', rsk_code: 'RSK-PTP-01' };
  const v2 = { mandal: 'Kadiri', rsk_code: 'RSK-KDR-01' };
  assert.equal(canAccessVillage(admin, v2), true);
  assert.equal(canAccessVillage(mandal, v1), true);
  assert.equal(canAccessVillage(mandal, v2), false);
  assert.equal(canAccessVillage(field, v1), true);
  assert.equal(canAccessVillage(field, { mandal: 'Puttaparthi', rsk_code: 'RSK-PTP-02' }), false);
  assert.equal(canAccessVillage(unscoped, v1), false);

  assert.equal(canModifyReport(field, { status: 'Submitted' }), true);
  assert.equal(canModifyReport(field, { status: 'Verified' }), false);
  assert.equal(canModifyReport(mandal, { status: 'Verified' }), true);
  assert.equal(canModifyReport(admin, { status: 'Verified' }), true);
});

test('validateRoleAndScope, validateUserCreate, validateUserPatch enforce password & scope', () => {
  assert.equal(validateRoleAndScope('admin', '', ''), null);
  assert.ok(validateRoleAndScope('mandal', '', ''));
  assert.equal(validateRoleAndScope('mandal', 'Kadiri', ''), null);
  assert.ok(validateRoleAndScope('field', 'Kadiri', ''));
  assert.equal(validateRoleAndScope('field', 'Kadiri', 'RSK-KDR-01'), null);
  assert.ok(validateRoleAndScope('superadmin', '', ''));

  const shortPw = validateUserCreate({
    username: 'new_officer',
    display_name: 'Officer',
    password: 'short',
    role: 'admin',
  });
  assert.equal(shortPw.ok, false);

  const valid = validateUserCreate({
    username: 'kdr_officer',
    display_name: 'Kadiri Officer',
    email: 'OFFICER@AP.GOV.IN',
    password: 'StrongPassword#2026',
    role: 'mandal',
    mandal: 'Kadiri',
  });
  assert.equal(valid.ok, true);
  assert.equal(valid.value.email, 'officer@ap.gov.in');
  assert.equal(valid.value.rsk_code, '');

  const missingScope = validateUserPatch(
    { role: 'field', rsk_code: '' },
    { role: 'field', mandal: '', rsk_code: '', display_name: 'Google User', active: 1 }
  );
  assert.equal(missingScope.ok, false);

  const allowDeactivateUnscoped = validateUserPatch(
    { active: false },
    { role: 'field', mandal: '', rsk_code: '', display_name: 'Google User', active: 1 }
  );
  assert.equal(allowDeactivateUnscoped.ok, true);
  assert.equal(allowDeactivateUnscoped.value.active, 0);
});

test('publicUser never leaks password_hash, password_salt, or google_sub', () => {
  const pub = publicUser({
    id: 7,
    username: 'g_officer_1234',
    display_name: 'Officer',
    email: 'officer@example.com',
    password_hash: 'secret_hash',
    password_salt: 'secret_salt',
    google_sub: 'google_sub_secret',
    role: 'field',
    mandal: '',
    rsk_code: '',
    active: 1,
    created_at: '2026-12-20T00:00:00Z',
  }, true);

  assert.equal('password_hash' in pub, false);
  assert.equal('password_salt' in pub, false);
  assert.equal('google_sub' in pub, false);
  assert.equal(pub.auth_type, 'both');
  assert.equal(pub.active, true);

  assert.equal(publicUser({ ...pub, google_sub: 'sub1', password_hash: '' }, true).auth_type, 'google');
  assert.equal(publicUser({ ...pub, google_sub: null, password_hash: 'hash1' }, true).auth_type, 'local');
});

test('validateReportPayload enforces period, numeric bounds, lengths, and role status', () => {
  const ok = validateReportPayload({
    period: '2026-12',
    cattle: 120,
    dry_available: 45.5,
    status: 'Verified', // field user MUST NOT self-verify
    review_note: 'should be cleared',
    water_shortage: true,
  }, 'field');
  assert.equal(ok.ok, true);
  assert.equal(ok.value.status, 'Submitted');
  assert.equal(ok.value.review_note, '');
  assert.equal(ok.value.water_shortage, 1);

  const fieldNeedsRev = validateReportPayload({
    period: '2026-12',
    status: 'Needs Revision',
    review_note: 'field cannot return',
  }, 'field');
  assert.equal(fieldNeedsRev.ok, true);
  assert.equal(fieldNeedsRev.value.status, 'Submitted');
  assert.equal(fieldNeedsRev.value.review_note, '');

  const mandalVerify = validateReportPayload({
    period: '2026-12',
    status: 'Verified',
    review_note: 'old note',
  }, 'mandal');
  assert.equal(mandalVerify.ok, true);
  assert.equal(mandalVerify.value.status, 'Verified');
  assert.equal(mandalVerify.value.review_note, '');

  const mandalReturn = validateReportPayload({
    period: '2026-12',
    status: 'Needs Revision',
    review_note: '  Re-verify trough count  ',
  }, 'mandal');
  assert.equal(mandalReturn.ok, true);
  assert.equal(mandalReturn.value.status, 'Needs Revision');
  assert.equal(mandalReturn.value.review_note, 'Re-verify trough count');

  assert.equal(validateReportPayload({ period: '2026-12', status: 'Needs Revision', review_note: 'x'.repeat(501) }, 'mandal').ok, false);

  const adminOk = validateReportPayload({
    period: '2026-12',
    status: 'Verified',
  }, 'admin');
  assert.equal(adminOk.ok, true);
  assert.equal(adminOk.value.status, 'Verified');

  assert.equal(validateReportPayload({ period: '2026-99' }).ok, false);
  assert.equal(validateReportPayload({ period: '2026-12', cattle: -1 }).ok, false);
  assert.equal(validateReportPayload({ period: '2026-12', dry_available: 1e9 }).ok, false);
  assert.equal(validateReportPayload({ period: '2026-12', green_available: 'abc' }).ok, false);
  assert.equal(validateReportPayload({ period: '2026-12', remarks: 'x'.repeat(1001) }).ok, false);
  assert.equal(validateReportPayload({ period: '2026-12', client_uuid: 'bad uuid!' }).ok, false);
});

test('GET /api/health returns security headers and DB status', async () => {
  const mockEnv = {
    DB: {
      prepare(sql) {
        return {
          bind() { return this; },
          async first() {
            if (sql.includes('SELECT 1')) return { ok: 1 };
            return null;
          },
          async all() { return { results: [] }; },
          async run() { return { meta: { last_row_id: 1 } }; },
        };
      },
    },
  };

  const res = await worker.fetch(new Request('https://example.workers.dev/api/health'), mockEnv);
  assert.equal(res.status, 200);
  assert.equal(res.headers.get('X-Content-Type-Options'), 'nosniff');
  assert.equal(res.headers.get('Referrer-Policy'), 'strict-origin-when-cross-origin');
  assert.equal(res.headers.get('X-Frame-Options'), 'DENY');
  const body = await res.json();
  assert.equal(body.ok, true);
  assert.equal(body.db, 'ok');
  assert.equal(body.version, WORKER_VERSION);
  assert.ok(body.time);
});

test('GET /api/version includes sha256 and POST /api/auth/login enforces 429 rate limit', async () => {
  const rateCounts = new Map();
  const mockEnv = {
    DB: {
      prepare(sql) {
        return {
          _args: [],
          bind(...args) { this._args = args; return this; },
          async first() {
            if (sql.includes('SELECT COUNT(*) AS n FROM users')) return { n: 1 };
            if (sql.includes('FROM app_releases')) {
              return {
                version: '1.3.0',
                build_number: 4,
                download_url: 'https://github.com/org/repo/releases/download/v1.3.0-pilot/app.apk',
                release_notes: 'Hardened v1.3.0',
                force_update: 0,
                sha256: 'b'.repeat(64),
                published_at: '2026-12-20T00:00:00Z',
              };
            }
            if (sql.includes('SELECT count FROM rate_limits')) {
              const key = `${this._args[0]}:${this._args[1]}`;
              return { count: rateCounts.get(key) || 0 };
            }
            return null;
          },
          async run() {
            if (sql.includes('INSERT INTO rate_limits')) {
              const key = `${this._args[0]}:${this._args[1]}`;
              rateCounts.set(key, (rateCounts.get(key) || 0) + 1);
            }
            return { meta: { last_row_id: 1 } };
          },
          async all() { return { results: [] }; },
        };
      },
    },
  };

  const verRes = await worker.fetch(new Request('https://example.workers.dev/api/version'), mockEnv);
  assert.equal(verRes.status, 200);
  const ver = await verRes.json();
  assert.equal(ver.sha256, 'b'.repeat(64));

  // 20 attempts allowed, 21st returns 429
  for (let i = 0; i < 20; i++) {
    const res = await worker.fetch(
      new Request('https://example.workers.dev/api/auth/login', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'CF-Connecting-IP': '203.0.113.10' },
        body: JSON.stringify({ username: 'nobody', password: 'wrongpassword' }),
      }),
      mockEnv
    );
    assert.equal(res.status, 401);
  }
  const blocked = await worker.fetch(
    new Request('https://example.workers.dev/api/auth/login', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'CF-Connecting-IP': '203.0.113.10' },
      body: JSON.stringify({ username: 'nobody', password: 'wrongpassword' }),
    }),
    mockEnv
  );
  assert.equal(blocked.status, 429);
  assert.ok(blocked.headers.get('Retry-After'));
});

test('POST /api/reports/sync handles create, idempotent skip, scope conflict, and Verified lock', async () => {
  const villages = [
    { id: 1, rsk_code: 'RSK-PTP-01', rsk_name: 'PTP North', mandal: 'Puttaparthi', gp: 'Puttaparthi GP', village: 'Puttaparthi Rural', active: 1 },
    { id: 2, rsk_code: 'RSK-PTP-01', rsk_name: 'PTP North', mandal: 'Puttaparthi', gp: 'Pedaballi GP', village: 'Pedaballi', active: 1 },
    { id: 3, rsk_code: 'RSK-KDR-01', rsk_name: 'Kadiri East', mandal: 'Kadiri', gp: 'Kutagulla GP', village: 'Kutagulla', active: 1 },
  ];
  const reports = [
    {
      id: 10,
      client_uuid: 'uuid-verified',
      village_id: 2,
      period: '2026-12',
      status: 'Verified',
      updated_at: '2026-12-20T10:00:00.000Z',
    },
    {
      id: 11,
      client_uuid: 'uuid-already',
      village_id: 1,
      period: '2026-11',
      status: 'Submitted',
      updated_at: '2026-12-20T12:00:00.000Z',
    },
  ];
  const token = 'test-field-token';
  const mockEnv = {
    DB: {
      prepare(sql) {
        return {
          _args: [],
          bind(...args) { this._args = args; return this; },
          async first() {
            if (sql.includes('SELECT COUNT(*) AS n FROM users')) return { n: 1 };
            if (sql.includes('FROM sessions s JOIN users u')) {
              return {
                id: 5, username: 'field_ptp01', display_name: 'Field PTP',
                role: 'field', mandal: 'Puttaparthi', rsk_code: 'RSK-PTP-01', active: 1,
                expires_at: '2099-01-01T00:00:00.000Z',
              };
            }
            if (sql.includes('FROM villages WHERE id = ?')) return villages.find(v => v.id === this._args[0]) || null;
            if (sql.includes('FROM villages WHERE rsk_code = ? AND village = ?')) {
              return villages.find(v => v.rsk_code === this._args[0] && v.village === this._args[1]) || null;
            }
            if (sql.includes('FROM villages WHERE rsk_code = ? AND gp = ? AND village = ?')) {
              return villages.find(v => v.rsk_code === this._args[0] && v.gp === this._args[1] && v.village === this._args[2]) || null;
            }
            if (sql.includes('FROM reports WHERE client_uuid = ?')) {
              return reports.find(r => r.client_uuid === this._args[0]) || null;
            }
            if (sql.includes('FROM reports WHERE village_id = ? AND period = ?')) {
              return reports.find(r => r.village_id === this._args[0] && r.period === this._args[1]) || null;
            }
            return null;
          },
          async run() {
            if (sql.includes('INSERT INTO reports(')) {
              const id = reports.length + 100;
              reports.push({
                id,
                client_uuid: this._args[0],
                village_id: this._args[1],
                period: this._args[2],
                status: 'Submitted',
                updated_at: this._args[this._args.length - 1],
              });
              return { meta: { last_row_id: id } };
            }
            return { meta: { last_row_id: 1 } };
          },
          async all() { return { results: [] }; },
        };
      },
    },
  };

  const res = await worker.fetch(
    new Request('https://example.workers.dev/api/reports/sync', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${token}`,
      },
      body: JSON.stringify({
        reports: [
          {
            client_uuid: 'uuid-new-1',
            rsk_code: 'RSK-PTP-01',
            village: 'Puttaparthi Rural',
            period: '2026-12',
            cattle: 150,
            dry_available: 40,
            dry_required: 100,
            status: 'Submitted',
          },
          {
            client_uuid: 'uuid-already',
            rsk_code: 'RSK-PTP-01',
            village: 'Puttaparthi Rural',
            period: '2026-11',
            updated_at: '2026-12-20T12:00:00.000Z',
          },
          {
            client_uuid: 'uuid-verified',
            rsk_code: 'RSK-PTP-01',
            village: 'Pedaballi',
            period: '2026-12',
            cattle: 99,
          },
          {
            client_uuid: 'uuid-other-rsk',
            rsk_code: 'RSK-KDR-01',
            village: 'Kutagulla',
            period: '2026-12',
            cattle: 10,
          },
        ],
      }),
    }),
    mockEnv
  );

  assert.equal(res.status, 200);
  const body = await res.json();
  assert.deepEqual(body.synced, ['uuid-new-1']);
  assert.equal(body.skipped.length, 1);
  assert.equal(body.skipped[0].client_uuid, 'uuid-already');
  assert.equal(body.skipped[0].reason, 'already_synced');
  assert.equal(body.conflicts.length, 2);
  assert.equal(body.conflicts.find(c => c.client_uuid === 'uuid-verified')?.reason, 'verified_locked');
  assert.equal(body.conflicts.find(c => c.client_uuid === 'uuid-other-rsk')?.reason, 'forbidden_scope');
  assert.ok(body.server_time);
});

test('POST /api/reports/sync persists mandal Verified and Needs Revision metadata', async () => {
  const villages = [
    { id: 1, rsk_code: 'RSK-PTP-01', rsk_name: 'PTP North', mandal: 'Puttaparthi', gp: 'Puttaparthi GP', village: 'Puttaparthi Rural', active: 1 },
    { id: 2, rsk_code: 'RSK-PTP-01', rsk_name: 'PTP North', mandal: 'Puttaparthi', gp: 'Pedaballi GP', village: 'Pedaballi', active: 1 },
  ];
  const reports = [
    {
      id: 21,
      client_uuid: 'uuid-m-verify',
      village_id: 1,
      period: '2026-12',
      status: 'Submitted',
      review_note: 'old note',
      verified_by: null,
      verified_at: null,
      updated_at: '2026-12-20T08:00:00.000Z',
    },
    {
      id: 22,
      client_uuid: 'uuid-m-return',
      village_id: 2,
      period: '2026-12',
      status: 'Submitted',
      review_note: '',
      verified_by: null,
      verified_at: null,
      updated_at: '2026-12-20T08:00:00.000Z',
    },
  ];

  const mockEnv = {
    DB: {
      prepare(sql) {
        return {
          _args: [],
          bind(...args) { this._args = args; return this; },
          async first() {
            if (sql.includes('SELECT COUNT(*) AS n FROM users')) return { n: 1 };
            if (sql.includes('FROM sessions s JOIN users u')) {
              return {
                id: 2, username: 'mandal_ptp', display_name: 'Mandal PTP',
                role: 'mandal', mandal: 'Puttaparthi', rsk_code: '', active: 1,
                expires_at: '2099-01-01T00:00:00.000Z',
              };
            }
            if (sql.includes('FROM villages WHERE rsk_code = ? AND village = ?')) {
              return villages.find(v => v.rsk_code === this._args[0] && v.village === this._args[1]) || null;
            }
            if (sql.includes('FROM reports WHERE client_uuid = ?')) {
              return reports.find(r => r.client_uuid === this._args[0]) || null;
            }
            if (sql.includes('FROM reports WHERE village_id = ? AND period = ?')) {
              return reports.find(r => r.village_id === this._args[0] && r.period === this._args[1]) || null;
            }
            return null;
          },
          async run() {
            if (sql.includes('UPDATE reports SET')) {
              const id = this._args[this._args.length - 1];
              const row = reports.find(r => r.id === id);
              if (row) {
                row.status = this._args[31];
                row.updated_at = this._args[32];
                row.review_note = this._args[33];
                row.verified_by = this._args[34];
                row.verified_at = this._args[35];
              }
            }
            return { meta: { last_row_id: 1 } };
          },
          async all() { return { results: [] }; },
        };
      },
    },
  };

  const res = await worker.fetch(
    new Request('https://example.workers.dev/api/reports/sync', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: 'Bearer test-mandal-token',
      },
      body: JSON.stringify({
        reports: [
          {
            client_uuid: 'uuid-m-verify',
            rsk_code: 'RSK-PTP-01',
            village: 'Puttaparthi Rural',
            period: '2026-12',
            status: 'Verified',
            review_note: 'should clear',
            updated_at: '2026-12-20T12:00:00.000Z',
          },
          {
            client_uuid: 'uuid-m-return',
            rsk_code: 'RSK-PTP-01',
            village: 'Pedaballi',
            period: '2026-12',
            status: 'Needs Revision',
            review_note: 'Verify seed distribution',
            updated_at: '2026-12-20T12:30:00.000Z',
          },
        ],
      }),
    }),
    mockEnv
  );

  assert.equal(res.status, 200);
  const body = await res.json();
  assert.deepEqual(body.synced, ['uuid-m-verify', 'uuid-m-return']);
  assert.equal(body.conflicts.length, 0);

  const verifiedRow = reports.find(r => r.id === 21);
  assert.equal(verifiedRow.status, 'Verified');
  assert.equal(verifiedRow.verified_by, 'mandal_ptp');
  assert.equal(verifiedRow.verified_at, '2026-12-20T12:00:00.000Z');
  assert.equal(verifiedRow.review_note, '');

  const returnedRow = reports.find(r => r.id === 22);
  assert.equal(returnedRow.status, 'Needs Revision');
  assert.equal(returnedRow.verified_by, null);
  assert.equal(returnedRow.verified_at, null);
  assert.equal(returnedRow.review_note, 'Verify seed distribution');
});

