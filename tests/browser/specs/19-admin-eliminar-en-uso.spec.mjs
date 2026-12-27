import { test, expect, accounts, login, prepareAccounts, ajaxIdle, sql } from './helpers.mjs';

const name = 'VALK QA sin usos';
const clean = () => sql(`DELETE FROM dbo.Vacuna WHERE Vacuna='${name}';`);
test.beforeAll(() => { prepareAccounts(); clean(); sql(`INSERT dbo.Vacuna(Vacuna,Folio,IdEstado) VALUES('${name}','L',1);`); });
test.afterAll(clean);

test('los registros en uso muestran Eliminar inactivo con el motivo', async ({ page, watch }) => {
  await login(page, accounts.admin);
  for (const [section, table] of [['Universidades', 'universidadtable'], ['Sedes', 'sedetable'], ['Carreras', 'carrerastable'], ['Vacunas', 'vacunastable']]) {
    await page.getByRole('navigation', { name: 'Secciones de administración' }).getByRole('button', { name: section, exact: true }).click();
    await ajaxIdle(page);
    await page.locator(`#${table}_filter input`).fill('VALK QA');
    const rows = page.locator(`#${table} tbody tr`);
    const blocked = rows.getByRole('button', { name: /^No se puede eliminar: tiene \d+ usos?$/ });
    await expect(blocked.first()).toBeVisible();
    await expect(blocked.first()).toHaveAttribute('aria-disabled', 'true');
    await expect(blocked.first()).toHaveAttribute('title', /^No se puede eliminar: tiene (1 uso|\d+ usos)$/);
    // Cada fila tiene una sola de las dos versiones.
    for (const row of await rows.all()) await expect(row.getByRole('button', { name: /eliminar/i })).toHaveCount(1);
    await blocked.first().click({ force: true });
    await expect(page.locator('#at-admin-delete')).toBeHidden();
    if (process.env.VALK_SHOTS && table === 'vacunastable') await page.screenshot({ path: `${process.env.VALK_SHOTS}/en-uso.png` });
  }
  // Sin usos, se elimina como siempre.
  const free = page.locator('#vacunastable tbody tr').filter({ hasText: name });
  await free.getByRole('button', { name: 'Eliminar esta Vacuna' }).click();
  await page.locator('#at-admin-delete').getByRole('button', { name: 'Eliminar' }).click();
  await expect(free).toHaveCount(0);
  expect(watch.count('RemoveVacuna')).toBe(1);
});
