import { test, expect, accounts, login, prepareAccounts, ajaxIdle, search, sql } from './helpers.mjs';

const birthDate = () => sql("UPDATE dbo.Usuario SET FechaNacimiento='01-01-2000' WHERE Username='99999991';");
test.beforeAll(() => { prepareAccounts(); birthDate(); });
test.afterAll(() => { prepareAccounts(); birthDate(); });

const nav = (page, name) => page.getByRole('navigation', { name: 'Secciones de administración' }).getByRole('button', { name, exact: true }).click();
const leave = page => page.getByRole('dialog', { name: '¿Salir sin guardar?' });
const outside = page => page.mouse.click(4, 400);
async function shot(page, name) {
  if (!process.env.VALK_SHOTS) return;
  await page.addStyleTag({ content: '#resultsrow table tbody td:not(:last-child){color:transparent!important}' });
  await page.screenshot({ path: `${process.env.VALK_SHOTS}/${name}.png` });
}
/** Un campo por fila y cada rótulo sobre su campo. */
async function expectVertical(modal) {
  await expect(modal.locator('.at-admin-field').first()).toBeVisible();
  const boxes = await modal.locator('.at-admin-field').evaluateAll(all => all.filter(f => f.checkVisibility({ visibilityProperty: true })).map(f => {
    const box = f.getBoundingClientRect(), label = f.querySelector('span').getBoundingClientRect(), field = f.querySelector('input,select').getBoundingClientRect();
    return { top: box.top, bottom: box.bottom, stacked: label.bottom <= field.top };
  }));
  expect(boxes.length).toBeGreaterThan(0);
  boxes.forEach((box, i) => {
    expect(box.stacked).toBe(true);
    if (i) expect(box.top).toBeGreaterThanOrEqual(boxes[i - 1].bottom);
  });
}
async function expectIcons(modal) {
  for (const button of await modal.locator('.botonesformulario .adminbtn:visible').all()) {
    const icon = button.locator('.icon > div');
    await expect(icon).toBeVisible();
    expect(await icon.evaluate(i => getComputedStyle(i).maskImage)).toContain('.svg');
  }
}

for (const [device, viewport] of [['escritorio', { width: 1280, height: 800 }], ['móvil', { width: 390, height: 800 }]]) {
  test(`ficha de alumno en ${device}: vertical, con iconos y aviso solo si hay cambios`, async ({ page }) => {
    await page.setViewportSize(viewport);
    await login(page, accounts.admin);
    await search(page, '99999991');
    const modal = page.locator('#at-admin-create');
    const edit = page.locator('#resultstable tbody tr').filter({ hasText: '99.999.991-3' }).getByRole('button', { name: 'Editar este Usuario' });
    const names = modal.locator('input[name=nombres]');
    const open = async () => { await edit.click(); await ajaxIdle(page); await expect(names).toBeVisible(); };

    await open();
    await expectVertical(modal);
    await expectIcons(modal);
    expect(await modal.evaluate(d => d.scrollWidth - d.clientWidth)).toBeLessThanOrEqual(0);
    await shot(page, `${device}-editar`);

    // Recorrer los campos sin modificarlos no es un cambio.
    const birth = modal.locator('input[name=fechanacimiento]');
    await birth.focus();
    await expect(birth).toHaveValue('2000-01-01');
    await names.focus();
    await expect(birth).toHaveValue('01-01-2000');
    await outside(page);
    await expect(modal).toBeHidden();
    await expect(leave(page)).toBeHidden();
    await expect(edit).toBeFocused();

    const exits = [
      () => outside(page), () => page.keyboard.press('Escape'),
      () => modal.locator('> button').click(), () => modal.getByRole('button', { name: 'Cancelar', exact: true }).click(),
    ];
    await open();
    await names.fill('Sin guardar');
    for (const exit of exits) {
      await exit();
      await expect(leave(page)).toContainText('Si sales se perderán los datos.');
      await page.keyboard.press('Escape');
      await expect(leave(page)).toBeHidden();
      await expect(names).toBeFocused();
      await expect(names).toHaveValue('Sin guardar');
    }
    await outside(page);
    await shot(page, `${device}-aviso`);
    await leave(page).getByRole('button', { name: 'Salir sin guardar' }).click();
    await expect(modal).toBeHidden();
    await open();
    await expect(names).toHaveValue('Alumno');

    // Volver al valor original tampoco es un cambio; soltar el mouse afuera no cierra.
    await names.fill('Otro');
    await names.fill('Alumno');
    const box = await names.boundingBox();
    await page.mouse.move(box.x + 20, box.y + 10);
    await page.mouse.down();
    await page.mouse.move(4, 400);
    await page.mouse.up();
    await expect(modal).toBeVisible();
    // Un alumno guardado queda sin cambios pendientes y conserva su fecha.
    await birth.focus();
    await modal.getByRole('button', { name: 'Guardar', exact: true }).click();
    await ajaxIdle(page);
    expect(sql("SELECT FechaNacimiento FROM dbo.Usuario WHERE Username='99999991';")).toContain('2000');
    await outside(page);
    await expect(modal).toBeHidden();
    await ajaxIdle(page);

    await page.locator('.at-admin-heading').getByRole('button', { name: 'Nuevo Alumno' }).click();
    await ajaxIdle(page);
    await expectVertical(modal);
    await expectIcons(modal);
    await shot(page, `${device}-crear`);
    await modal.locator('select[name=sede]').selectOption({ index: 1 });
    await outside(page);
    await expect(leave(page)).toBeVisible();
    await leave(page).getByRole('button', { name: 'Salir sin guardar' }).click();
    await expect(modal).toBeHidden();
  });
}

