import { test, expect, accounts, login, prepareAccounts, ajaxIdle, search } from './helpers.mjs';
import { readFileSync } from 'node:fs';

test.beforeAll(() => prepareAccounts());

// Las casillas son inputs de alto 0 con un ::before y el body tiene overflow:hidden
// (layout heredado): se pulsan por DOM, que dispara el mismo onclick que el usuario.
const toggle = locator => locator.evaluate(el => el.click());
const isPdf = file => readFileSync(file).subarray(0, 5).toString() === '%PDF-';
const download = async (page, locator, expectedName) => {
  const [d] = await Promise.all([page.waitForEvent('download'), locator.click()]);
  if (expectedName) expect(d.suggestedFilename()).toBe(expectedName);
  return d.path();
};

test('B-07 el alumno descarga su certificado en PDF, dos veces', async ({ page, watch }) => {
  await login(page, accounts.student);
  expect(isPdf(await download(page, page.locator('#certificado_button'), 'CertificadoVacunas_999999913.pdf'))).toBe(true);
  expect(isPdf(await download(page, page.locator('#certificado_button'), 'CertificadoVacunas_999999913.pdf'))).toBe(true);
});

test('B-08 el docente descarga un certificado individual y uno múltiple', async ({ page, watch }) => {
  await login(page, accounts.teacher);
  await search(page, '9999999');
  const checks = page.locator('#resultstable input.check_usuario');
  await expect(page.locator('#resultstable')).toContainText('Prueba Uno');
  await expect(page.locator('#resultstable')).not.toContainText('Prueba B'); // solo su universidad
  const button = page.locator('#topbar #certificado_button');
  await expect(button).toBeHidden();
  await toggle(checks.nth(0));
  await expect(button).toBeVisible();
  expect(isPdf(await download(page, button))).toBe(true);
  await toggle(checks.nth(1));
  expect(isPdf(await download(page, button))).toBe(true);
});

test('B-08 el formato tabla aparece solo con más de 5 seleccionados', async ({ page, watch }) => {
  // Solo se prueba el umbral, sin emitir: la emisión en tabla la cubre tests/certificate-authorization.sh.
  await login(page, accounts.admin);
  await search(page, 'Prueba');
  const checks = page.locator('#resultstable input.check_usuario');
  expect(await checks.count()).toBeGreaterThanOrEqual(6);
  for (let i = 0; i < 5; i++) await toggle(checks.nth(i));
  await expect(page.locator('#topbar #certificado_button')).toBeVisible();
  await expect(page.locator('#certificado_masivo_button')).toBeHidden();
  await toggle(checks.nth(5));
  await expect(page.locator('#certificado_masivo_button')).toBeVisible();
  await toggle(checks.nth(5));
  await expect(page.locator('#certificado_masivo_button')).toBeHidden();
});
