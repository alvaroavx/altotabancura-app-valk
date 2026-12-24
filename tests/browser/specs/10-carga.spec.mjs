import {test, expect, login, accounts, ajaxIdle, valkAction} from './helpers.mjs';

/** Retiene las respuestas de una acción hasta que la prueba las libere. */
async function hold(page, action) {
  let release;
  const gate = new Promise(resolve => { release = resolve; });
  await page.route('**/g', async route => {
    if (valkAction(route.request()) === action) await gate;
    await route.continue();
  });
  return release;
}
const overlay = page => page.locator('#at-loading');

for (const [name, width] of [['escritorio', 1280], ['móvil', 390]]) {
  test(`La carga cubre toda la pantalla y no admite otra solicitud (${name})`, async ({page, watch}) => {
    await page.setViewportSize({width, height: 800});
    await login(page, accounts.admin);
    await expect(overlay(page)).toBeHidden();
    const release = await hold(page, 'LoadResultadosPaginado');
    await page.locator('#alumno').fill('99999991');
    await page.locator('#alumno').press('Enter');
    await expect(overlay(page)).toBeVisible();
    expect(await overlay(page).boundingBox()).toEqual({x: 0, y: 0, width, height: 800});
    const before = watch.actions.length;
    const menu = await page.locator('.at-admin-nav button[data-admin-view=vacunas]').boundingBox();
    await page.mouse.click(menu.x + menu.width / 2, menu.y + menu.height / 2);
    await page.keyboard.press('Enter'); // el foco sigue en la búsqueda
    expect(watch.actions.length).toBe(before);
    release();
    await expect(overlay(page)).toBeHidden();
    await expect(page.locator('#resultstable tbody tr')).toHaveCount(1);
    await page.locator('.at-admin-nav button[data-admin-view=vacunas]').click();
    await expect(page.locator('#at-admin-title')).toHaveText('Vacunas');
  });
}

test('La carga también bloquea un formulario abierto en su diálogo', async ({page, watch}) => {
  await login(page, accounts.admin);
  const release = await hold(page, 'LoadAlumnoForm');
  await page.locator('[data-create-view=alumnos]').click();
  await expect(overlay(page)).toBeVisible();
  const dialog = page.locator('#at-admin-create');
  const close = await dialog.getByRole('button', {name: 'Cerrar'}).boundingBox();
  await page.mouse.click(close.x + 5, close.y + 5);
  await page.keyboard.press('Escape');
  await expect(dialog).toBeVisible();
  release();
  await expect(overlay(page)).toBeHidden();
  await expect(dialog.locator('input[name=nombres]')).toBeFocused();
});

test('La pantalla se libera si la petición falla o si falla el código que la procesa', async ({page, watch}) => {
  await login(page, accounts.admin);
  watch.expectStatus(500);
  await page.route('**/g', route => valkAction(route.request()) === 'LoadPaginacion'
    ? route.fulfill({status: 500, contentType: 'text/plain', body: 'Falla simulada'}) : route.continue());
  await page.locator('#alumno').press('Enter');
  await expect(page.locator('#resultstable')).toBeVisible();
  await ajaxIdle(page);
  await expect(overlay(page)).toBeHidden();
  page.removeAllListeners('pageerror');
  const blocked = await page.evaluate(() => new Promise(resolve => {
    let during;
    window.addEventListener('error', () => setTimeout(() => resolve(during)));
    $.ajax({data: $.RawData('LoadFilterData'), success() { throw new Error('simulado'); }});
    during = document.getElementById('at-loading').matches('.up');
  }));
  expect(blocked).toBe(true);
  await expect(overlay(page)).toBeHidden();
});

test('El docente también queda bloqueado mientras busca', async ({page, watch}) => {
  await login(page, accounts.teacher);
  const release = await hold(page, 'LoadResultadosPaginado');
  await page.locator('#alumno').fill('99999991');
  await page.getByRole('button', {name: 'Buscar', exact: true}).click();
  await expect(overlay(page)).toBeVisible();
  release();
  await expect(overlay(page)).toBeHidden();
  await expect(page.locator('#resultstable tbody tr')).toHaveCount(1);
});
