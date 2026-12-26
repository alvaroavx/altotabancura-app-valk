import {test, expect, login, accounts} from './helpers.mjs';

test('La lista de universidades llega una vez y se copia al editar una sede', async ({page, watch}) => {
  await login(page, accounts.admin);
  await page.getByRole('navigation', {name: 'Secciones de administración'}).getByRole('button', {name: 'Sedes', exact: true}).click();
  const row = page.locator('#sedetable tbody tr').first();
  await expect(row).toBeVisible();
  const total = await page.locator('#universidades-opciones').evaluate(t => t.content.querySelectorAll('option').length);
  const select = row.locator('select[name=universidad]');
  const current = (await row.locator('td').nth(1).locator('.view').textContent()).trim();
  expect(await select.locator('option').count()).toBeLessThanOrEqual(1);

  await row.locator('[title="Editar esta Sede"]').click();
  const editor = page.getByRole('dialog', {name: 'Editar sede'}).locator('select[name=universidad]');
  await expect(editor).toBeVisible();
  expect(await editor.locator('option').count()).toBe(total);
  expect((await editor.locator('option:checked').textContent()).trim()).toBe(current);
});