test('docentes y catálogos usan la misma salida, en crear y en editar', async ({ page }) => {
  await login(page, accounts.admin);
  for (const [name, table, button] of [
    ['Docentes', 'docentetable', 'Nuevo Docente'], ['Universidades', 'universidadtable', 'Nueva Universidad'],
    ['Sedes', 'sedetable', 'Nueva Sede'], ['Carreras', 'carrerastable', 'Nueva Carrera'], ['Vacunas', 'vacunastable', 'Nueva Vacuna'],
  ]) {
    await nav(page, name);
    await page.locator(`#${table}_filter input`).fill(name === 'Docentes' ? 'docente.prueba' : 'VALK QA');
    for (const opener of [page.locator('.at-admin-heading').getByRole('button', { name: button }),
      page.locator(`#${table} tbody tr`).first().getByRole('button', { name: /^Editar/ })]) {
      const modal = page.locator('dialog[open]:not(#at-admin-leave)');
      await opener.click();
      await ajaxIdle(page);
      await expectVertical(modal);
      await expectIcons(modal);
      await outside(page);
      await expect(modal).toHaveCount(0);
      await opener.click();
      await ajaxIdle(page);
      await modal.locator('input:not([type=hidden])').first().fill('A medias');
      if (name === 'Sedes') await shot(page, `sedes-${await modal.getAttribute('id')}`);
      await outside(page);
      await leave(page).getByRole('button', { name: 'Salir sin guardar' }).click();
      await expect(modal).toHaveCount(0);
    }
  }
  // La confirmación de eliminar también se cierra con un clic afuera, sin eliminar.
  const remove = page.locator('#docentetable tbody tr').first().getByRole('button', { name: /^Eliminar/ });
  await nav(page, 'Docentes');
  await remove.click();
  await expect(page.locator('#at-admin-delete')).toBeVisible();
  await outside(page);
  await expect(page.locator('#at-admin-delete')).toBeHidden();
  await expect(remove).toBeVisible();
});

test('guardar en un catálogo conserva filtro, orden, cantidad y página', async ({ page }) => {
  await login(page, accounts.admin);
  await nav(page, 'Carreras');
  const state = () => page.evaluate(() => {
    const t = window.jQuery('#carrerastable').DataTable();
    return { search: t.search(), order: t.order().map(o => o.slice(0, 2)), length: t.page.len(), page: t.page() };
  });
  await page.evaluate(() => window.jQuery('#carrerastable').DataTable().search('a').order([[0, 'desc']]).draw().page(1).draw(false));
  const before = await state();
  expect(before.page).toBe(1);
  await page.locator('#carrerastable tbody tr').first().getByRole('button', { name: /^Editar/ }).click();
  await page.locator('#at-admin-edit').getByRole('button', { name: 'Guardar' }).click();
  await ajaxIdle(page);
  expect(await state()).toEqual(before);
  await expect(page.locator('#carrerastable_filter input')).toHaveValue('a');
});

test('en tableta la tabla de alumnos muestra completas sus acciones', async ({ page }) => {
  await login(page, accounts.admin);
  await search(page, '99999991');
  for (const width of [768, 1024]) {
    await page.setViewportSize({ width, height: 900 });
    const table = page.locator('#resultstable');
    expect(await table.evaluate(t => t.scrollWidth - t.clientWidth), String(width)).toBeLessThanOrEqual(0);
    await expect(table.getByRole('button', { name: 'Modificar Vacunas' }).first()).toBeInViewport({ ratio: 1 });
    await shot(page, `tableta-${width}`);
  }
});
