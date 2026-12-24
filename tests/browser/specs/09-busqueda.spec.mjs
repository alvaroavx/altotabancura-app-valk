import {test, expect, login, accounts, search, ajaxIdle, sql} from './helpers.mjs';

const ids = page => page.locator('#resultstable tbody tr[data-idusuario]').evaluateAll(rows => rows.map(r => r.dataset.idusuario));

test('Cada página trae todas sus filas y ningún alumno se pierde ni se repite', async ({page, watch}) => {
  await login(page, accounts.admin);
  await search(page, '');
  const seen = await ids(page);
  expect(seen.length).toBe(10);
  await page.getByRole('button', {name: 'Página 2', exact: true}).click();
  await ajaxIdle(page);
  seen.push(...await ids(page));
  await page.locator('.pagesize').selectOption('20');
  await ajaxIdle(page);
  expect(await ids(page)).toEqual(seen);
  expect(new Set(seen).size).toBe(20);
});

test('El paginador es breve, permite ir a cualquier página y una búsqueda nueva parte en la primera', async ({page, watch}) => {
  await login(page, accounts.admin);
  await search(page, '');
  expect(await page.locator('.pagina').count()).toBeLessThanOrEqual(7);
  const go = page.locator('.irpagina');
  const last = Number(await go.getAttribute('max'));
  await go.fill(String(last + 50));
  await go.press('Enter');
  await ajaxIdle(page);
  await expect(page.locator('.pagina.activa')).toHaveText(String(last));
  expect((await ids(page)).length).toBeGreaterThan(0);
  await search(page, '99999991');
  await expect(page.locator('.pagina.activa')).toHaveText('1');
  expect((await ids(page)).length).toBeGreaterThan(0);
});

test('Buscar varias palabras exige todas y no repite alumnos', async ({page, watch}) => {
  await login(page, accounts.admin);
  const name = sql("SELECT TOP 1 LTRIM(RTRIM(Nombres))+' '+LTRIM(RTRIM(Apellidos)) FROM Usuario WHERE Rut LIKE '99999991%' OR Rut LIKE '99.999.991%'");
  await search(page, name);
  const words = name.toLowerCase().split(/\s+/);
  const rows = await page.locator('#resultstable tbody tr[data-idusuario]').allTextContents();
  expect(rows.length).toBeGreaterThan(0);
  for (const row of rows) for (const word of words) expect(row.toLowerCase()).toContain(word);
  const found = await ids(page);
  expect(new Set(found).size).toBe(found.length);
});
