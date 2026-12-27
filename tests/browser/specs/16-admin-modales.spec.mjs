import { test, expect, accounts, login, prepareAccounts, ajaxIdle, search, sql, valkAction } from './helpers.mjs';

test.beforeAll(() => prepareAccounts());
test.afterAll(() => prepareAccounts());

const nav = (page, name) => page.getByRole('navigation', { name: 'Secciones de administración' }).getByRole('button', { name, exact: true }).click();
async function shot(page, name) {
  if (!process.env.VALK_SHOTS) return;
  await page.addStyleTag({ content: '#resultsrow table tbody td:not(:last-child){color:transparent!important}' });
  await page.screenshot({ path: `${process.env.VALK_SHOTS}/modal-${name}.png` });
}

const catalogs = [
  ['Universidades', 'universidadtable', 'Editar universidad', 'nombre', 'CreateModifyUniversidad'],
  ['Sedes', 'sedetable', 'Editar sede', 'nombre', 'CreateModifySede'],
  ['Carreras', 'carrerastable', 'Editar carrera', 'nombre', 'CreateModifyCarrera'],
  ['Vacunas', 'vacunastable', 'Editar vacuna', 'vacuna', 'CreateModifyVacuna'],
];

test('los catálogos se editan en un modal, nunca en la fila', async ({ page, watch }) => {
  watch.expectStatus(500);
  await login(page, accounts.admin);
  for (const [name, table, title, field, action] of catalogs) {
    await nav(page, name);
    await page.locator(`#${table}_filter input`).fill('VALK QA');
    const row = page.locator(`#${table} tbody tr`).first();
    const edit = row.getByRole('button', { name: /^Editar/ });
    const modal = page.getByRole('dialog', { name: title });
    const input = modal.locator(`input[name=${field}]`);
    const original = (await row.locator('.view').first().textContent()).trim();
    await edit.click();
    await expect(modal).toBeVisible();
    await expect(input).toHaveValue(original);
    await expect(row.locator('.rework:visible')).toHaveCount(0);
    // Mismo botón principal que el resto del sitio.
    const primary = await page.locator('.at-admin-heading .adminbtn:visible').evaluate(b => getComputedStyle(b).backgroundColor);
    await expect(modal.getByRole('button', { name: 'Guardar' })).toHaveCSS('background-color', primary);
    await shot(page, table);

    // Cancelar no guarda y devuelve el foco al botón de la fila.
    const before = watch.count(action);
    await input.fill('No se guarda');
    await modal.getByRole('button', { name: 'Cancelar' }).click();
    await page.getByRole('button', { name: 'Salir sin guardar' }).click();
    await expect(modal).toBeHidden();
    await expect(edit).toBeFocused();
    await edit.click();
    await expect(input).toHaveValue(original);

    // Vacío: avisa y no envía.
    await input.fill('  ');
    await modal.getByRole('button', { name: 'Guardar' }).click();
    await expect(modal.getByRole('alert')).toHaveText('Completa los campos marcados.');
    expect(watch.count(action)).toBe(before);

    // Si el servidor falla, el modal conserva lo escrito.
    const fail = route => valkAction(route.request()) === action ? route.fulfill({ status: 500, body: '' }) : route.fallback();
    await page.route('**/g', fail);
    await input.fill(original + ' ed');
    await modal.getByRole('button', { name: 'Guardar' }).click();
    await expect(modal.getByRole('alert')).toHaveText('No se pudo guardar. Intenta nuevamente.');
    await expect(input).toHaveValue(original + ' ed');
    await page.unroute('**/g', fail);

    // Guardar cierra el modal y actualiza la tabla; se restablece el valor del fixture.
    for (const value of [original + ' ed', original]) {
      if (!await modal.isVisible()) {
        await page.locator(`#${table}_filter input`).fill(value === original ? original + ' ed' : original);
        await page.locator(`#${table} tbody tr`).first().getByRole('button', { name: /^Editar/ }).click();
      }
      await input.fill(value);
      await input.press('Enter');
      await ajaxIdle(page);
      await expect(modal).toBeHidden();
      await page.locator(`#${table}_filter input`).fill(value);
      await expect(page.locator(`#${table} tbody tr .view`).filter({ hasText: value }).first()).toBeVisible();
    }
  }
});

for (const [device, viewport] of [['escritorio', { width: 1280, height: 800 }], ['móvil', { width: 390, height: 800 }]]) {
  test(`alumno y docente se editan en un modal en ${device}`, async ({ page, watch }) => {
    await page.setViewportSize(viewport);
    await login(page, accounts.admin);
    await search(page, '99999991');
    const row = page.locator('#resultstable tbody tr').filter({ hasText: '99.999.991-3' });
    const modal = page.locator('#at-admin-create');
    await row.getByRole('button', { name: 'Editar este Usuario' }).click();
    await ajaxIdle(page);
    await expect(page.getByRole('dialog', { name: 'Editar alumno' })).toBeVisible();
    await shot(page, `${device}-alumno`);

    // Cerrar sin cambios no vuelve a buscar.
    const loads = watch.count('LoadResultadosPaginado');
    await page.keyboard.press('Escape');
    await expect(modal).toBeHidden();
    await ajaxIdle(page);
    expect(watch.count('LoadResultadosPaginado')).toBe(loads);

    // Al guardar, el modal sigue abierto con la ficha recargada; al cerrarlo, la lista se actualiza.
    await row.getByRole('button', { name: 'Editar este Usuario' }).click();
    await ajaxIdle(page);
    await modal.locator('input[name=apellidos]').fill('Prueba Uno Modal');
    await modal.getByRole('button', { name: 'Guardar' }).click();
    await ajaxIdle(page);
    await expect(modal).toBeVisible();
    await expect(modal.locator('input[name=apellidos]')).toHaveValue('Prueba Uno Modal');
    await modal.getByRole('button', { name: 'Cancelar' }).click();
    await ajaxIdle(page);
    await expect(modal).toBeHidden();
    await expect(row).toContainText('Prueba Uno Modal');
    sql("UPDATE dbo.Usuario SET Apellidos='Prueba Uno' WHERE Username='99999991';");

    await row.getByRole('button', { name: 'Modificar Vacunas' }).click();
    await expect(modal.locator('#vacunasformulario')).toBeVisible();
    await ajaxIdle(page);
    const box = await modal.boundingBox();
    expect(box.x).toBeGreaterThanOrEqual(0);
    expect(box.x + box.width).toBeLessThanOrEqual(viewport.width);
    expect(await modal.evaluate(d => d.scrollWidth - d.clientWidth)).toBeLessThanOrEqual(0);
    await shot(page, `${device}-vacunas`);
    await modal.locator('> button').click();

    // El alta usa el mismo modal.
    await page.locator('.at-admin-heading').getByRole('button', { name: 'Nuevo Alumno' }).click();
    await ajaxIdle(page);
    await shot(page, `${device}-nuevo`);
    await modal.locator('> button').click();

    await nav(page, 'Docentes');
    await page.locator('#docentetable_filter input').fill('docente.prueba@local.test');
    await page.locator('#docentetable tbody tr').getByRole('button', { name: 'Editar este Docente' }).click();
    await ajaxIdle(page);
    await expect(page.getByRole('dialog', { name: 'Editar docente' })).toBeVisible();
    await shot(page, `${device}-docente`);
    await modal.getByRole('button', { name: 'Guardar' }).click();
    await ajaxIdle(page);
    await expect(modal).toBeHidden();
    await expect(page.locator('#docentetable')).toBeVisible();
  });
}
