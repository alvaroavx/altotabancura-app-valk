import { test, expect, accounts, login, prepareAccounts, ajaxIdle, search } from './helpers.mjs';

test.beforeAll(() => prepareAccounts());

test('B-01 alumno ingresa y ve su certificado sin errores', async ({ page, watch }) => {
  await login(page, accounts.student);
  await expect(page.locator('#certificado_button')).toBeVisible();
  await expect(page.getByText('Prueba Uno')).toBeVisible();
  await expect(page.locator('#valk-notice')).toHaveCount(0);
});

test('B-01 docente ingresa y ve el listado de su universidad', async ({ page, watch }) => {
  await login(page, accounts.teacher);
  await expect(page.locator('#resultsrow')).toContainText('Seleccione un filtro');
  expect(watch.count('LoadResultadosPaginado')).toBe(0);
  await search(page, '99999991');
  await expect(page.locator('#resultstable')).toBeVisible();
  await expect(page.locator('#resultstable')).toContainText('Prueba');
  await expect(page.locator('#valk-notice')).toHaveCount(0);
});

test('B-01 administrador ingresa y ve el panel de administración', async ({ page, watch }) => {
  await login(page, accounts.admin);
  await page.getByRole('navigation', { name: 'Secciones de administración' }).getByRole('button', { name: 'Docentes' }).click();
  await expect(page.locator('#resultsrow #docentesrow')).toBeVisible();
  await expect(page.locator('#contenido_admin')).toHaveCount(1);
  await expect(page.locator('#valk-notice')).toHaveCount(0);
});

test('B-01 contraseña incorrecta muestra el error de login', async ({ page, watch }) => {
  await page.goto('./');
  await page.locator('#user_login').fill('99999991');
  await page.locator('#pass_login').fill('clave-incorrecta');
  await page.locator('#submit_login').click();
  await expect(page.locator('#error_login')).toContainText('Usuario o contraseña incorrecta');
  await ajaxIdle(page);
  await expect(page.locator('#valk-notice')).toHaveCount(0);
  prepareAccounts(); // restablece el contador de intentos fallidos
});
