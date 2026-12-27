import { test, expect, accounts, login, prepareAccounts, ajaxIdle, search } from './helpers.mjs';

test.beforeAll(() => prepareAccounts());

const columns = { 'Nombre': 1, 'RUT': 3, 'Fecha de nacimiento': 5, 'Carrera': 7, 'Sede': 9, 'Universidad': 11 };

for (const [device, viewport] of [['escritorio', { width: 1280, height: 800 }], ['tableta', { width: 900, height: 800 }], ['móvil', { width: 390, height: 800 }]]) {
  test(`alumnos se ordenan por columna en ${device}`, async ({ page, watch }) => {
    await page.setViewportSize(viewport);
    await login(page, accounts.admin);
    await search(page, '');
    const header = name => page.locator('#resultstable thead th', { hasText: new RegExp(`^${name}$`) });
    const order = page.locator('#filtros_data [data-tipo=orderby]');
    const number = page.locator('#filtros_data [data-tipo=numeropagina]');
    await expect(header('Nombre')).toHaveAttribute('aria-sort', 'ascending');

    const values = index => page.locator('#resultstable tbody tr').evaluateAll(
      (rows, i) => rows.map(r => r.cells[i].textContent.trim()), index);
    for (const [name, value] of Object.entries(columns)) {
      const button = header(name).getByRole('button', { name });
      const index = await header(name).evaluate(th => th.cellIndex);
      // Nombre parte ascendente: el primer clic lo invierte.
      const directions = name === 'Nombre' ? ['descending', 'ascending'] : ['ascending', 'descending'];
      const first = {};
      for (const direction of directions) {
        const loads = watch.count('LoadResultadosPaginado');
        await button.click();
        await ajaxIdle(page);
        await expect(header(name)).toHaveAttribute('aria-sort', direction);
        await expect(order).toHaveAttribute('data-valor', String(value + (direction === 'descending' ? 1 : 0)));
        await expect(page.locator('#resultstable th[aria-sort$=ending]')).toHaveCount(1);
        await expect(button).toBeFocused();
        expect(watch.count('LoadResultadosPaginado')).toBe(loads + 1);
        first[direction] = (await values(index))[0];
      }
      // Sin volcar valores al informe: solo se compara el resultado.
      expect(first.ascending.localeCompare(first.descending, 'es', { sensitivity: 'base' }) < 0, `${name} cambia de extremo`).toBe(true);
    }

    // Se mantiene al paginar y al buscar; cambiar el orden vuelve a la primera página.
    await page.evaluate(() => $.ActualizaFiltros('numeropagina', 2));
    await ajaxIdle(page);
    await expect(header('Universidad')).toHaveAttribute('aria-sort', 'descending');
    await header('RUT').getByRole('button').click();
    await ajaxIdle(page);
    await expect(number).toHaveAttribute('data-valor', '1');

    await search(page, '99999');
    await expect(header('RUT')).toHaveAttribute('aria-sort', 'ascending');
    const ruts = await values(2);
    expect(ruts.length).toBeGreaterThan(1);
    expect(JSON.stringify(ruts) === JSON.stringify([...ruts].sort())).toBe(true);
    if (process.env.VALK_SHOTS) {
      await page.addStyleTag({ content: '#resultstable tbody td:not(:last-child){color:transparent!important}' });
      await page.locator('#pagesizer').evaluate(e => e.scrollIntoView());
      await page.screenshot({ path: `${process.env.VALK_SHOTS}/orden-${device}.png` });
    }

    await page.getByRole('button', { name: 'Eliminar filtros' }).click();
    await ajaxIdle(page);
    await expect(header('Nombre')).toHaveAttribute('aria-sort', 'ascending');
  });
}
