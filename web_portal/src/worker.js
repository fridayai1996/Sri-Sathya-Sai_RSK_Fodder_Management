/**
 * Sri Sathya Sai District — RSK Fodder Management (FMIS)
 * Unified Cloudflare Worker API + Branded Web Portal + Central D1 Database.
 *
 * Free-tier hardened v1.3.0 (zero npm runtime dependencies).
 * Notice: Pilot backend seeds synthetic sample data only on an empty DB.
 * Set GOOGLE_CLIENT_ID secret/var to enable live Google Sign-In verification.
 */

export const WORKER_VERSION = '1.3.2';

const RATE_LIMIT_MAX_ATTEMPTS = 20;
const RATE_LIMIT_WINDOW_SECONDS = 15 * 60;
const MAX_SYNC_BATCH = 100;
const MAX_VILLAGE_IMPORT = 1000;
const MAX_BODY_BYTES_DEFAULT = 100 * 1024;
const MAX_BODY_BYTES_BATCH = 2 * 1024 * 1024;

const PERIOD_RE = /^\d{4}-(0[1-9]|1[0-2])$/;
const SHA256_RE = /^[a-f0-9]{64}$/i;
const USERNAME_RE = /^[a-zA-Z0-9._@-]{3,64}$/;
const CLIENT_UUID_RE = /^[a-zA-Z0-9._:-]{1,80}$/;
const VERSION_RE = /^[0-9]+(\.[0-9]+){0,3}(-[a-zA-Z0-9._-]+)?$/;
const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

const ALLOWED_ROLES = new Set(['admin', 'mandal', 'field']);
const ALLOWED_REPORT_WRITE_STATUSES = new Set(['Draft', 'Submitted']);

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization',
};

const SEC_HEADERS = {
  'X-Content-Type-Options': 'nosniff',
  'Referrer-Policy': 'strict-origin-when-cross-origin',
  'X-Frame-Options': 'DENY',
  'Strict-Transport-Security': 'max-age=31536000; includeSubDomains',
  'Permissions-Policy': 'camera=(), microphone=(), geolocation=()',
};

export const CSV_HEADERS = [
  'Submission timestamp', 'Reporting month', 'Mandal', 'RSK code', 'RSK name',
  'Gram Panchayat', 'Village', 'VAA name', 'VAHA name',
  'Cattle (number)', 'Buffaloes (number)', 'Sheep (number)', 'Goats (number)',
  'Dry fodder available', 'Green fodder available', 'Dry fodder required in 30 days', 'Green fodder required in 30 days',
  'Individual farmers growing fodder', 'Individual fodder area sown', 'Expected individual fodder production',
  'Community fodder area sown', 'Expected community production',
  'Tank-bed/community land proposed', 'Area actually sown on proposed land', 'Expected tank-bed production',
  'Seed variety required', 'Seed received', 'Seed distributed', 'Additional seed required', 'Farmers given seed',
  'Total livestock water troughs', 'Troughs with water', 'Troughs needing repair', 'Additional troughs required',
  'Livestock drinking water shortage', 'Drought/El Nino measures taken', 'Additional fodder needed immediately', 'Remarks / urgent issues',
  'Dry deficit MT', 'Green deficit MT', 'Expected production MT', 'Seed balance kg',
  'Troughs empty', 'Water fill %', 'Deficit flag', 'Critical (<50%)', 'Data check', 'Status', 'Verified by',
];

const REPORT_NUMERIC_RULES = {
  cattle: { int: true, max: 1_000_000 },
  buffalo: { int: true, max: 1_000_000 },
  sheep: { int: true, max: 1_000_000 },
  goats: { int: true, max: 1_000_000 },
  dry_available: { int: false, max: 1_000_000 },
  green_available: { int: false, max: 1_000_000 },
  dry_required: { int: false, max: 1_000_000 },
  green_required: { int: false, max: 1_000_000 },
  ind_farmers: { int: true, max: 1_000_000 },
  ind_acres: { int: false, max: 100_000 },
  ind_expected_mt: { int: false, max: 1_000_000 },
  comm_acres: { int: false, max: 100_000 },
  comm_expected_mt: { int: false, max: 1_000_000 },
  tank_proposed_acres: { int: false, max: 100_000 },
  tank_sown_acres: { int: false, max: 100_000 },
  tank_expected_mt: { int: false, max: 1_000_000 },
  seed_received_kg: { int: false, max: 1_000_000 },
  seed_distributed_kg: { int: false, max: 1_000_000 },
  seed_additional_kg: { int: false, max: 1_000_000 },
  farmers_given_seed: { int: true, max: 1_000_000 },
  trough_total: { int: true, max: 100_000 },
  trough_water: { int: true, max: 100_000 },
  trough_repair: { int: true, max: 100_000 },
  trough_additional: { int: true, max: 100_000 },
  immediate_fodder_needed_mt: { int: false, max: 1_000_000 },
};

const STATIC_MIME = {
  '.html': 'text/html; charset=utf-8',
  '.json': 'application/manifest+json; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.webp': 'image/webp',
  '.ico': 'image/x-icon',
};

function json(data, status = 200, extraHeaders = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      ...CORS_HEADERS,
      ...SEC_HEADERS,
      ...extraHeaders,
    },
  });
}

function err(message, status = 400, extra = {}, extraHeaders = {}) {
  return json({ error: message, ...extra }, status, extraHeaders);
}

function hex(bytes) {
  return Array.from(new Uint8Array(bytes)).map(b => b.toString(16).padStart(2, '0')).join('');
}

async function sha256Hex(str) {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(str));
  return hex(digest);
}

async function hashPassword(password, salt) {
  const enc = new TextEncoder();
  const key = await crypto.subtle.importKey('raw', enc.encode(password), 'PBKDF2', false, ['deriveBits']);
  const bits = await crypto.subtle.deriveBits(
    { name: 'PBKDF2', salt: enc.encode(salt), iterations: 50000, hash: 'SHA-256' },
    key,
    256
  );
  return hex(bits);
}

