/**
 * Sri Sathya Sai District — RSK Fodder Management (FMIS)
 * Unified Cloudflare Worker API + Branded Web Portal + Central D1 Database.
 *
 * Notice: Pilot backend with synthetic sample seed data.
 * Set GOOGLE_CLIENT_ID secret/var to enable live Google Sign-In verification.
 */

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization',
};

const SEC_HEADERS = {
  'X-Content-Type-Options': 'nosniff',
  'Referrer-Policy': 'strict-origin-when-cross-origin',
};

const CSV_HEADERS = [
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

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8', ...CORS_HEADERS, ...SEC_HEADERS },
  });
}

function err(message, status = 400, extra = {}) {
  return json({ error: message, ...extra }, status);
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

function enrichReport(r) {
  const dryGap = Number(r.dry_available) - Number(r.dry_required);
  const greenGap = Number(r.green_available) - Number(r.green_required);
  const dryDeficit = Math.max(0, Number(r.dry_required) - Number(r.dry_available));
  const greenDeficit = Math.max(0, Number(r.green_required) - Number(r.green_available));
  const expectedProduction = Number(r.ind_expected_mt) + Number(r.comm_expected_mt) + Number(r.tank_expected_mt);
  const seedBalance = Number(r.seed_received_kg) - Number(r.seed_distributed_kg);
  const troughsEmpty = Math.max(0, Number(r.trough_total) - Number(r.trough_water));
  const waterFillPct = Number(r.trough_total) > 0 ? (Number(r.trough_water) / Number(r.trough_total)) * 100 : null;
  const hasDeficit = dryDeficit > 0 || greenDeficit > 0;
  const isCritical = (Number(r.dry_required) > 0 && Number(r.dry_available) < Number(r.dry_required) / 2) ||
    (Number(r.green_required) > 0 && Number(r.green_available) < Number(r.green_required) / 2);
  const reviewIssues = [];
  if (Number(r.trough_water) > Number(r.trough_total)) reviewIssues.push(`Troughs with water (${r.trough_water}) exceed total (${r.trough_total})`);
  if (Number(r.trough_repair) > Number(r.trough_total)) reviewIssues.push(`Troughs needing repair (${r.trough_repair}) exceed total (${r.trough_total})`);
  if (Number(r.seed_distributed_kg) > Number(r.seed_received_kg)) reviewIssues.push(`Seed distributed (${r.seed_distributed_kg} kg) exceeds received (${r.seed_received_kg} kg)`);
  if (Number(r.tank_sown_acres) > Number(r.tank_proposed_acres)) reviewIssues.push(`Tank-bed sown (${r.tank_sown_acres} ac) exceeds proposed (${r.tank_proposed_acres} ac)`);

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

function csvEscape(v) {
  const s = v == null ? '' : String(v);
  if (s.includes(',') || s.includes('"') || s.includes('\n') || s.includes('\r')) {
    return `"${s.replaceAll('"', '""')}"`;
  }
  return s;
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
      crypto.randomUUID(), vid, period, ...s.slice(1, 33), s[33] ? now : null, now
    ).run();
  }

  await env.DB.prepare(
    'INSERT OR IGNORE INTO app_releases(version,build_number,download_url,release_notes,force_update,published_at) VALUES(?,?,?,?,0,?)'
  ).bind(
    '1.1.0',
    2,
    `https://github.com/${env.GITHUB_REPO || 'fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management'}/releases/download/v1.1.0-pilot/SSS-RSK-FMIS-v1.1.0-pilot.apk`,
    'SSS District Government UI redesign, WCAG 2.2 AA contrast polish, official logos, workflow steppers, and 48dp touch targets.',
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
  if (!token) return null;
  const tokenHash = await sha256Hex(token);
  const row = await env.DB.prepare(`
    SELECT u.id, u.username, u.display_name, u.email, u.role, u.mandal, u.rsk_code, u.active, s.expires_at
    FROM sessions s JOIN users u ON u.id = s.user_id
    WHERE s.token_hash = ? AND u.active = 1
  `).bind(tokenHash).first();
  if (!row || new Date(row.expires_at) < new Date()) return null;
  return row;
}

function publicUser(u) {
  return {
    id: u.id,
    username: u.username,
    display_name: u.display_name,
    email: u.email || null,
    role: u.role,
    mandal: u.mandal || '',
    rsk_code: u.rsk_code || '',
  };
}

function scopeWhere(user, vAlias = 'v') {
  if (user.role === 'admin') return { sql: '', args: [] };
  if (user.role === 'mandal') return { sql: `AND ${vAlias}.mandal = ?`, args: [user.mandal] };
  return { sql: `AND ${vAlias}.rsk_code = ?`, args: [user.rsk_code] };
}

async function logAudit(env, reportId, actor, action, note = '') {
  await env.DB.prepare('INSERT INTO audit_log(report_id,actor,action,note,created_at) VALUES(?,?,?,?,?)')
    .bind(reportId, actor, action, note, new Date().toISOString()).run();
}

export default {
  async fetch(request, env) {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    const url = new URL(request.url);
    const path = url.pathname;

    if (!path.startsWith('/api/')) {
      if (env.ASSETS) {
        try {
          return await env.ASSETS.fetch(request);
        } catch (_) {}
      }
      const repo = env.GITHUB_REPO || 'fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management';
      const rel = path === '/' ? '/index.html' : path;
      if (rel !== '/index.html' && !rel.startsWith('/assets/')) {
        return new Response('Not found', { status: 404, headers: SEC_HEADERS });
      }
      const rawUrl = `https://raw.githubusercontent.com/${repo}/main/web_portal/public${rel}`;
      const mime = rel.endsWith('.html')
        ? 'text/html; charset=utf-8'
        : rel.endsWith('.png')
          ? 'image/png'
          : rel.endsWith('.jpg') || rel.endsWith('.jpeg')
            ? 'image/jpeg'
            : 'application/octet-stream';
      const cache = caches.default;
      const cacheKey = new Request(url.toString(), { method: 'GET' });
      const cached = await cache.match(cacheKey);
      if (cached) return cached;
      const upstream = await fetch(rawUrl);
      if (!upstream.ok) return new Response('Asset unavailable', { status: 502, headers: SEC_HEADERS });
      const resp = new Response(upstream.body, {
        status: 200,
        headers: {
          'Content-Type': mime,
          'Cache-Control': rel.endsWith('.html') ? 'public, max-age=300' : 'public, max-age=86400',
          ...SEC_HEADERS,
        },
      });
      await cache.put(cacheKey, resp.clone());
      return resp;
    }

    try {
      await ensureSeeded(env);

      // Public config (tells Web & Android whether Google Sign-In is configured)
      if (path === '/api/config' && request.method === 'GET') {
        return json({
          pilot_mode: env.PILOT_MODE === 'true',
          google_enabled: Boolean(env.GOOGLE_CLIENT_ID),
          google_client_id: env.GOOGLE_CLIENT_ID || null,
          github_repo: env.GITHUB_REPO || 'fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management',
        });
      }

      // Public APK auto-update version check
      if (path === '/api/version' && request.method === 'GET') {
        const rel = await env.DB.prepare(
          'SELECT version, build_number, download_url, release_notes, force_update, published_at FROM app_releases ORDER BY build_number DESC, id DESC LIMIT 1'
        ).first();
        if (!rel) return err('No release published yet', 404);
        return json({
          version: rel.version,
          tag: `v${rel.version}-pilot`,
          build_number: rel.build_number,
          download_url: rel.download_url,
          release_notes: rel.release_notes,
          force_update: Number(rel.force_update) === 1,
          published_at: rel.published_at,
        });
      }

      // Password login
      if (path === '/api/auth/login' && request.method === 'POST') {
        const body = await request.json().catch(() => ({}));
        const username = String(body.username || '').trim();
        const password = String(body.password || '');
        if (!username || !password) return err('Enter both username and password.', 400);
        const u = await env.DB.prepare('SELECT * FROM users WHERE username = ? AND active = 1').bind(username).first();
        if (!u || !u.password_hash) return err('Invalid username or password.', 401);
        const actual = await hashPassword(password, u.password_salt);
        if (!timingSafeEqual(actual, u.password_hash)) return err('Invalid username or password.', 401);
        const token = await createSession(env, u.id);
        return json({ token, user: publicUser(u) });
      }

      // Real Google ID token login (verifies aud, email_verified, expiry against Google tokeninfo)
      if (path === '/api/auth/google' && request.method === 'POST') {
        if (!env.GOOGLE_CLIENT_ID) {
          return err(
            'Google Sign-In is ready in code, but GOOGLE_CLIENT_ID is not yet configured on this Worker.',
            501,
            { code: 'GOOGLE_NOT_CONFIGURED' }
          );
        }
        const body = await request.json().catch(() => ({}));
        const idToken = String(body.id_token || '').trim();
        if (!idToken) return err('Missing Google ID token.', 400);

        const verifyRes = await fetch(`https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(idToken)}`);
        if (!verifyRes.ok) return err('Google token verification failed.', 401);
        const info = await verifyRes.json();

        const allowedAudiences = String(env.GOOGLE_CLIENT_ID).split(',').map(s => s.trim()).filter(Boolean);
        if (!allowedAudiences.includes(info.aud)) return err('Google token audience mismatch.', 401);
        if (String(info.email_verified) !== 'true') return err('Google account email is not verified.', 401);
        if (Number(info.exp) * 1000 < Date.now()) return err('Google token expired.', 401);

        let user = await env.DB.prepare('SELECT * FROM users WHERE google_sub = ? OR email = ?').bind(info.sub, info.email).first();
        if (!user) {
          // Safe least-privilege onboarding: new Google accounts start as unscoped 'field' until Admin assigns RSK/Mandal.
          const username = `g_${info.email.split('@')[0].replace(/[^a-zA-Z0-9_]/g, '_')}_${info.sub.slice(-4)}`;
          const now = new Date().toISOString();
          await env.DB.prepare(
            'INSERT INTO users(username,display_name,email,google_sub,role,mandal,rsk_code,active,created_at) VALUES(?,?,?,?,\'field\',\'\',\'\',1,?)'
          ).bind(username, info.name || info.email, info.email, info.sub, now).run();
          user = await env.DB.prepare('SELECT * FROM users WHERE google_sub = ?').bind(info.sub).first();
        } else if (!user.google_sub) {
          await env.DB.prepare('UPDATE users SET google_sub = ? WHERE id = ?').bind(info.sub, user.id).run();
        }
        if (!user.active) return err('Account is deactivated.', 403);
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

      if (path === '/api/villages' && request.method === 'GET') {
        const sc = scopeWhere(user, 'v');
        const { results } = await env.DB.prepare(
          `SELECT v.* FROM villages v WHERE 1=1 ${sc.sql} ORDER BY v.mandal, v.rsk_code, v.gp, v.village`
        ).bind(...sc.args).all();
        return json({ villages: results });
      }

      if (path === '/api/villages' && request.method === 'POST') {
        if (user.role !== 'admin') return err('Admin access required.', 403);
        const b = await request.json().catch(() => ({}));
        const code = String(b.rsk_code || '').trim();
        const name = String(b.rsk_name || code).trim();
        const mandal = String(b.mandal || '').trim();
        const gp = String(b.gp || '').trim();
        const village = String(b.village || '').trim();
        if (!code || !mandal || !village) return err('rsk_code, mandal, and village are required.', 400);
        await env.DB.prepare(
          'INSERT OR REPLACE INTO villages(rsk_code,rsk_name,mandal,gp,village,active) VALUES(?,?,?,?,?,?)'
        ).bind(code, name, mandal, gp || village, village, b.active === false ? 0 : 1).run();
        return json({ ok: true }, 201);
      }

      if (path === '/api/villages/import' && request.method === 'POST') {
        if (user.role !== 'admin') return err('Admin access required.', 403);
        const b = await request.json().catch(() => ({}));
        const items = Array.isArray(b.villages) ? b.villages : [];
        if (items.length === 0) return err('No villages provided.', 400);
        let imported = 0;
        const stmts = [];
        for (const it of items.slice(0, 1000)) {
          const code = String(it.rsk_code || '').trim();
          const mandal = String(it.mandal || '').trim();
          const village = String(it.village || '').trim();
          if (!code || !mandal || !village) continue;
          stmts.push(env.DB.prepare(
            'INSERT OR REPLACE INTO villages(rsk_code,rsk_name,mandal,gp,village,active) VALUES(?,?,?,?,?,?)'
          ).bind(code, String(it.rsk_name || code).trim(), mandal, String(it.gp || village).trim(), village, it.active === false ? 0 : 1));
          imported++;
        }
        if (stmts.length > 0) await env.DB.batch(stmts);
        return json({ imported });
      }

      if (path === '/api/dashboard' && request.method === 'GET') {
        const period = url.searchParams.get('period') || currentPeriod();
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

      if (path === '/api/reports' && request.method === 'GET') {
        const period = url.searchParams.get('period');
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

      if (path === '/api/reports' && request.method === 'POST') {
        const b = await request.json().catch(() => ({}));
        const period = String(b.period || currentPeriod()).trim();
        let villageId = Number(b.village_id || 0);

        // Allow Android sync lookup by (rsk_code, gp, village) when IDs differ across devices
        if (!villageId && b.rsk_code && b.village) {
          const found = await env.DB.prepare(
            'SELECT id FROM villages WHERE rsk_code = ? AND village = ? LIMIT 1'
          ).bind(String(b.rsk_code).trim(), String(b.village).trim()).first();
          if (found) villageId = found.id;
        }
        if (!villageId) return err('Valid village is required.', 400);

        const v = await env.DB.prepare('SELECT * FROM villages WHERE id = ?').bind(villageId).first();
        if (!v) return err('Village not found.', 404);
        if (user.role === 'mandal' && v.mandal !== user.mandal) return err('Outside your mandal scope.', 403);
        if (user.role === 'field' && v.rsk_code !== user.rsk_code) return err('Outside your RSK scope.', 403);

        const existing = await env.DB.prepare(
          'SELECT * FROM reports WHERE village_id = ? AND period = ?'
        ).bind(villageId, period).first();
        if (existing && existing.status === 'Verified' && user.role === 'field') {
          return err('Verified reports cannot be modified by Field users.', 403);
        }

        const num = k => Math.max(0, Number(b[k] || 0));
        const intNum = k => Math.max(0, Math.round(Number(b[k] || 0)));
        const allowedStatuses = new Set(['Draft', 'Submitted']);
        const status = user.role === 'admin' && b.status === 'Verified'
          ? 'Verified'
          : (allowedStatuses.has(b.status) ? b.status : 'Submitted');
        const now = new Date().toISOString();

        const vals = [
          String(b.vaa_name || '').trim(), String(b.vaha_name || '').trim(),
          intNum('cattle'), intNum('buffalo'), intNum('sheep'), intNum('goats'),
          num('dry_available'), num('green_available'), num('dry_required'), num('green_required'),
          intNum('ind_farmers'), num('ind_acres'), num('ind_expected_mt'),
          num('comm_acres'), num('comm_expected_mt'),
          num('tank_proposed_acres'), num('tank_sown_acres'), num('tank_expected_mt'),
          String(b.seed_variety || 'SSG (Sweet Sudan Grass)').trim(),
          num('seed_received_kg'), num('seed_distributed_kg'), num('seed_additional_kg'), intNum('farmers_given_seed'),
          intNum('trough_total'), intNum('trough_water'), intNum('trough_repair'), intNum('trough_additional'),
          b.water_shortage ? 1 : 0,
          String(b.drought_measures || 'None required').trim(),
          num('immediate_fodder_needed_mt'),
          String(b.remarks || '').trim(),
          status,
          now,
        ];

        let rid;
        if (existing) {
          rid = existing.id;
          await env.DB.prepare(`
            UPDATE reports SET
              vaa_name=?,vaha_name=?,cattle=?,buffalo=?,sheep=?,goats=?,
              dry_available=?,green_available=?,dry_required=?,green_required=?,
              ind_farmers=?,ind_acres=?,ind_expected_mt=?,comm_acres=?,comm_expected_mt=?,
              tank_proposed_acres=?,tank_sown_acres=?,tank_expected_mt=?,
              seed_variety=?,seed_received_kg=?,seed_distributed_kg=?,seed_additional_kg=?,farmers_given_seed=?,
              trough_total=?,trough_water=?,trough_repair=?,trough_additional=?,water_shortage=?,
              drought_measures=?,immediate_fodder_needed_mt=?,remarks=?,status=?,updated_at=?
            WHERE id=?
          `).bind(...vals, rid).run();
          await logAudit(env, rid, user.username, `updated:${status}`);
        } else {
          const uuid = String(b.client_uuid || crypto.randomUUID()).trim();
          const res = await env.DB.prepare(`
            INSERT INTO reports(
              client_uuid,village_id,period,created_by,
              vaa_name,vaha_name,cattle,buffalo,sheep,goats,
              dry_available,green_available,dry_required,green_required,
              ind_farmers,ind_acres,ind_expected_mt,comm_acres,comm_expected_mt,
              tank_proposed_acres,tank_sown_acres,tank_expected_mt,
              seed_variety,seed_received_kg,seed_distributed_kg,seed_additional_kg,farmers_given_seed,
              trough_total,trough_water,trough_repair,trough_additional,water_shortage,
              drought_measures,immediate_fodder_needed_mt,remarks,status,updated_at
            ) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)
          `).bind(uuid, villageId, period, user.id, ...vals).run();
          rid = res.meta.last_row_id;
          await logAudit(env, rid, user.username, `created:${status}`);
        }

        const saved = await env.DB.prepare(`
          SELECT r.*, v.mandal, v.rsk_code, v.rsk_name, v.gp, v.village
          FROM reports r JOIN villages v ON v.id = r.village_id WHERE r.id = ?
        `).bind(rid).first();
        return json({ report: enrichReport(saved) }, existing ? 200 : 201);
      }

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

      const returnMatch = path.match(/^\/api\/reports\/(\d+)\/return$/);
      if (returnMatch && request.method === 'POST') {
        if (!['admin', 'mandal'].includes(user.role)) return err('Verifier access required.', 403);
        const rid = Number(returnMatch[1]);
        const b = await request.json().catch(() => ({}));
        const r = await env.DB.prepare('SELECT r.id, v.mandal FROM reports r JOIN villages v ON v.id=r.village_id WHERE r.id=?').bind(rid).first();
        if (!r) return err('Report not found.', 404);
        if (user.role === 'mandal' && r.mandal !== user.mandal) return err('Outside your mandal scope.', 403);
        const note = String(b.note || '').trim();
        await env.DB.prepare('UPDATE reports SET status=\'Needs Revision\', review_note=?, updated_at=? WHERE id=?')
          .bind(note, new Date().toISOString(), rid).run();
        await logAudit(env, rid, user.username, 'returned', note);
        return json({ ok: true });
      }

      if (path === '/api/releases' && request.method === 'POST') {
        if (user.role !== 'admin') return err('Admin access required.', 403);
        const b = await request.json().catch(() => ({}));
        const version = String(b.version || '').trim().replace(/^v/, '');
        const buildNumber = Number(b.build_number || 0);
        const downloadUrl = String(b.download_url || '').trim();
        if (!version || !buildNumber || !downloadUrl.startsWith('https://')) {
          return err('version, build_number, and https:// download_url are required.', 400);
        }
        await env.DB.prepare(
          'INSERT OR REPLACE INTO app_releases(version,build_number,download_url,release_notes,force_update,published_at) VALUES(?,?,?,?,?,?)'
        ).bind(version, buildNumber, downloadUrl, String(b.release_notes || '').trim(), b.force_update ? 1 : 0, new Date().toISOString()).run();
        return json({ ok: true }, 201);
      }

      if (path === '/api/export/csv' && request.method === 'GET') {
        const sc = scopeWhere(user, 'v');
        const { results } = await env.DB.prepare(`
          SELECT r.*, v.mandal, v.rsk_code, v.rsk_name, v.gp, v.village
          FROM reports r JOIN villages v ON v.id = r.village_id
          WHERE 1=1 ${sc.sql} ORDER BY v.mandal, v.rsk_code, v.village, r.period DESC
        `).bind(...sc.args).all();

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
