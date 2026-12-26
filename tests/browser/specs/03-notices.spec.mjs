import { test, expect, accounts, login, prepareAccounts, ajaxIdle } from './helpers.mjs';

test.beforeAll(() => prepareAccounts());

const notice = page => page.locator('#valk-notice');
const call = (page, action) => page.evaluate(a => { $.ajax({ data: $.RawData(a) }); }, action);

test('B-04 una acción inexistente (404) muestra un aviso accesible que se puede cerrar', async ({ page, watch }) => {
  watch.expectStatus(404);
  await login(page, accounts.admin);
  await call(page, 'AccionInexistente');
  await expect(notice(page)).toBeVisible();
  await expect(notice(page)).toHaveAttribute('role', 'alert');
  await expect(notice(page)).toContainText('La operación solicitada no está disponible.');
  await notice(page).getByRole('button', { name: 'Cerrar aviso' }).click();
  await expect(notice(page)).toBeHidden();
});

test('B-04 un 500 con texto del servidor muestra ese texto', async ({ page, watch }) => {
  watch.expectStatus(500);
  await login(page, accounts.admin);
  await page.route('**/g', route => route.fulfill({ status: 500, contentType: 'text/plain; charset=UTF-8', body: 'No fue posible completar la operación. Detalle: prueba' }));
  await call(page, 'HeartBeat');
  await expect(notice(page)).toContainText('Detalle: prueba');
});

test('B-04 un 502 con HTML muestra el mensaje genérico, no el HTML', async ({ page, watch }) => {
  watch.expectStatus(502);
  await login(page, accounts.admin);
  await page.route('**/g', route => route.fulfill({ status: 502, contentType: 'text/html', body: '<html><body><h1>Bad Gateway</h1></body></html>' }));
  await call(page, 'HeartBeat');
  await expect(notice(page)).toHaveText(/No fue posible completar la operación\./);
  await expect(notice(page)).not.toContainText('Bad Gateway');
});

test('B-04 una petición abortada no muestra aviso', async ({ page, watch }) => {
  await login(page, accounts.admin);
  await page.route('**/g', route => route.abort());
  await call(page, 'HeartBeat');
  await page.waitForTimeout(500);
  await expect(notice(page)).toHaveCount(0);
});

test('B-04 un 401 vuelve a la portada sin aviso', async ({ page, watch }) => {
  watch.expectStatus(401);
  await login(page, accounts.admin);
  await page.context().clearCookies();
  await call(page, 'LoadTopbar');
  await expect(page.locator('#form_login')).toBeVisible();
  await expect(notice(page)).toHaveCount(0);
});

test('B-04 un 400 real del servidor (alumno sin vacunas) se informa', async ({ page, watch }) => {
  watch.expectStatus(400);
  await login(page, accounts.student);
  // Sin vacunas, la emisión se rechaza en la autorización (400).
  const { sql } = await import('./helpers.mjs');
  sql("DELETE uv FROM dbo.UsuarioVacuna uv JOIN dbo.ValkTestFixture f ON f.Kind='user' AND f.FixtureKey='99999991' AND f.EntityId=uv.IdUsuario;");
  try {
    await page.locator('#certificado_button').click();
    await expect(notice(page)).toContainText('La solicitud no es válida.');
  } finally {
    prepareAccounts();
  }
});