function timingSafeEqual(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string' || a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

function randomToken(bytes = 32) {
  const buf = new Uint8Array(bytes);
  crypto.getRandomValues(buf);
  return hex(buf);
}

function currentPeriod() {
  const d = new Date();
  return `${d.getUTCFullYear()}-${String(d.getUTCMonth() + 1).padStart(2, '0')}`;
}

export function isValidPeriod(period) {
  return typeof period === 'string' && PERIOD_RE.test(period.trim());
}

export function isValidSha256(value) {
  if (value == null || value === '') return true;
  return typeof value === 'string' && SHA256_RE.test(value.trim());
}

export function isValidHttpsUrl(value) {
  if (typeof value !== 'string') return false;
  const trimmed = value.trim();
  if (!trimmed || trimmed.length > 500 || !trimmed.startsWith('https://')) return false;
  try {
    const parsed = new URL(trimmed);
    return parsed.protocol === 'https:' && Boolean(parsed.hostname);
  } catch {
    return false;
  }
}

export function isValidClientUuid(value) {
  return typeof value === 'string' && CLIENT_UUID_RE.test(value.trim());
}

function cleanText(value, maxLen, fieldName) {
  if (value == null) return { ok: true, value: '' };
  const s = String(value).trim();
  if (s.length > maxLen) {
    return { ok: false, error: `${fieldName} exceeds maximum length of ${maxLen} characters.` };
  }
  return { ok: true, value: s };
}

function parseIsoTimestamp(value) {
  if (typeof value !== 'string' || !value.trim()) return null;
  const ms = Date.parse(value.trim());
  if (!Number.isFinite(ms)) return null;
  return ms;
}

function parseBoundedNumber(raw, fieldName, rule) {
  if (raw === undefined || raw === null || raw === '') return { ok: true, value: 0 };
  if (typeof raw === 'boolean') return { ok: false, error: `${fieldName} must be a valid number.` };
  const n = Number(raw);
  if (!Number.isFinite(n)) return { ok: false, error: `${fieldName} must be a valid finite number.` };
  if (n < 0) return { ok: false, error: `${fieldName} cannot be negative.` };
  if (n > rule.max) return { ok: false, error: `${fieldName} exceeds maximum allowed value (${rule.max}).` };
  return { ok: true, value: rule.int ? Math.round(n) : n };
}

export function validateRoleAndScope(role, mandal, rskCode) {
  if (!ALLOWED_ROLES.has(role)) {
    return 'Role must be one of: admin, mandal, field.';
  }
  if (role === 'mandal' && !String(mandal || '').trim()) {
    return 'mandal is required for mandal role.';
  }
  if (role === 'field' && !String(rskCode || '').trim()) {
    return 'rsk_code is required for field role.';
  }
  return null;
}

export function validateUserCreate(body) {
  const b = body && typeof body === 'object' ? body : {};
  const username = String(b.username || '').trim();
  if (!USERNAME_RE.test(username)) {
    return { ok: false, error: 'username must be 3-64 characters (letters, numbers, . _ @ -).' };
  }
  const dn = cleanText(b.display_name, 120, 'display_name');
  if (!dn.ok || !dn.value) return { ok: false, error: dn.ok ? 'display_name is required.' : dn.error };

  const emailRaw = String(b.email || '').trim().toLowerCase();
  if (emailRaw && (emailRaw.length > 254 || !EMAIL_RE.test(emailRaw))) {
    return { ok: false, error: 'Invalid email address.' };
  }

  const password = String(b.password || '');
  if (password.length < 12) return { ok: false, error: 'Password must be at least 12 characters.' };
  if (password.length > 128) return { ok: false, error: 'Password exceeds maximum length of 128 characters.' };

  const role = String(b.role || '').trim().toLowerCase();
  const m = cleanText(b.mandal, 120, 'mandal');
  if (!m.ok) return m;
  const r = cleanText(b.rsk_code, 40, 'rsk_code');
  if (!r.ok) return r;

  const roleErr = validateRoleAndScope(role, m.value, r.value);
  if (roleErr) return { ok: false, error: roleErr };

  return {
    ok: true,
    value: {
      username,
      display_name: dn.value,
      email: emailRaw || null,
      password,
      role,
      mandal: role === 'admin' ? '' : m.value,
      rsk_code: role === 'field' ? r.value : '',
      active: b.active === false ? 0 : 1,
    },
  };
}

export function validateUserPatch(body, existing) {
  const b = body && typeof body === 'object' ? body : {};
  const hasRoleChange = b.role !== undefined || b.mandal !== undefined || b.rsk_code !== undefined;

  const role = b.role !== undefined ? String(b.role || '').trim().toLowerCase() : existing.role;
  const mRes = b.mandal !== undefined ? cleanText(b.mandal, 120, 'mandal') : { ok: true, value: existing.mandal || '' };
  if (!mRes.ok) return mRes;
  const rRes = b.rsk_code !== undefined ? cleanText(b.rsk_code, 40, 'rsk_code') : { ok: true, value: existing.rsk_code || '' };
  if (!rRes.ok) return rRes;

  const dnRes = b.display_name !== undefined
    ? cleanText(b.display_name, 120, 'display_name')
    : { ok: true, value: existing.display_name };
  if (!dnRes.ok || !dnRes.value) return { ok: false, error: dnRes.ok ? 'display_name cannot be empty.' : dnRes.error };

  const active = b.active !== undefined ? (b.active ? 1 : 0) : Number(existing.active);

  if (hasRoleChange || (b.active === true && Number(existing.active) === 0)) {
    if (!ALLOWED_ROLES.has(role)) return { ok: false, error: 'Role must be one of: admin, mandal, field.' };
    if (active === 1) {
      const roleErr = validateRoleAndScope(role, mRes.value, rRes.value);
      if (roleErr) return { ok: false, error: roleErr };
    }
  }

  let password = null;
  if (b.password !== undefined && b.password !== null && b.password !== '') {
    const p = String(b.password);
    if (p.length < 12) return { ok: false, error: 'Password must be at least 12 characters.' };
    if (p.length > 128) return { ok: false, error: 'Password exceeds maximum length of 128 characters.' };
    password = p;
  }

  return {
    ok: true,
    value: {
      display_name: dnRes.value,
      role,
      mandal: role === 'admin' ? '' : mRes.value,
      rsk_code: role === 'field' ? rRes.value : '',
      active,
      password,
    },
  };
}

export function validateReportPayload(body, userRole = 'field') {
  const b = body && typeof body === 'object' ? body : {};
  const period = String(b.period || currentPeriod()).trim();
  if (!isValidPeriod(period)) {
    return { ok: false, error: 'period must be in YYYY-MM format (e.g. 2026-12).' };
  }

  if (b.client_uuid !== undefined && b.client_uuid !== null && b.client_uuid !== '' && !isValidClientUuid(String(b.client_uuid))) {
    return { ok: false, error: 'Invalid client_uuid format.' };
  }

  const textChecks = [
    ['vaa_name', 120, ''],
    ['vaha_name', 120, ''],
    ['seed_variety', 120, 'SSG (Sweet Sudan Grass)'],
    ['drought_measures', 120, 'None required'],
    ['remarks', 1000, ''],
  ];
  const texts = {};
  for (const [k, maxLen, fallback] of textChecks) {
    const raw = b[k] == null || String(b[k]).trim() === '' ? fallback : b[k];
    const res = cleanText(raw, maxLen, k);
    if (!res.ok) return res;
    texts[k] = res.value;
  }

  const nums = {};
  for (const [k, rule] of Object.entries(REPORT_NUMERIC_RULES)) {
    const res = parseBoundedNumber(b[k], k, rule);
    if (!res.ok) return res;
    nums[k] = res.value;
  }

  const reviewNoteRes = cleanText(b.review_note, 500, 'review_note');
  if (!reviewNoteRes.ok) return reviewNoteRes;

  const isVerifier = userRole === 'admin' || userRole === 'mandal';
  let status = 'Submitted';
  if (isVerifier && (b.status === 'Verified' || b.status === 'Needs Revision')) {
    status = b.status;
  } else if (ALLOWED_REPORT_WRITE_STATUSES.has(b.status)) {
    status = b.status;
  }
  const reviewNote = status === 'Needs Revision' ? reviewNoteRes.value : '';

  const waterShortage = b.water_shortage === true || b.water_shortage === 1 || b.water_shortage === '1' || b.water_shortage === 'Yes' ? 1 : 0;

  return {
    ok: true,
    value: {
      period,
      client_uuid: b.client_uuid ? String(b.client_uuid).trim() : null,
      updated_at: b.updated_at ? String(b.updated_at).trim() : null,
      status,
      review_note: reviewNote,
      water_shortage: waterShortage,
      ...texts,
      ...nums,
    },
  };
}

export function enrichReport(r) {
  const dryAvail = Number(r.dry_available || 0);
  const dryReq = Number(r.dry_required || 0);
  const greenAvail = Number(r.green_available || 0);
  const greenReq = Number(r.green_required || 0);
  const indExp = Number(r.ind_expected_mt || 0);
  const commExp = Number(r.comm_expected_mt || 0);
  const tankExp = Number(r.tank_expected_mt || 0);
  const seedRecv = Number(r.seed_received_kg || 0);
  const seedDist = Number(r.seed_distributed_kg || 0);
  const troughTotal = Number(r.trough_total || 0);
  const troughWater = Number(r.trough_water || 0);
  const troughRepair = Number(r.trough_repair || 0);
  const tankProposed = Number(r.tank_proposed_acres || 0);
  const tankSown = Number(r.tank_sown_acres || 0);

  const dryGap = dryAvail - dryReq;
  const greenGap = greenAvail - greenReq;
  const dryDeficit = Math.max(0, dryReq - dryAvail);
  const greenDeficit = Math.max(0, greenReq - greenAvail);
  // Expected future production is intentionally excluded from current physical stock.
  const expectedProduction = indExp + commExp + tankExp;
  const seedBalance = seedRecv - seedDist;
  const troughsEmpty = Math.max(0, troughTotal - troughWater);
  const waterFillPct = troughTotal > 0 ? (troughWater / troughTotal) * 100 : null;
  const hasDeficit = dryDeficit > 0 || greenDeficit > 0;
  const isCritical = (dryReq > 0 && dryAvail < dryReq / 2) ||
    (greenReq > 0 && greenAvail < greenReq / 2);

  const reviewIssues = [];
  if (troughWater > troughTotal) reviewIssues.push(`Troughs with water (${troughWater}) exceed total (${troughTotal})`);
  if (troughRepair > troughTotal) reviewIssues.push(`Troughs needing repair (${troughRepair}) exceed total (${troughTotal})`);
  if (seedDist > seedRecv) reviewIssues.push(`Seed distributed (${seedDist} kg) exceeds received (${seedRecv} kg)`);
  if (tankSown > tankProposed) reviewIssues.push(`Tank-bed sown (${tankSown} ac) exceeds proposed (${tankProposed} ac)`);

  return {
    ...r,
    water_shortage: Number(r.water_shortage) === 1,
    dry_gap: dryGap,
    green_gap: greenGap,
    dry_deficit: dryDeficit,
    green_deficit: greenDeficit,
    expected_production_mt: expectedProduction,
    seed_balance_kg: seedBalance,
    troughs_empty: troughsEmpty,
    water_fill_pct: waterFillPct,
    has_deficit: hasDeficit,
    deficit_flag: hasDeficit ? 'DEFICIT' : 'OK',
    is_critical: isCritical,
    review_issues: reviewIssues,
    data_check: reviewIssues.length > 0 ? 'REVIEW' : 'OK',
  };
}

export function csvEscape(v) {
  let s = v == null ? '' : String(v);
  // Neutralize spreadsheet formula injection on non-numeric strings (preserves negative numbers like "-5.00")
  if (typeof v === 'string' && /^[=+\-@\t\r]/.test(s) && !/^-?\d+(\.\d+)?$/.test(s)) {
    s = `'${s}`;
  }
  if (s.includes(',') || s.includes('"') || s.includes('\n') || s.includes('\r')) {
    return `"${s.replaceAll('"', '""')}"`;
  }
  return s;
}

export function publicUser(u, includeAdminFields = false) {
  const base = {
    id: u.id,
    username: u.username,
    display_name: u.display_name,
    email: u.email || null,
    role: u.role,
    mandal: u.mandal || '',
    rsk_code: u.rsk_code || '',
    active: Number(u.active) === 1,
  };
  if (includeAdminFields) {
    const hasPassword = Boolean(u.password_hash);
    const hasGoogle = Boolean(u.google_sub);
    base.auth_type = hasGoogle && hasPassword ? 'both' : (hasGoogle ? 'google' : 'local');
    base.created_at = u.created_at || null;
  }
  return base;
}

export function scopeWhere(user, vAlias = 'v') {
  if (!user) return { sql: 'AND 1=0', args: [] };
  if (user.role === 'admin') return { sql: '', args: [] };
  if (user.role === 'mandal') return { sql: `AND ${vAlias}.mandal = ?`, args: [user.mandal || ''] };
  return { sql: `AND ${vAlias}.rsk_code = ?`, args: [user.rsk_code || ''] };
}

export function canAccessVillage(user, village) {
  if (!user || !village) return false;
  if (user.role === 'admin') return true;
  if (user.role === 'mandal') return Boolean(user.mandal) && village.mandal === user.mandal;
  return Boolean(user.rsk_code) && village.rsk_code === user.rsk_code;
}

export function canModifyReport(user, existingReport) {
  if (!user) return false;
  if (!existingReport) return true;
  if (existingReport.status === 'Verified' && user.role === 'field') return false;
  return true;
}

async function readJsonBody(request, maxBytes = MAX_BODY_BYTES_DEFAULT) {
  const cl = Number(request.headers.get('Content-Length') || 0);
  if (cl > maxBytes) {
    return { ok: false, status: 413, error: 'Request payload is too large.' };
  }
  const text = await request.text();
  if (text.length > maxBytes) {
    return { ok: false, status: 413, error: 'Request payload is too large.' };
  }
  if (!text) return { ok: true, data: {} };
  try {
    const data = JSON.parse(text);
    if (!data || typeof data !== 'object' || Array.isArray(data)) {
      return { ok: false, status: 400, error: 'Request body must be a JSON object.' };
    }
    return { ok: true, data };
  } catch {
    return { ok: false, status: 400, error: 'Invalid JSON request body.' };
  }
}

function getClientIp(request) {
  const cfIp = request.headers.get('CF-Connecting-IP');
  if (cfIp) return cfIp.trim().slice(0, 128);
  const xff = request.headers.get('X-Forwarded-For');
  if (xff) return xff.split(',')[0].trim().slice(0, 128);
  return 'unknown';
}

async function checkRateLimit(env, bucket, maxAttempts = RATE_LIMIT_MAX_ATTEMPTS, windowSeconds = RATE_LIMIT_WINDOW_SECONDS) {
  const nowSec = Math.floor(Date.now() / 1000);
  const windowStart = Math.floor(nowSec / windowSeconds) * windowSeconds;
  const expiresAt = windowStart + windowSeconds;
  const retryAfter = Math.max(1, expiresAt - nowSec);
  try {
    await env.DB.prepare(`
      INSERT INTO rate_limits(bucket, window_start, count, expires_at)
      VALUES(?, ?, 1, ?)
      ON CONFLICT(bucket, window_start) DO UPDATE SET count = count + 1
    `).bind(bucket, windowStart, expiresAt).run();
    const row = await env.DB.prepare(
      'SELECT count FROM rate_limits WHERE bucket = ? AND window_start = ?'
    ).bind(bucket, windowStart).first();
    if (Math.random() < 0.05) {
      await env.DB.prepare('DELETE FROM rate_limits WHERE expires_at < ?').bind(nowSec).run();
    }
    const count = Number(row?.count || 0);
    if (count > maxAttempts) {
      return { allowed: false, retryAfter, count };
    }
    return { allowed: true, retryAfter: 0, count };
  } catch (e) {
    // Graceful fallback if 0002_prod_hardening.sql has not been applied yet.
    if (/no such table.*rate_limits/i.test(String(e?.message || e))) {
      console.warn(JSON.stringify({ warn: 'rate_limits table missing; apply migration 0002_prod_hardening.sql' }));
      return { allowed: true, retryAfter: 0, count: 0 };
    }
    throw e;
  }
}

async function ensureSeeded(env) {
  const userCount = await env.DB.prepare('SELECT COUNT(*) AS n FROM users').first();
  if (userCount && userCount.n > 0) return;

  const now = new Date().toISOString();
  const demoUsers = [
    ['admin', 'District Admin (Pilot)', null, 'PilotAdmin#2026', 'admin', '', ''],
    ['mandal_ptp', 'Mandal Verifier - Puttaparthi', null, 'PilotMandal#2026', 'mandal', 'Puttaparthi', ''],
    ['field_ptp01', 'VAA / VAHA - RSK-PTP-01', null, 'PilotField#2026', 'field', 'Puttaparthi', 'RSK-PTP-01'],
  ];
  for (const [username, display, email, pw, role, mandal, rsk] of demoUsers) {
    const salt = randomToken(12);
    const hash = await hashPassword(pw, salt);
    await env.DB.prepare(
      'INSERT OR IGNORE INTO users(username,display_name,email,password_hash,password_salt,role,mandal,rsk_code,active,created_at) VALUES(?,?,?,?,?,?,?,?,1,?)'
    ).bind(username, display, email, hash, salt, role, mandal, rsk, now).run();
  }

  const demoVillages = [
    ['RSK-PTP-01', 'Puttaparthi North RSK (Sample)', 'Puttaparthi', 'Puttaparthi GP', 'Puttaparthi Rural'],
    ['RSK-PTP-01', 'Puttaparthi North RSK (Sample)', 'Puttaparthi', 'Pedaballi GP', 'Pedaballi'],
    ['RSK-PTP-02', 'Brahmanapalli RSK (Sample)', 'Puttaparthi', 'Brahmanapalli GP', 'Brahmanapalli'],
    ['RSK-KDR-01', 'Kadiri East RSK (Sample)', 'Kadiri', 'Kutagulla GP', 'Kutagulla'],
    ['RSK-KDR-02', 'Muthyalacheruvu RSK (Sample)', 'Kadiri', 'Muthyalacheruvu GP', 'Muthyalacheruvu'],
    ['RSK-HDP-01', 'Kirikera RSK (Sample)', 'Hindupur', 'Kirikera GP', 'Kirikera'],
    ['RSK-HDP-02', 'Lepakshi Road RSK (Sample)', 'Hindupur', 'Kotnur GP', 'Kotnur'],
    ['RSK-DVM-01', 'Gotluru RSK (Sample)', 'Dharmavaram', 'Gotluru GP', 'Gotluru'],
    ['RSK-PNK-01', 'Penukonda South RSK (Sample)', 'Penukonda', 'Venkatareddypalli GP', 'Venkatareddypalli'],
    ['RSK-MDK-01', 'Madakasira West RSK (Sample)', 'Madakasira', 'R. Anantapuram GP', 'R. Anantapuram'],
  ];
  for (const [code, name, mandal, gp, village] of demoVillages) {
    await env.DB.prepare(
      'INSERT OR IGNORE INTO villages(rsk_code,rsk_name,mandal,gp,village,active) VALUES(?,?,?,?,?,1)'
    ).bind(code, name, mandal, gp, village).run();
  }

  const { results: vs } = await env.DB.prepare('SELECT * FROM villages').all();
  const findV = name => vs.find(v => v.village === name)?.id;
  const period = currentPeriod();

  const samples = [
    ['Puttaparthi Rural', 'Sample VAA 01', 'Sample VAHA 01', 320, 185, 640, 280, 210, 145, 180, 130, 24, 18.5, 42, 4, 11.5, 6, 4.5, 10, 'SSG (Sweet Sudan Grass)', 250, 190, 50, 32, 14, 13, 1, 2, 0, 'Fodder seed distribution initiated', 0, 'Sample baseline report — adequate 30-day stock.', 'Verified', 'mandal_ptp'],
    ['Pedaballi', 'Sample VAA 01', 'Sample VAHA 01', 260, 140, 790, 310, 110, 95, 165, 105, 15, 10, 22, 2, 5, 5, 2.5, 6, 'Sorghum (Jowar Fodder)', 180, 165, 120, 26, 10, 7, 2, 3, 1, 'Tank-bed / community sowing started', 35, 'Sample: needs additional dry fodder bales.', 'Submitted', null],
    ['Kutagulla', 'Sample VAA 04', 'Sample VAHA 04', 410, 120, 1150, 480, 85, 40, 230, 150, 9, 6.5, 14, 0, 0, 8, 1, 2.5, 'SSG (Sweet Sudan Grass)', 300, 280, 250, 48, 12, 4, 5, 6, 1, 'Emergency dry fodder transport requested', 110, 'Sample CRITICAL shortage alert.', 'Submitted', null],
    ['Muthyalacheruvu', 'Sample VAA 05', 'Sample VAHA 05', 290, 95, 820, 360, 140, 80, 155, 100, 18, 12, 28, 3, 7.5, 4, 4.5, 9, 'Co-4 / Hybrid Napier', 120, 100, 80, 21, 9, 10, 2, 2, 0, 'Awareness / advisory issued', 15, 'Sample: verify trough count and tank-bed acreage.', 'Needs Revision', null],
    ['Kirikera', 'Sample VAA 06', 'Sample VAHA 06', 360, 220, 510, 230, 245, 175, 195, 140, 31, 24, 58, 5.5, 14, 4, 3.5, 8.5, 'Maize Fodder', 220, 180, 40, 35, 15, 14, 0, 1, 0, 'None required', 0, 'Sample verified healthy green & dry buffer.', 'Verified', 'admin'],
    ['Gotluru', 'Sample VAA 08', 'Sample VAHA 08', 275, 160, 940, 410, 130, 42, 170, 120, 12, 8.5, 19, 1.5, 3.5, 6.5, 2, 4.5, 'Cowpea', 200, 170, 150, 30, 11, 6, 3, 4, 1, 'Drinking water tanker / trough refill', 60, 'Sample: urgent tanker refill requested.', 'Submitted', null],
    ['Venkatareddypalli', 'Sample VAA 09', 'Sample VAHA 09', 215, 110, 680, 260, 128, 98, 145, 92, 19, 14, 31, 2.5, 6, 3, 2.5, 5.5, 'Stylo / Legume', 140, 110, 60, 22, 8, 7, 1, 1, 0, 'Multiple measures in progress', 10, 'Sample: dry fodder reserve monitored weekly.', 'Verified', 'admin'],
    ['Brahmanapalli', 'Sample VAA 02', 'Sample VAHA 02', 190, 90, 490, 190, 95, 70, 120, 80, 10, 7, 15, 1, 2.5, 2, 1, 2, 'SSG (Sweet Sudan Grass)', 100, 65, 35, 14, 7, 5, 1, 2, 0, 'Awareness / advisory issued', 0, 'Sample draft awaiting field count.', 'Draft', null],
  ];

  for (const s of samples) {
    const vid = findV(s[0]);
    if (!vid) continue;
    await env.DB.prepare(`
      INSERT OR IGNORE INTO reports(
        client_uuid,village_id,period,vaa_name,vaha_name,cattle,buffalo,sheep,goats,
        dry_available,green_available,dry_required,green_required,
        ind_farmers,ind_acres,ind_expected_mt,comm_acres,comm_expected_mt,
        tank_proposed_acres,tank_sown_acres,tank_expected_mt,
        seed_variety,seed_received_kg,seed_distributed_kg,seed_additional_kg,farmers_given_seed,
        trough_total,trough_water,trough_repair,trough_additional,water_shortage,
        drought_measures,immediate_fodder_needed_mt,remarks,status,verified_by,verified_at,updated_at
      ) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)
    `).bind(
      crypto.randomUUID(), vid, period, ...s.slice(1, 34), s[33] ? now : null, now
    ).run();
  }

  await env.DB.prepare(
    'INSERT OR IGNORE INTO app_releases(version,build_number,download_url,release_notes,force_update,published_at) VALUES(?,?,?,?,0,?)'
  ).bind(
    '1.3.2',
    6,
    `https://github.com/${env.GITHUB_REPO || 'fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management'}/releases/download/v1.3.2-pilot/SSS-RSK-FMIS-v1.3.2-pilot.apk`,
    'Production hardening: HSTS & Permissions-Policy headers, CI/CD fixes, Android backup disabled, CSV formula neutralization, session revocation & expiry handling.',
    now
  ).run();
}

async function createSession(env, userId) {
  const token = randomToken(32);
  const tokenHash = await sha256Hex(token);
  const now = new Date();
  const exp = new Date(now.getTime() + 7 * 24 * 3600 * 1000);
  await env.DB.prepare('INSERT INTO sessions(token_hash,user_id,expires_at,created_at) VALUES(?,?,?,?)')
    .bind(tokenHash, userId, exp.toISOString(), now.toISOString()).run();
  return token;
}

async function getSessionUser(request, env) {
  const auth = request.headers.get('Authorization') || '';
  if (!auth.startsWith('Bearer ')) return null;
  const token = auth.slice(7).trim();
  if (!token || token.length > 256) return null;
  const tokenHash = await sha256Hex(token);
  const row = await env.DB.prepare(`
    SELECT u.id, u.username, u.display_name, u.email, u.role, u.mandal, u.rsk_code, u.active, s.expires_at
    FROM sessions s JOIN users u ON u.id = s.user_id
    WHERE s.token_hash = ? AND u.active = 1
  `).bind(tokenHash).first();
  if (!row) return null;
  if (new Date(row.expires_at) < new Date()) {
    await env.DB.prepare('DELETE FROM sessions WHERE token_hash = ?').bind(tokenHash).run();
    return null;
  }
  return row;
}

async function logAudit(env, reportId, actor, action, note = '') {
  await env.DB.prepare('INSERT INTO audit_log(report_id,actor,action,note,created_at) VALUES(?,?,?,?,?)')
    .bind(reportId, String(actor || '').slice(0, 64), String(action || '').slice(0, 80), String(note || '').slice(0, 500), new Date().toISOString()).run();
}

function reportValueArray(v, updatedAt) {
  return [
    v.vaa_name, v.vaha_name,
    v.cattle, v.buffalo, v.sheep, v.goats,
    v.dry_available, v.green_available, v.dry_required, v.green_required,
    v.ind_farmers, v.ind_acres, v.ind_expected_mt,
    v.comm_acres, v.comm_expected_mt,
    v.tank_proposed_acres, v.tank_sown_acres, v.tank_expected_mt,
    v.seed_variety,
    v.seed_received_kg, v.seed_distributed_kg, v.seed_additional_kg, v.farmers_given_seed,
    v.trough_total, v.trough_water, v.trough_repair, v.trough_additional,
    v.water_shortage,
    v.drought_measures,
    v.immediate_fodder_needed_mt,
    v.remarks,
    v.status,
    updatedAt,
  ];
}

async function resolveVillage(env, item) {
  const villageId = Number(item.village_id || 0);
  if (Number.isInteger(villageId) && villageId > 0) {
    const v = await env.DB.prepare('SELECT * FROM villages WHERE id = ?').bind(villageId).first();
    if (v) return v;
  }
  if (item.rsk_code && item.village) {
    const rsk = String(item.rsk_code).trim();
    const vil = String(item.village).trim();
    const gp = String(item.gp || '').trim();
    if (gp) {
      const exact = await env.DB.prepare(
        'SELECT * FROM villages WHERE rsk_code = ? AND gp = ? AND village = ? LIMIT 1'
      ).bind(rsk, gp, vil).first();
      if (exact) return exact;
    }
    return await env.DB.prepare(
      'SELECT * FROM villages WHERE rsk_code = ? AND village = ? LIMIT 1'
    ).bind(rsk, vil).first();
  }
  return null;
}

async function insertReport(env, villageId, userId, clientUuid, v, updatedAt, actor = null) {
  const vals = reportValueArray(v, updatedAt);
  const verifiedBy = v.status === 'Verified' ? (actor || null) : null;
  const verifiedAt = v.status === 'Verified' ? updatedAt : null;
  const reviewNote = v.status === 'Needs Revision' ? (v.review_note || '') : '';
  const res = await env.DB.prepare(`
    INSERT INTO reports(
      client_uuid,village_id,period,created_by,
      vaa_name,vaha_name,cattle,buffalo,sheep,goats,
      dry_available,green_available,dry_required,green_required,
      ind_farmers,ind_acres,ind_expected_mt,comm_acres,comm_expected_mt,
      tank_proposed_acres,tank_sown_acres,tank_expected_mt,
      seed_variety,seed_received_kg,seed_distributed_kg,seed_additional_kg,farmers_given_seed,
      trough_total,trough_water,trough_repair,trough_additional,water_shortage,
      drought_measures,immediate_fodder_needed_mt,remarks,status,updated_at,
      review_note,verified_by,verified_at
    ) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)
  `).bind(clientUuid, villageId, v.period, userId, ...vals, reviewNote, verifiedBy, verifiedAt).run();
  return res.meta.last_row_id;
}

async function updateReport(env, reportId, v, updatedAt, actor = null) {
  const vals = reportValueArray(v, updatedAt);
  const verifiedBy = v.status === 'Verified' ? (actor || null) : null;
  const verifiedAt = v.status === 'Verified' ? updatedAt : null;
  const reviewNote = v.status === 'Needs Revision' ? (v.review_note || '') : '';
  await env.DB.prepare(`
    UPDATE reports SET
      vaa_name=?,vaha_name=?,cattle=?,buffalo=?,sheep=?,goats=?,
      dry_available=?,green_available=?,dry_required=?,green_required=?,
      ind_farmers=?,ind_acres=?,ind_expected_mt=?,comm_acres=?,comm_expected_mt=?,
      tank_proposed_acres=?,tank_sown_acres=?,tank_expected_mt=?,
      seed_variety=?,seed_received_kg=?,seed_distributed_kg=?,seed_additional_kg=?,farmers_given_seed=?,
      trough_total=?,trough_water=?,trough_repair=?,trough_additional=?,water_shortage=?,
      drought_measures=?,immediate_fodder_needed_mt=?,remarks=?,status=?,updated_at=?,
      review_note=?,verified_by=?,verified_at=?
    WHERE id=?
  `).bind(...vals, reviewNote, verifiedBy, verifiedAt, reportId).run();
}

async function fetchJoinedReport(env, reportId) {
  return await env.DB.prepare(`
    SELECT r.*, v.mandal, v.rsk_code, v.rsk_name, v.gp, v.village
    FROM reports r JOIN villages v ON v.id = r.village_id WHERE r.id = ?
  `).bind(reportId).first();
}

export default {
  async fetch(request, env) {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: { ...CORS_HEADERS, ...SEC_HEADERS } });
    }

    const url = new URL(request.url);
    const path = url.pathname;

    if (!path.startsWith('/api/')) {
      if (env.ASSETS) {
        try {
          const assetResp = await env.ASSETS.fetch(request);
          const headers = new Headers(assetResp.headers);
          for (const [k, val] of Object.entries(SEC_HEADERS)) headers.set(k, val);
          return new Response(assetResp.body, { status: assetResp.status, headers });
        } catch (_) {}
      }
      const repo = env.GITHUB_REPO || 'fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management';
      const rel = path === '/' ? '/index.html' : path;
      const isAllowedStatic = (
        rel === '/index.html' ||
        rel === '/manifest.json' ||
        rel === '/sw.js' ||
        rel.startsWith('/assets/')
      ) && !rel.includes('..');
      if (!isAllowedStatic) {
        return new Response('Not found', { status: 404, headers: SEC_HEADERS });
      }
      const ext = rel.slice(rel.lastIndexOf('.')).toLowerCase();
      const mime = STATIC_MIME[ext] || 'application/octet-stream';
      const rawUrl = `https://raw.githubusercontent.com/${repo}/main/web_portal/public${rel}`;
      const cache = caches.default;
      const cacheKey = new Request(url.toString(), { method: 'GET' });
      const cached = await cache.match(cacheKey);
      if (cached) return cached;
      const upstream = await fetch(rawUrl);
      if (!upstream.ok) return new Response('Asset unavailable', { status: 502, headers: SEC_HEADERS });
      const maxAge = (rel === '/index.html' || rel === '/sw.js' || rel === '/manifest.json') ? 300 : 86400;
      const resp = new Response(upstream.body, {
        status: 200,
        headers: {
          'Content-Type': mime,
          'Cache-Control': `public, max-age=${maxAge}`,
          ...SEC_HEADERS,
        },
      });
      await cache.put(cacheKey, resp.clone());
      return resp;
    }

    try {
      // Lightweight health check — does not trigger seeding
      if (path === '/api/health' && request.method === 'GET') {
        try {
          const ping = await env.DB.prepare('SELECT 1 AS ok').first();
          const ok = Number(ping?.ok) === 1;
          return json(
            { ok, db: ok ? 'ok' : 'error', version: WORKER_VERSION, time: new Date().toISOString() },
            ok ? 200 : 503
          );
        } catch (e) {
          console.error(JSON.stringify({ path, error: String(e?.message || e) }));
          return json(
            { ok: false, db: 'error', version: WORKER_VERSION, time: new Date().toISOString() },
            503
          );
        }
      }

      await ensureSeeded(env);

      // Public config (tells Web & Android whether Google Sign-In is configured)
      if (path === '/api/config' && request.method === 'GET') {
        return json({
          pilot_mode: env.PILOT_MODE === 'true',
          google_enabled: Boolean(env.GOOGLE_CLIENT_ID),
          google_client_id: env.GOOGLE_CLIENT_ID || null,
          github_repo: env.GITHUB_REPO || 'fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management',
          version: WORKER_VERSION,
        });
      }

      // Public APK auto-update version check (supports optional sha256)
      if (path === '/api/version' && request.method === 'GET') {
        let rel;
        try {
          rel = await env.DB.prepare(
            'SELECT version, build_number, download_url, release_notes, force_update, sha256, published_at FROM app_releases ORDER BY build_number DESC, id DESC LIMIT 1'
          ).first();
        } catch (e) {
          if (/no such column.*sha256/i.test(String(e?.message || e))) {
            rel = await env.DB.prepare(
              'SELECT version, build_number, download_url, release_notes, force_update, published_at FROM app_releases ORDER BY build_number DESC, id DESC LIMIT 1'
            ).first();
          } else {
            throw e;
          }
        }
        if (!rel) return err('No release published yet', 404);
        return json({
          version: rel.version,
          tag: `v${rel.version}-pilot`,
          build_number: rel.build_number,
          download_url: rel.download_url,
          release_notes: rel.release_notes,
          force_update: Number(rel.force_update) === 1,
          sha256: rel.sha256 ? String(rel.sha256).toLowerCase() : null,
          published_at: rel.published_at,
        });
      }

      // Password login (D1-backed rate limited: 20 / IP / 15 min)
      if (path === '/api/auth/login' && request.method === 'POST') {
        const ip = getClientIp(request);
        const rl = await checkRateLimit(env, `login:${ip}`);
        if (!rl.allowed) {
          return err(
            'Too many login attempts. Please try again later.',
            429,
            { retry_after_seconds: rl.retryAfter },
            { 'Retry-After': String(rl.retryAfter) }
          );
        }

        const parsed = await readJsonBody(request);
        if (!parsed.ok) return err(parsed.error, parsed.status);
        const username = String(parsed.data.username || '').trim();
        const password = String(parsed.data.password || '');
        if (!username || !password) return err('Enter both username and password.', 400);
        if (username.length > 128 || password.length > 256) return err('Invalid credentials length.', 400);

        const u = await env.DB.prepare('SELECT * FROM users WHERE username = ? AND active = 1').bind(username).first();
        if (!u || !u.password_hash) return err('Invalid username or password.', 401);
        const actual = await hashPassword(password, u.password_salt);
        if (!timingSafeEqual(actual, u.password_hash)) return err('Invalid username or password.', 401);
        const token = await createSession(env, u.id);
        return json({ token, user: publicUser(u) });
      }

      // Real Google ID token login (rate limited + audience/issuer/email_verified/expiry checks)
      if (path === '/api/auth/google' && request.method === 'POST') {
        const ip = getClientIp(request);
        const rl = await checkRateLimit(env, `google:${ip}`);
        if (!rl.allowed) {
          return err(
            'Too many Google sign-in attempts. Please try again later.',
            429,
            { retry_after_seconds: rl.retryAfter },
            { 'Retry-After': String(rl.retryAfter) }
          );
        }

        if (!env.GOOGLE_CLIENT_ID) {
          return err(
            'Google Sign-In is currently unavailable. Please sign in with your username and password.',
            501,
            { code: 'GOOGLE_NOT_CONFIGURED' }
          );
        }

        const parsed = await readJsonBody(request);
        if (!parsed.ok) return err(parsed.error, parsed.status);
        const idToken = String(parsed.data.id_token || '').trim();
        if (!idToken || idToken.length > 4096) return err('Valid Google ID token is required.', 400);

        const verifyRes = await fetch(`https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(idToken)}`);
        if (!verifyRes.ok) return err('Google token verification failed.', 401);
        const info = await verifyRes.json();

        const allowedAudiences = String(env.GOOGLE_CLIENT_ID).split(',').map(s => s.trim()).filter(Boolean);
        if (!allowedAudiences.includes(info.aud)) return err('Google token audience mismatch.', 401);
        if (info.iss && !['accounts.google.com', 'https://accounts.google.com'].includes(info.iss)) {
          return err('Google token issuer mismatch.', 401);
        }
        if (String(info.email_verified) !== 'true') return err('Google account email is not verified.', 401);
        if (!info.sub || !info.email) return err('Google token missing required claims.', 401);
        if (Number(info.exp) * 1000 < Date.now()) return err('Google token expired.', 401);

        const email = String(info.email).trim().toLowerCase();
        const sub = String(info.sub).trim();
        const displayName = String(info.name || email).trim().slice(0, 120);

        let user = await env.DB.prepare('SELECT * FROM users WHERE google_sub = ? OR email = ?').bind(sub, email).first();
        if (!user) {
          // Least-privilege onboarding: new Google accounts start as unscoped 'field' until Admin assigns RSK/Mandal.
          const prefix = email.split('@')[0].replace(/[^a-zA-Z0-9_]/g, '_').slice(0, 40) || 'user';
          const username = `g_${prefix}_${sub.slice(-4)}`;
          const now = new Date().toISOString();
          await env.DB.prepare(
            'INSERT INTO users(username,display_name,email,google_sub,role,mandal,rsk_code,active,created_at) VALUES(?,?,?,?,\'field\',\'\',\'\',1,?)'
          ).bind(username, displayName, email, sub, now).run();
          user = await env.DB.prepare('SELECT * FROM users WHERE google_sub = ?').bind(sub).first();
          await logAudit(env, null, username, 'google_onboarded', `Unscoped Google account created (${email})`);
        } else if (!user.google_sub) {
          await env.DB.prepare('UPDATE users SET google_sub = ? WHERE id = ?').bind(sub, user.id).run();
        }
        if (!user || !user.active) return err('Account is deactivated.', 403);
        const token = await createSession(env, user.id);
        return json({ token, user: publicUser(user) });
      }

      // Authenticated routes
      const user = await getSessionUser(request, env);
      if (!user) return err('Authentication required.', 401);

      if (path === '/api/auth/me' && request.method === 'GET') {
        return json({ user: publicUser(user) });
      }

      if (path === '/api/auth/logout' && request.method === 'POST') {
        const token = (request.headers.get('Authorization') || '').slice(7).trim();
        if (token) await env.DB.prepare('DELETE FROM sessions WHERE token_hash = ?').bind(await sha256Hex(token)).run();
        return json({ ok: true });
      }

      // Admin User Management
      if (path === '/api/users' && request.method === 'GET') {
        if (user.role !== 'admin') return err('Admin access required.', 403);
        const { results } = await env.DB.prepare(
          'SELECT id, username, display_name, email, google_sub, password_hash, role, mandal, rsk_code, active, created_at FROM users ORDER BY role, username'
        ).all();
        return json({ users: results.map(u => publicUser(u, true)) });
      }

      if (path === '/api/users' && request.method === 'POST') {
        if (user.role !== 'admin') return err('Admin access required.', 403);
        const parsed = await readJsonBody(request);
        if (!parsed.ok) return err(parsed.error, parsed.status);
        const check = validateUserCreate(parsed.data);
        if (!check.ok) return err(check.error, 400);
        const nu = check.value;

        const existingUser = await env.DB.prepare('SELECT id FROM users WHERE username = ?').bind(nu.username).first();
        if (existingUser) return err('Username already exists.', 409);
        if (nu.email) {
          const existingEmail = await env.DB.prepare('SELECT id FROM users WHERE email = ?').bind(nu.email).first();
          if (existingEmail) return err('Email is already registered.', 409);
        }

        const salt = randomToken(16);
        const hash = await hashPassword(nu.password, salt);
        const now = new Date().toISOString();
        const res = await env.DB.prepare(
          'INSERT INTO users(username,display_name,email,password_hash,password_salt,role,mandal,rsk_code,active,created_at) VALUES(?,?,?,?,?,?,?,?,?,?)'
        ).bind(nu.username, nu.display_name, nu.email, hash, salt, nu.role, nu.mandal, nu.rsk_code, nu.active, now).run();

        const created = await env.DB.prepare(
          'SELECT id, username, display_name, email, google_sub, password_hash, role, mandal, rsk_code, active, created_at FROM users WHERE id = ?'
        ).bind(res.meta.last_row_id).first();
        await logAudit(env, null, user.username, 'user_created', `${nu.username} (${nu.role})`);
        return json({ user: publicUser(created, true) }, 201);
      }

      const userPatchMatch = path.match(/^\/api\/users\/(\d+)$/);
      if (userPatchMatch && request.method === 'PATCH') {
        if (user.role !== 'admin') return err('Admin access required.', 403);
        const targetId = Number(userPatchMatch[1]);
        const existing = await env.DB.prepare('SELECT * FROM users WHERE id = ?').bind(targetId).first();
        if (!existing) return err('User not found.', 404);

        const parsed = await readJsonBody(request);
        if (!parsed.ok) return err(parsed.error, parsed.status);
        const check = validateUserPatch(parsed.data, existing);
        if (!check.ok) return err(check.error, 400);
        const upd = check.value;

        if (targetId === user.id && upd.active === 0) {
          return err('You cannot deactivate your own admin account.', 400);
        }
        if (targetId === user.id && upd.role !== 'admin') {
          return err('You cannot remove admin role from your own account.', 400);
        }

        if (upd.password) {
          const salt = randomToken(16);
          const hash = await hashPassword(upd.password, salt);
          await env.DB.prepare(
            'UPDATE users SET display_name=?, role=?, mandal=?, rsk_code=?, active=?, password_hash=?, password_salt=? WHERE id=?'
          ).bind(upd.display_name, upd.role, upd.mandal, upd.rsk_code, upd.active, hash, salt, targetId).run();
        } else {
          await env.DB.prepare(
            'UPDATE users SET display_name=?, role=?, mandal=?, rsk_code=?, active=? WHERE id=?'
          ).bind(upd.display_name, upd.role, upd.mandal, upd.rsk_code, upd.active, targetId).run();
        }

        if (upd.active === 0) {
          await env.DB.prepare('DELETE FROM sessions WHERE user_id = ?').bind(targetId).run();
        }

        const updated = await env.DB.prepare(
          'SELECT id, username, display_name, email, google_sub, password_hash, role, mandal, rsk_code, active, created_at FROM users WHERE id = ?'
        ).bind(targetId).first();
        const scopeNote = upd.role === 'admin' ? 'district' : (upd.mandal || upd.rsk_code || 'unscoped');
        await logAudit(env, null, user.username, 'user_updated', `${updated.username}: ${upd.role}/${scopeNote} active=${upd.active}`);
        return json({ user: publicUser(updated, true) });
      }

      // Admin Audit Log (latest 100 entries)
      if (path === '/api/audit' && request.method === 'GET') {
        if (user.role !== 'admin') return err('Admin access required.', 403);
        const reportIdParam = url.searchParams.get('report_id');
        if (reportIdParam !== null && reportIdParam !== '') {
          const rid = Number(reportIdParam);
          if (!Number.isInteger(rid) || rid <= 0) return err('Invalid report_id filter.', 400);
          const { results } = await env.DB.prepare(
            'SELECT id, report_id, actor, action, note, created_at FROM audit_log WHERE report_id = ? ORDER BY id DESC LIMIT 100'
          ).bind(rid).all();
          return json({ audit: results });
        }
        const { results } = await env.DB.prepare(
          'SELECT id, report_id, actor, action, note, created_at FROM audit_log ORDER BY id DESC LIMIT 100'
        ).all();
        return json({ audit: results });
      }

      // Villages
      if (path === '/api/villages' && request.method === 'GET') {
        const sc = scopeWhere(user, 'v');
        const { results } = await env.DB.prepare(
          `SELECT v.* FROM villages v WHERE 1=1 ${sc.sql} ORDER BY v.mandal, v.rsk_code, v.gp, v.village`
        ).bind(...sc.args).all();
        return json({ villages: results });
      }

      if (path === '/api/villages' && request.method === 'POST') {
        if (user.role !== 'admin') return err('Admin access required.', 403);
        const parsed = await readJsonBody(request);
        if (!parsed.ok) return err(parsed.error, parsed.status);
        const b = parsed.data;
        const code = cleanText(b.rsk_code, 40, 'rsk_code');
        const mandal = cleanText(b.mandal, 120, 'mandal');
        const village = cleanText(b.village, 120, 'village');
        const name = cleanText(b.rsk_name || code.value, 120, 'rsk_name');
        const gp = cleanText(b.gp || village.value, 120, 'gp');
        if (!code.ok || !mandal.ok || !village.ok || !name.ok || !gp.ok) {
          return err(code.error || mandal.error || village.error || name.error || gp.error, 400);
        }
        if (!code.value || !mandal.value || !village.value) {
          return err('rsk_code, mandal, and village are required.', 400);
        }
        const active = b.active === false ? 0 : 1;
        // Preserve village.id on conflict so existing reports.village_id references stay intact.
        await env.DB.prepare(`
          INSERT INTO villages(rsk_code,rsk_name,mandal,gp,village,active) VALUES(?,?,?,?,?,?)
          ON CONFLICT(rsk_code, gp, village) DO UPDATE SET
            rsk_name = excluded.rsk_name,
            mandal = excluded.mandal,
            active = excluded.active
        `).bind(code.value, name.value, mandal.value, gp.value, village.value, active).run();
        const saved = await env.DB.prepare(
          'SELECT * FROM villages WHERE rsk_code = ? AND gp = ? AND village = ?'
        ).bind(code.value, gp.value, village.value).first();
        await logAudit(env, null, user.username, 'village_upserted', `${code.value}/${village.value}`);
        return json({ ok: true, village: saved }, 201);
      }

      if (path === '/api/villages/import' && request.method === 'POST') {
        if (user.role !== 'admin') return err('Admin access required.', 403);
        const parsed = await readJsonBody(request, MAX_BODY_BYTES_BATCH);
        if (!parsed.ok) return err(parsed.error, parsed.status);
        const items = Array.isArray(parsed.data.villages) ? parsed.data.villages : [];
        if (items.length === 0) return err('No villages provided.', 400);
        if (items.length > MAX_VILLAGE_IMPORT) {
          return err(`Maximum ${MAX_VILLAGE_IMPORT} villages allowed per import.`, 400);
        }

        let imported = 0;
        let skipped = 0;
        const stmts = [];
        for (const it of items) {
          if (!it || typeof it !== 'object') { skipped++; continue; }
          const code = cleanText(it.rsk_code, 40, 'rsk_code');
          const mandal = cleanText(it.mandal, 120, 'mandal');
          const village = cleanText(it.village, 120, 'village');
          if (!code.ok || !mandal.ok || !village.ok || !code.value || !mandal.value || !village.value) {
            skipped++;
            continue;
          }
          const name = cleanText(it.rsk_name || code.value, 120, 'rsk_name');
          const gp = cleanText(it.gp || village.value, 120, 'gp');
          if (!name.ok || !gp.ok) { skipped++; continue; }
          stmts.push(env.DB.prepare(`
            INSERT INTO villages(rsk_code,rsk_name,mandal,gp,village,active) VALUES(?,?,?,?,?,?)
            ON CONFLICT(rsk_code, gp, village) DO UPDATE SET
              rsk_name = excluded.rsk_name,
              mandal = excluded.mandal,
              active = excluded.active
          `).bind(code.value, name.value, mandal.value, gp.value, village.value, it.active === false ? 0 : 1));
          imported++;
        }
        if (stmts.length > 0) await env.DB.batch(stmts);
        await logAudit(env, null, user.username, 'villages_imported', `imported=${imported}, skipped=${skipped}`);
        return json({ imported, skipped });
      }

      // Dashboard aggregation
      if (path === '/api/dashboard' && request.method === 'GET') {
        const rawPeriod = url.searchParams.get('period');
        const period = rawPeriod ? rawPeriod.trim() : currentPeriod();
        if (!isValidPeriod(period)) return err('period must be in YYYY-MM format.', 400);

        const sc = scopeWhere(user, 'v');
        const { results: villages } = await env.DB.prepare(
          `SELECT v.* FROM villages v WHERE v.active = 1 ${sc.sql}`
        ).bind(...sc.args).all();
        const { results: rawReports } = await env.DB.prepare(`
          SELECT r.*, v.mandal, v.rsk_code, v.rsk_name, v.gp, v.village
          FROM reports r JOIN villages v ON v.id = r.village_id
          WHERE r.period = ? ${sc.sql}
        `).bind(period, ...sc.args).all();

        const reports = rawReports.map(enrichReport);
        const counted = reports.filter(r => r.status !== 'Draft');
        const reportedIds = new Set(counted.map(r => r.village_id));
        const sum = k => counted.reduce((a, r) => a + Number(r[k] || 0), 0);

        const stats = {
          period,
          assigned_villages: villages.length,
          distinct_rsks: new Set(villages.map(v => v.rsk_code)).size,
          submitted_reports: counted.length,
          verified_reports: counted.filter(r => r.status === 'Verified').length,
          draft_reports: reports.filter(r => r.status === 'Draft').length,
          pending_villages: villages.filter(v => !reportedIds.has(v.id)).length,
          adequate_villages: counted.filter(r => !r.has_deficit).length,
          deficit_villages: counted.filter(r => r.has_deficit).length,
          critical_villages: counted.filter(r => r.is_critical).length,
          review_flags: counted.filter(r => r.data_check === 'REVIEW').length,
          cattle: sum('cattle'),
          buffalo: sum('buffalo'),
          sheep: sum('sheep'),
          goats: sum('goats'),
          dry_available_mt: sum('dry_available'),
          dry_required_mt: sum('dry_required'),
          dry_deficit_mt: sum('dry_deficit'),
          green_available_mt: sum('green_available'),
          green_required_mt: sum('green_required'),
          green_deficit_mt: sum('green_deficit'),
          expected_production_mt: sum('expected_production_mt'),
          seed_balance_kg: sum('seed_balance_kg'),
          trough_total: sum('trough_total'),
          trough_water: sum('trough_water'),
          trough_empty: sum('troughs_empty'),
          trough_repair: sum('trough_repair'),
        };

        const mandalNames = [...new Set(villages.map(v => v.mandal))].sort();
        const mandalSummary = mandalNames.map(m => {
          const mv = villages.filter(v => v.mandal === m);
          const mr = counted.filter(r => r.mandal === m);
          const ms = k => mr.reduce((a, r) => a + Number(r[k] || 0), 0);
          return {
            mandal: m,
            assigned_villages: mv.length,
            reported_villages: mr.length,
            distinct_rsks: new Set(mv.map(v => v.rsk_code)).size,
            dry_deficit_mt: ms('dry_deficit'),
            green_deficit_mt: ms('green_deficit'),
            expected_production_mt: ms('expected_production_mt'),
            seed_balance_kg: ms('seed_balance_kg'),
            trough_empty: ms('troughs_empty'),
            trough_repair: ms('trough_repair'),
            deficit_villages: mr.filter(r => r.has_deficit).length,
            review_flags: mr.filter(r => r.data_check === 'REVIEW').length,
          };
        });

        return json({ stats, mandal_summary: mandalSummary });
      }

      // Reports list
      if (path === '/api/reports' && request.method === 'GET') {
        const rawPeriod = url.searchParams.get('period');
        const period = rawPeriod ? rawPeriod.trim() : null;
        if (period && !isValidPeriod(period)) return err('period must be in YYYY-MM format.', 400);
        const sc = scopeWhere(user, 'v');
        const pClause = period ? 'AND r.period = ?' : '';
        const args = period ? [period, ...sc.args] : sc.args;
        const { results } = await env.DB.prepare(`
          SELECT r.*, v.mandal, v.rsk_code, v.rsk_name, v.gp, v.village
          FROM reports r JOIN villages v ON v.id = r.village_id
          WHERE 1=1 ${pClause} ${sc.sql}
          ORDER BY v.mandal, v.rsk_code, v.village, r.period DESC
        `).bind(...args).all();
        return json({ reports: results.map(enrichReport) });
      }

      // Batch idempotent offline sync endpoint
      if (path === '/api/reports/sync' && request.method === 'POST') {
        const parsed = await readJsonBody(request, MAX_BODY_BYTES_BATCH);
        if (!parsed.ok) return err(parsed.error, parsed.status);
        const items = parsed.data.reports;
        if (!Array.isArray(items)) return err('reports array is required.', 400);
        if (items.length > MAX_SYNC_BATCH) {
          return err(`Maximum ${MAX_SYNC_BATCH} reports allowed per sync batch.`, 400);
        }

        const synced = [];
        const skipped = [];
        const conflicts = [];
        const now = new Date().toISOString();

        for (const item of items) {
          if (!item || typeof item !== 'object') {
            conflicts.push({ client_uuid: null, reason: 'invalid_payload', error: 'Report item must be an object.' });
            continue;
          }
          const clientUuid = String(item.client_uuid || '').trim();
          if (!clientUuid || !isValidClientUuid(clientUuid)) {
            conflicts.push({ client_uuid: clientUuid || null, reason: 'invalid_client_uuid', error: 'Valid client_uuid is required for sync.' });
            continue;
          }

          const check = validateReportPayload(item, user.role);
          if (!check.ok) {
            conflicts.push({ client_uuid: clientUuid, reason: 'validation_error', error: check.error });
            continue;
          }
          const vPayload = check.value;

          const village = await resolveVillage(env, item);
          if (!village) {
            conflicts.push({ client_uuid: clientUuid, reason: 'village_not_found', error: 'Matching village not found on server.' });
            continue;
          }
          if (!canAccessVillage(user, village)) {
            conflicts.push({ client_uuid: clientUuid, reason: 'forbidden_scope', error: 'Outside your assigned scope.' });
            continue;
          }

          const byUuid = await env.DB.prepare('SELECT * FROM reports WHERE client_uuid = ?').bind(clientUuid).first();
          const byKey = await env.DB.prepare('SELECT * FROM reports WHERE village_id = ? AND period = ?').bind(village.id, vPayload.period).first();
          const existing = byUuid || byKey;

          if (existing) {
            if (byUuid && byKey && byUuid.id !== byKey.id) {
              conflicts.push({
                client_uuid: clientUuid,
                id: byKey.id,
                reason: 'duplicate_village_period',
                error: 'Another report already exists for this village and period.',
              });
              continue;
            }
            if (!canModifyReport(user, existing)) {
              conflicts.push({
                client_uuid: clientUuid,
                id: existing.id,
                reason: 'verified_locked',
                error: 'Verified reports cannot be modified by Field users.',
              });
              continue;
            }

            const existingMs = parseIsoTimestamp(existing.updated_at);
            const incomingMs = parseIsoTimestamp(vPayload.updated_at);
            if (existing.client_uuid === clientUuid && existingMs !== null && incomingMs !== null && existingMs >= incomingMs) {
              skipped.push({ client_uuid: clientUuid, id: existing.id, reason: 'already_synced' });
              continue;
            }
            if (existing.client_uuid !== clientUuid && existingMs !== null && incomingMs !== null && existingMs > incomingMs) {
              conflicts.push({
                client_uuid: clientUuid,
                id: existing.id,
                server_client_uuid: existing.client_uuid,
                reason: 'server_newer',
                error: 'A newer report already exists on the server for this village and period.',
              });
              continue;
            }

            const writeTime = incomingMs !== null && incomingMs <= Date.now() + 60_000
              ? new Date(incomingMs).toISOString()
              : now;
            await updateReport(env, existing.id, vPayload, writeTime, user.username);
            await logAudit(env, existing.id, user.username, `synced_update:${vPayload.status}`, `client_uuid=${clientUuid}`);
            synced.push(clientUuid);
          } else {
            const incomingMs = parseIsoTimestamp(vPayload.updated_at);
            const writeTime = incomingMs !== null && incomingMs <= Date.now() + 60_000
              ? new Date(incomingMs).toISOString()
              : now;
            const rid = await insertReport(env, village.id, user.id, clientUuid, vPayload, writeTime, user.username);
            await logAudit(env, rid, user.username, `synced_create:${vPayload.status}`, `client_uuid=${clientUuid}`);
            synced.push(clientUuid);
          }
        }

        return json({
          synced,
          skipped,
          conflicts,
          server_time: now,
        });
      }

      // Create / update single report
      if (path === '/api/reports' && request.method === 'POST') {
        const parsed = await readJsonBody(request);
        if (!parsed.ok) return err(parsed.error, parsed.status);
        const b = parsed.data;
        const check = validateReportPayload(b, user.role);
        if (!check.ok) return err(check.error, 400);
        const vPayload = check.value;

        const v = await resolveVillage(env, b);
        if (!v) return err('Valid village is required.', 400);
        if (!canAccessVillage(user, v)) {
          return err(user.role === 'mandal' ? 'Outside your mandal scope.' : 'Outside your RSK scope.', 403);
        }

        const existing = await env.DB.prepare(
          'SELECT * FROM reports WHERE village_id = ? AND period = ?'
        ).bind(v.id, vPayload.period).first();
        if (!canModifyReport(user, existing)) {
          return err('Verified reports cannot be modified by Field users.', 403);
        }

        const now = new Date().toISOString();
        let rid;
        if (existing) {
          rid = existing.id;
          await updateReport(env, rid, vPayload, now, user.username);
          await logAudit(env, rid, user.username, `updated:${vPayload.status}`);
        } else {
          const uuid = vPayload.client_uuid || crypto.randomUUID();
          rid = await insertReport(env, v.id, user.id, uuid, vPayload, now, user.username);
          await logAudit(env, rid, user.username, `created:${vPayload.status}`);
        }

        const saved = await fetchJoinedReport(env, rid);
        return json({ report: enrichReport(saved) }, existing ? 200 : 201);
      }

      // Delete report (admin only)
      const deleteMatch = path.match(/^\/api\/reports\/(\d+)$/);
      if (deleteMatch && request.method === 'DELETE') {
        if (user.role !== 'admin') return err('Admin access required.', 403);
        const rid = Number(deleteMatch[1]);
        const r = await env.DB.prepare(
          'SELECT r.id, r.period, v.mandal, v.rsk_code, v.village FROM reports r JOIN villages v ON v.id=r.village_id WHERE r.id=?'
        ).bind(rid).first();
        if (!r) return err('Report not found.', 404);
        await env.DB.prepare('DELETE FROM reports WHERE id = ?').bind(rid).run();
        await logAudit(env, rid, user.username, 'deleted', `${r.mandal} / ${r.rsk_code} / ${r.village} (${r.period})`);
        return json({ ok: true, id: rid });
      }

      // Verify report
      const verifyMatch = path.match(/^\/api\/reports\/(\d+)\/verify$/);
      if (verifyMatch && request.method === 'POST') {
        if (!['admin', 'mandal'].includes(user.role)) return err('Verifier access required.', 403);
        const rid = Number(verifyMatch[1]);
        const r = await env.DB.prepare('SELECT r.id, v.mandal FROM reports r JOIN villages v ON v.id=r.village_id WHERE r.id=?').bind(rid).first();
        if (!r) return err('Report not found.', 404);
        if (user.role === 'mandal' && r.mandal !== user.mandal) return err('Outside your mandal scope.', 403);
        const now = new Date().toISOString();
        await env.DB.prepare('UPDATE reports SET status=\'Verified\', verified_by=?, verified_at=?, review_note=\'\', updated_at=? WHERE id=?')
          .bind(user.username, now, now, rid).run();
        await logAudit(env, rid, user.username, 'verified');
        return json({ ok: true });
      }

      // Return report for revision
      const returnMatch = path.match(/^\/api\/reports\/(\d+)\/return$/);
      if (returnMatch && request.method === 'POST') {
        if (!['admin', 'mandal'].includes(user.role)) return err('Verifier access required.', 403);
        const rid = Number(returnMatch[1]);
        const parsed = await readJsonBody(request);
        if (!parsed.ok) return err(parsed.error, parsed.status);
        const noteRes = cleanText(parsed.data.note, 500, 'note');
        if (!noteRes.ok) return err(noteRes.error, 400);
        const r = await env.DB.prepare('SELECT r.id, v.mandal FROM reports r JOIN villages v ON v.id=r.village_id WHERE r.id=?').bind(rid).first();
        if (!r) return err('Report not found.', 404);
        if (user.role === 'mandal' && r.mandal !== user.mandal) return err('Outside your mandal scope.', 403);
        await env.DB.prepare('UPDATE reports SET status=\'Needs Revision\', review_note=?, updated_at=? WHERE id=?')
          .bind(noteRes.value, new Date().toISOString(), rid).run();
        await logAudit(env, rid, user.username, 'returned', noteRes.value);
        return json({ ok: true });
      }

      // Publish APK release (admin only, supports optional sha256)
      if (path === '/api/releases' && request.method === 'POST') {
        if (user.role !== 'admin') return err('Admin access required.', 403);
        const parsed = await readJsonBody(request);
        if (!parsed.ok) return err(parsed.error, parsed.status);
        const b = parsed.data;
        const version = String(b.version || '').trim().replace(/^v/, '');
        const buildNumber = Number(b.build_number || 0);
        const downloadUrl = String(b.download_url || '').trim();
        const sha256 = b.sha256 ? String(b.sha256).trim().toLowerCase() : '';
        const notesRes = cleanText(b.release_notes, 2000, 'release_notes');

        if (!notesRes.ok) return err(notesRes.error, 400);
        if (!version || !VERSION_RE.test(version)) {
          return err('Valid semantic version is required (e.g. 1.3.0).', 400);
        }
        if (!Number.isInteger(buildNumber) || buildNumber < 1 || buildNumber > 1_000_000) {
          return err('build_number must be a positive integer.', 400);
        }
        if (!isValidHttpsUrl(downloadUrl)) {
          return err('download_url must be a valid https:// URL.', 400);
        }
        if (!isValidSha256(sha256)) {
          return err('sha256 must be a valid 64-character hexadecimal string.', 400);
        }

        const now = new Date().toISOString();
        const forceUpdate = b.force_update ? 1 : 0;
        try {
          await env.DB.prepare(
            'INSERT OR REPLACE INTO app_releases(version,build_number,download_url,release_notes,force_update,sha256,published_at) VALUES(?,?,?,?,?,?,?)'
          ).bind(version, buildNumber, downloadUrl, notesRes.value, forceUpdate, sha256, now).run();
        } catch (e) {
          if (/no such column.*sha256/i.test(String(e?.message || e))) {
            if (sha256) {
              return err('Database schema missing sha256 column. Apply migration 0002_prod_hardening.sql first.', 503);
            }
            await env.DB.prepare(
              'INSERT OR REPLACE INTO app_releases(version,build_number,download_url,release_notes,force_update,published_at) VALUES(?,?,?,?,?,?)'
            ).bind(version, buildNumber, downloadUrl, notesRes.value, forceUpdate, now).run();
          } else {
            throw e;
          }
        }
        await logAudit(env, null, user.username, 'release_published', `v${version}+${buildNumber}`);
        return json({ ok: true, version, build_number: buildNumber, sha256: sha256 || null }, 201);
      }

      // 49-column Excel-compatible CSV export
      if (path === '/api/export/csv' && request.method === 'GET') {
        const rawPeriod = url.searchParams.get('period');
        const period = rawPeriod ? rawPeriod.trim() : null;
        if (period && !isValidPeriod(period)) return err('period must be in YYYY-MM format.', 400);
        const sc = scopeWhere(user, 'v');
        const pClause = period ? 'AND r.period = ?' : '';
        const args = period ? [period, ...sc.args] : sc.args;
        const { results } = await env.DB.prepare(`
          SELECT r.*, v.mandal, v.rsk_code, v.rsk_name, v.gp, v.village
          FROM reports r JOIN villages v ON v.id = r.village_id
          WHERE 1=1 ${pClause} ${sc.sql} ORDER BY v.mandal, v.rsk_code, v.village, r.period DESC
        `).bind(...args).all();

        const lines = [CSV_HEADERS.map(csvEscape).join(',')];
        for (const raw of results) {
          const r = enrichReport(raw);
          lines.push([
            r.updated_at, r.period, r.mandal, r.rsk_code, r.rsk_name, r.gp, r.village, r.vaa_name, r.vaha_name,
            r.cattle, r.buffalo, r.sheep, r.goats,
            r.dry_available, r.green_available, r.dry_required, r.green_required,
            r.ind_farmers, r.ind_acres, r.ind_expected_mt, r.comm_acres, r.comm_expected_mt,
            r.tank_proposed_acres, r.tank_sown_acres, r.tank_expected_mt,
            r.seed_variety, r.seed_received_kg, r.seed_distributed_kg, r.seed_additional_kg, r.farmers_given_seed,
            r.trough_total, r.trough_water, r.trough_repair, r.trough_additional,
            r.water_shortage ? 'Yes' : 'No', r.drought_measures, r.immediate_fodder_needed_mt, r.remarks,
            r.dry_deficit.toFixed(2), r.green_deficit.toFixed(2), r.expected_production_mt.toFixed(2),
            r.seed_balance_kg.toFixed(2), r.troughs_empty, r.water_fill_pct == null ? '' : r.water_fill_pct.toFixed(1),
            r.deficit_flag, r.is_critical ? 'YES' : 'NO', r.data_check, r.status, r.verified_by || '',
          ].map(csvEscape).join(','));
        }
        return new Response(lines.join('\n'), {
          headers: {
            'Content-Type': 'text/csv; charset=utf-8',
            'Content-Disposition': `attachment; filename="sss_rsk_fodder_reports_${new Date().toISOString().slice(0, 10)}.csv"`,
            ...CORS_HEADERS,
            ...SEC_HEADERS,
          },
        });
      }

      return err('API endpoint not found.', 404);
    } catch (e) {
      console.error(JSON.stringify({ path, error: String(e?.message || e) }));
      return err('Internal server error. Please try again.', 500);
    }
  },
};
