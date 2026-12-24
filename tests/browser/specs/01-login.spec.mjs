import { test, expect, accounts, login, prepareAccounts, ajaxIdle, search, valkAction } from './helpers.mjs';

test.beforeAll(() => prepareAccounts());

test('B-01 alumno ingresa y ve su certificado sin errores', async ({ page, watch }) => {
  await login(page, accounts.student);
  await expect(page.locator('#certificado_button')).toBeVisible();
  await expect(page.getByText('Prueba Uno')).toBeVisible();
  await expect(page.locator('#valk-notice')).toHaveCount(0);
});

test('B-01 docente ingresa y ve el listado de su universidad', async ({ page, watch }) => {
  await login(page, accounts.teacher);
  const help = page.getByRole('button', { name: '¿Cómo busco y descargo certificados?' });
  const dialog = page.getByRole('dialog', { name: '¿Cómo busco y descargo certificados?' });
  const before = await page.locator('#sidebar').boundingBox();
  await help.focus();
  await page.keyboard.press('Enter');
  await expect(dialog).toBeVisible();
  expect((await page.locator('#sidebar').boundingBox()).y).toBe(before.y);
  await dialog.getByRole('button', { name: 'Cerrar ayuda' }).click();
  await expect(help).toBeFocused();
  await help.click();
  await ajaxIdle(page); // durante la consulta de la sede la pantalla está bloqueada
  await page.mouse.click(2, 2);
  await expect(dialog).toBeHidden();
  expect(watch.count('LoadResultadosPaginado')).toBe(0);
  await help.click();
  await dialog.getByRole('button', { name: /Buscar alumnos de/ }).click();
  await expect(dialog).toBeHidden();
  await ajaxIdle(page);
  await expect(page.locator('select[name=sede]')).not.toHaveValue('');
  await expect(page.locator('#resultstable tbody .check_usuario').first()).toBeAttached();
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

test('La guía ofrece contacto cuando el docente no tiene alumnos', async ({ page, watch }) => {
  await page.setViewportSize({width: 390, height: 800});
  await login(page, accounts.teacher);
  await page.route('**/g', route => valkAction(route.request()) === 'SedeGuiaDocente'
    ? route.fulfill({json: {sede: null}}) : route.continue());
  await page.getByRole('button', {name: '¿Cómo busco y descargo certificados?'}).click();
  const dialog = page.getByRole('dialog');
  await expect(dialog.getByRole('link', {name: 'Contactar a Alto Tabancura'}))
    .toHaveAttribute('href', 'mailto:vacu.altotabancura@gmail.com');
  await expect(dialog.getByRole('button', {name: /Buscar alumnos de/})).toHaveCount(0);
  await page.keyboard.press('Escape');
  await expect(dialog).toBeHidden();
});
