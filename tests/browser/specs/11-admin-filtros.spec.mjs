import { test, expect, accounts, login, prepareAccounts, ajaxIdle } from './helpers.mjs';

test.beforeAll(() => prepareAccounts());

const trigger = (page, name) => page.locator('.at-admin-filter-trigger', { hasText: name });
const state = (page, key) => page.locator(`#filtros_data [data-tipo=${key}]`);
const chip = page => page.locator('.at-admin-filter-chip');
// Las capturas opcionales ocultan las filas: la copia restaura datos reales.
async function shot(page, name) {
  if (!process.env.VALK_SHOTS) return;
  await page.addStyleTag({ content: '#resultstable tbody td:not(:last-child){color:transparent!important}#message{visibility:hidden}' });
  await page.screenshot({ path: `${process.env.VALK_SHOTS}/${name}.png` });
}

for (const [device, viewport] of [['escritorio', { width: 1280, height: 800 }], ['móvil', { width: 390, height: 800 }]]) {
  test(`filtros de alumnos en ${device}: lista superpuesta, buscador y un filtro por tipo`, async ({ page, watch }) => {
    await page.setViewportSize(viewport);
    await login(page, accounts.admin);
    for (const name of ['Universidades', 'Sedes', 'Carreras', 'Fecha Vacunación']) {
      await expect(trigger(page, name)).toBeVisible();
      await expect(trigger(page, name)).toHaveAttribute('aria-expanded', 'false');
    }
    await expect(page.locator('.at-admin-filter-details .valores:visible')).toHaveCount(0);
    await shot(page, `${device}-1-inicio`);

    await page.locator('#filtros .nombre.clickable').click();
    await expect(page.locator('#resultstable')).toBeVisible();
    await ajaxIdle(page);

    // Abrir la lista no desplaza los resultados.
    const top = async () => (await page.locator('#resultsrow').boundingBox()).y;
    const before = await top();
    await trigger(page, 'Sedes').click();
    const list = page.locator('.at-admin-filter-open .valores');
    const input = list.getByRole('searchbox');
    await expect(list).toBeVisible();
    await expect(input).toBeFocused();
    expect(await top()).toBe(before);
    const box = await list.boundingBox();
    expect(box.x).toBeGreaterThanOrEqual(0);
    expect(box.x + box.width).toBeLessThanOrEqual(viewport.width);
    await shot(page, `${device}-2-abierto`);

    // Escape cierra y devuelve el foco; un clic fuera también cierra.
    await page.keyboard.press('Escape');
    await expect(trigger(page, 'Sedes')).toBeFocused();
    await expect(list).toHaveCount(0);
    await trigger(page, 'Sedes').click();
    await page.locator('#at-admin-title').click();
    await expect(list).toHaveCount(0);

    // Buscar y elegir con el teclado.
    await trigger(page, 'Sedes').click();
    await input.fill('zzzz');
    await expect(list.getByText('Sin coincidencias')).toBeVisible();
    await input.fill('');
    await page.keyboard.press('ArrowDown');
    const sede = await list.locator('.opcion_filtro').first().getAttribute('data-valor');
    const loads = watch.count('LoadResultadosPaginado');
    await page.keyboard.press('Enter');
    await ajaxIdle(page);
    expect(watch.count('LoadResultadosPaginado')).toBe(loads + 1);
    await expect(state(page, 'sede')).toHaveAttribute('data-valor', sede);
    await expect(chip(page)).toHaveCount(1);
    await expect(chip(page)).toContainText('Sede: ');
    await expect(page.locator('.at-admin-filter-open')).toHaveCount(0);
    await shot(page, `${device}-3-aplicado`);

    // Otro del mismo tipo reemplaza solo a ese.
    await trigger(page, 'Sedes').click();
    await list.locator('.opcion_filtro').nth(1).click();
    await ajaxIdle(page);
    await expect(chip(page)).toHaveCount(1);
    await expect(state(page, 'sede')).not.toHaveAttribute('data-valor', sede);
    await chip(page).getByRole('button').click();
    await ajaxIdle(page);
    await expect(chip(page)).toHaveCount(0);

    // Uno de cada tipo se combinan: todas las filas cumplen los tres (datos del fixture).
    const row = page.locator('#resultstable tbody tr').filter({ hasText: '99.999.991-3' });
    await page.locator('#alumno').fill('99999991');
    await page.locator('#alumno').press('Enter');
    await ajaxIdle(page);
    await expect(row).toHaveCount(1);
    const [carrera, sedeNombre, universidad] = (await row.locator('td').allTextContents()).slice(4, 7).map(t => t.trim());
    await page.locator('#alumno').fill('');
    const names = option => option.evaluateAll(els => els.map(e => ({
      id: e.dataset.valor, name: e.firstChild.textContent.trim(), extra: e.querySelector('small')?.textContent ?? '',
    })));
    for (const [button, name, extra] of [['Universidades', universidad, ''], ['Sedes', sedeNombre, `(${universidad})`], ['Carreras', carrera, '']]) {
      await trigger(page, button).click();
      const id = (await names(list.locator('.opcion_filtro'))).find(o => o.name === name && o.extra === extra).id;
      await list.locator(`.opcion_filtro[data-valor="${id}"]`).click();
      await ajaxIdle(page);
    }
    await expect(chip(page)).toHaveCount(3);
    const cells = await page.locator('#resultstable tbody tr').evaluateAll(rows =>
      rows.map(r => Array.from(r.cells).slice(4, 7).map(c => c.textContent.trim())));
    expect(cells.length).toBeGreaterThan(0);
    expect(cells.every(c => c[0] === carrera && c[1] === sedeNombre && c[2] === universidad)).toBe(true);
    await shot(page, `${device}-3b-combinados`);

    // La x quita solo el suyo.
    await chip(page).getByRole('button', { name: /^Quitar filtro Universidad/ }).click();
    await ajaxIdle(page);
    await expect(chip(page)).toHaveCount(2);
    await expect(state(page, 'universidad')).toHaveAttribute('data-valor', '');
    await expect(state(page, 'sede')).not.toHaveAttribute('data-valor', '');
    await expect(state(page, 'carrera')).not.toHaveAttribute('data-valor', '');

    // "Eliminar filtros" también retira el filtro y deja los controles listos.
    await trigger(page, 'Carreras').click();
    await list.locator('.opcion_filtro').first().click();
    await ajaxIdle(page);
    await expect(chip(page)).toHaveCount(2);
    await page.getByRole('button', { name: 'Eliminar filtros' }).click();
    await ajaxIdle(page);
    await expect(chip(page)).toHaveCount(0);
    await expect(trigger(page, 'Carreras')).toBeVisible();
    await trigger(page, 'Fecha Vacunación').click();
    await expect(list.locator('input[type=date]')).toHaveCount(2);
    await shot(page, `${device}-4-fecha`);
    await page.keyboard.press('Escape');

    // Eliminar conserva el color de peligro en las tablas.
    await page.getByRole('navigation', { name: 'Secciones de administración' }).getByRole('button', { name: 'Docentes' }).click();
    const remove = page.locator('#docentetable .at-admin-icon-action.at-admin-danger').first();
    await expect(remove).toBeVisible();
    await expect(remove).toHaveCSS('color', 'rgb(163, 36, 59)');
    await expect(remove).toHaveCSS('border-top-color', 'rgb(163, 36, 59)');
    if (process.env.VALK_SHOTS) {
      await page.addStyleTag({ content: '#docentetable tbody td:not(:last-child){color:transparent!important}' });
      await page.mouse.wheel(0, 900);
      await page.waitForTimeout(400);
      await page.screenshot({ path: `${process.env.VALK_SHOTS}/${device}-5-docentes.png` });
    }
  });
}
