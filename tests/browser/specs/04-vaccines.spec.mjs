import { test, expect, accounts, login, prepareAccounts, ajaxIdle, search, sql } from './helpers.mjs';

test.beforeAll(() => prepareAccounts());
const createdVaccines = [];
test.afterAll(() => {
  for (const id of createdVaccines) sql(`DELETE FROM dbo.Vacuna WHERE IdVacuna=${id} AND NOT EXISTS(SELECT 1 FROM dbo.UsuarioVacuna WHERE IdVacuna=${id});`);
  prepareAccounts();
});

const studentId = () => sql("SELECT IdUsuario FROM dbo.Usuario WHERE Username='99999991';");

test('B-05 agregar una dosis y cambiar solo su fecha la guarda', async ({ page, watch }) => {
  const id = studentId();
  const before = Number(sql(`SELECT COUNT(*) FROM dbo.UsuarioVacuna WHERE IdUsuario=${id};`));
  await login(page, accounts.admin);
  await search(page, '99999991');
  await page.locator('#resultstable [onclick^="$.LoadUsuario("]').first().click();
  await expect(page.locator('#usuarioform')).toHaveClass(/open/);
  await ajaxIdle(page);
  await page.getByRole('tab', { name: /^Vacunas/ }).click();
  const rows = page.locator('#vacunasformulario div.vacunarow');
  await expect(rows).toHaveCount(before);
  await page.locator('#vacunasformulario').getByRole('button', { name: 'Agregar otra Vacuna' }).click();
  await expect(rows).toHaveCount(before + 1);
  await ajaxIdle(page);

  const added = rows.last();
  const addedId = await added.getAttribute('data-idusuariovacuna');
  await added.locator('input[name=fecha]').fill('2019-03-04');
  await expect(added).toHaveAttribute('data-edited', 'true');
  await page.locator('#usuarioform [onclick^="$.SaveUsuario("]').click();
  await ajaxIdle(page);
  await expect.poll(() => sql(`SELECT CONVERT(char(10),Fecha,23) FROM dbo.UsuarioVacuna WHERE IdUsuarioVacuna=${addedId};`)).toBe('2019-03-04');
});

test('B-06 una vacuna sin lote se edita sin inventar un lote', async ({ page, watch }) => {
  const name = `Valk QA ${Date.now()}`;
  sql(`INSERT dbo.Vacuna(Vacuna, Folio, IdEstado) VALUES('${name}', '', 1);`);
  const id = sql(`SELECT MAX(IdVacuna) FROM dbo.Vacuna WHERE Vacuna='${name}';`);
  if (!/^\d+$/.test(id)) throw new Error('No se identificó la vacuna creada');
  createdVaccines.push(id);
  await login(page, accounts.admin);
  const vacunas = page.getByRole('navigation', { name: 'Secciones de administración' }).getByRole('button', { name: 'Vacunas', exact: true });
  await vacunas.click();
  // La tabla pagina en el cliente (DataTables): se filtra con su buscador.
  await page.locator('#vacunastable_filter input').fill(name);
  const row = page.locator(`#vacunastable tr[data-idvacuna="${id}"]`);
  await expect(row).toBeAttached();
  await row.locator('[onclick^="$.EditThis("]').first().evaluate(el => el.click());
  const editor = page.getByRole('dialog', { name: 'Editar vacuna' });
  await expect(editor.locator('input[name=folio]')).toHaveValue('');
  await editor.locator('input[name=vacuna]').fill(`${name} editada`);
  await editor.getByRole('button', { name: 'Guardar' }).click();
  await ajaxIdle(page);
  await expect.poll(() => sql(`SELECT CONCAT(Vacuna,'|',ISNULL(Folio,'<null>')) FROM dbo.Vacuna WHERE IdVacuna=${id};`)).toBe(`${name} editada|`);
});

test('B-06 una vacuna nueva sigue exigiendo lote', async ({ page, watch }) => {
  await login(page, accounts.admin);
  await page.locator('[data-create-view=vacunas]').evaluate(el => el.click());
  const form = page.locator('#vacunaform');
  await expect(form).toHaveClass(/open/);
  await form.locator('input[name=vacuna]').fill(`Valk QA sin lote ${Date.now()}`);
  const before = watch.count('CreateModifyVacuna');
  await form.locator('[onclick^="$.SaveVacuna("]').evaluate(el => el.click());
  await expect(form.locator('input[name=folio]')).toHaveCSS('border-color', 'rgb(255, 0, 0)');
  await ajaxIdle(page);
  expect(watch.count('CreateModifyVacuna')).toBe(before);
});
