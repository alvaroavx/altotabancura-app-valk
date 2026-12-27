import { test as base, expect } from '@playwright/test';
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { randomUUID } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

export const projectDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../..');

function loadEnv() {
  const env = {};
  for (const line of readFileSync(path.join(projectDir, '.env'), 'utf8').split('\n')) {
    const m = line.match(/^([A-Z0-9_]+)=(.*)$/);
    if (m) env[m[1]] = m[2].replace(/^"(.*)"$/, '$1');
  }
  return { ...env, ...process.env };
}
export const env = loadEnv();
let disposableVerified = false;
function requireDisposable() {
  if (disposableVerified) return;
  execFileSync('bash', ['-c', 'source tests/lib/require-disposable.sh; valk_require_disposable'],
    { cwd: projectDir, env: { ...process.env, ...env }, stdio: 'ignore' });
  disposableVerified = true;
}
export const accounts = {
  admin: { user: env.TEST_ADMIN_USERNAME || 'admin.prueba@local.test', pass: env.TEST_ADMIN_PASSWORD || 'AltoLocal2026!' },
  teacher: { user: env.TEST_TEACHER_USERNAME || 'docente.prueba@local.test', pass: env.TEST_TEACHER_PASSWORD || 'DocenteLocal2026!' },
  student: { user: '99999991', pass: env.TEST_STUDENT_PASSWORD || '9999' },
};

/** Ejecuta T-SQL en la base del laboratorio y devuelve la última línea. */
export function sql(query) {
  requireDisposable();
  const out = execFileSync('docker', ['compose', 'exec', '-T', '-e', `SQLCMDPASSWORD=${env.MSSQL_SA_PASSWORD}`, 'sqlserver',
    '/opt/mssql-tools18/bin/sqlcmd', '-S', 'localhost', '-U', 'sa', '-No', '-b', '-d', env.APP_DB_NAME,
    '-h', '-1', '-W', '-Q', `SET NOCOUNT ON; ${query}`], { cwd: projectDir, encoding: 'utf8' });
  return out.split('\n').map(l => l.trim()).filter(Boolean).pop() ?? '';
}

export function prepareAccounts() {
  requireDisposable();
  if (process.env.SKIP_PREPARE_TEST_ACCOUNTS !== '1') {
    execFileSync('./scripts/prepare-test-accounts.sh', { cwd: projectDir, stdio: 'inherit' });
  }
}

/** Nombre de la acción Valk de una petición POST /g, o null. */
export function valkAction(request) {
  if (request.method() !== 'POST' || !request.url().endsWith('/g')) return null;
  const raw = new URLSearchParams(request.postData() || '').get('rawdata');
  if (!raw) return null;
  const decoded = decodeURIComponent(Buffer.from(raw, 'base64').toString('latin1'));
  return decoded.match(/<njong>valk<alvax>([^<]*)/)?.[1] ?? null;
}

/**
 * Página con vigilancia: falla ante excepciones JS, console.error o respuestas
 * HTTP de error que la prueba no haya declarado como esperadas.
 */
export const test = base.extend({
  page: async ({ page }, use) => {
    requireDisposable();
    const enabled = process.env.VALK_JS_COVERAGE_DIR;
    if (enabled) await page.coverage.startJSCoverage({ resetOnNavigation: false });
    try { await use(page); }
    finally {
      if (enabled) {
        const entries = await page.coverage.stopJSCoverage();
        const safe = entries.flatMap(entry => {
          let url;
          try { url = new URL(entry.url); } catch { return []; }
          if (url.hostname !== '127.0.0.1' || !/^(?:\/k\/(?:jx1\.0|jv1\.0|ja1\.0)\.js|\/gate\/js\/alto-tabancura(?:-docente|-admin|-admin-tour)?\.js)$/.test(url.pathname)) return [];
          const functions = entry.functions.flatMap(fn => fn.ranges.length ? [{ start: fn.ranges[0].startOffset, end: fn.ranges[0].endOffset, count: fn.ranges[0].count }] : []);
          return [{ path: url.pathname, length: entry.source?.length ?? null, functions }];
        });
        writeFileSync(path.join(enabled, `${randomUUID()}.json`), JSON.stringify(safe), { mode: 0o600 });
      }
    }
  },
  watch: async ({ page }, use) => {
    const problems = [];
    const expected = new Set();
    const actions = [];
    page.on('pageerror', e => problems.push(`excepción JS: ${e.message}`));
    // "Failed to load resource" es el eco de Chrome de una respuesta HTTP fallida o abortada,
    // que ya se vigila por código de estado en el evento response.
    page.on('console', m => { if (m.type() === 'error' && !m.text().startsWith('Failed to load resource')) problems.push(`console.error: ${m.text()}`); });
    page.on('request', r => { const a = valkAction(r); if (a) actions.push(a); });
    page.on('response', r => {
      if (r.status() >= 400 && !expected.has(r.status())) problems.push(`HTTP ${r.status()} ${r.request().method()} ${r.url()} (${valkAction(r.request()) ?? ''})`);
    });
    await use({
      expectStatus: s => expected.add(s),
      actions,
      count: name => actions.filter(a => a === name).length,
    });
    expect(problems, 'la página no debe tener errores inesperados').toEqual([]);
  },
});
export { expect };

/** Espera a que jQuery no tenga peticiones AJAX pendientes. */
export async function ajaxIdle(page) {
  await page.waitForFunction(() => window.jQuery && jQuery.active === 0, null, { timeout: 60_000 });
}

export async function login(page, { user, pass }) {
  await page.goto('./');
  await page.locator('#user_login').fill(user);
  await page.locator('#pass_login').fill(pass);
  await page.locator('#submit_login').click();
  await page.waitForFunction(() => !document.querySelector('#form_login'), null, { timeout: 60_000 });
  await ajaxIdle(page);
}

/** Busca alumnos desde la barra lateral (docente o administrador). */
export async function search(page, text) {
  await page.locator('#alumno').fill(text);
  await page.locator('#alumno').press('Enter');
  await expect(page.locator('#resultstable')).toBeVisible();
  await ajaxIdle(page);
}
