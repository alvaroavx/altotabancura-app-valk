import { test, expect, accounts, login, prepareAccounts, ajaxIdle, search, sql } from './helpers.mjs';

const student = "(SELECT IdUsuario FROM dbo.Usuario WHERE Username='99999991')";
/** Deja al alumno ficticio con esta cantidad de dosis. */
function doses(total) {
  prepareAccounts();
  sql(`DECLARE @i INT=(SELECT COUNT(*) FROM dbo.UsuarioVacuna WHERE IdUsuario=${student});
    WHILE @i<${total} BEGIN SET @i=@i+1;
      INSERT dbo.UsuarioVacuna(IdVacuna,IdUsuario,Numero,Fecha) SELECT TOP 1 IdVacuna,IdUsuario,@i,DATEADD(MONTH,@i,'2020-01-01') FROM dbo.UsuarioVacuna WHERE IdUsuario=${student}; END`);
}
test.afterAll(() => {
  sql(`DELETE FROM dbo.UsuarioVacuna WHERE IdUsuario=${student} AND IdUsuarioVacuna NOT IN (SELECT MIN(IdUsuarioVacuna) FROM dbo.UsuarioVacuna WHERE IdUsuario=${student});`);
  prepareAccounts();
});

const row = page => page.locator('#resultstable tbody tr').filter({ hasText: '99.999.991-3' });
const tab = (page, name) => page.getByRole('tab', { name });
async function shot(page, name) {
  if (process.env.VALK_SHOTS) await page.screenshot({ path: `${process.env.VALK_SHOTS}/${name}.png` });
}

for (const [device, viewport, fits] of [['escritorio', { width: 1280, height: 800 }, 6], ['móvil', { width: 390, height: 800 }, 3]]) {
  test(`las vacunas caben en la ficha en ${device}`, async ({ page }) => {
    await page.setViewportSize(viewport);
    for (const total of [fits, 18]) {
      doses(total);
      await page.context().clearCookies();
      await login(page, accounts.admin);
      await search(page, '99999991');
      await row(page).getByRole('button', { name: 'Modificar Vacunas' }).click();
      await ajaxIdle(page);
      const modal = page.locator('#at-admin-create'), list = page.locator('#vacunasformulario');
      await expect(tab(page, /^Vacunas/)).toHaveAttribute('aria-selected', 'true');
      await expect(tab(page, /^Vacunas/)).toContainText(String(total));
      await expect(list.locator('.vacunarow')).toHaveCount(total);
      await shot(page, `${device}-${total}-vacunas`);
      // El modal completo queda en pantalla: solo la lista larga se desplaza.
      const box = await modal.boundingBox();
      expect(box.y).toBeGreaterThanOrEqual(0);
      expect(box.y + box.height).toBeLessThanOrEqual(viewport.height);
      expect(await modal.evaluate(d => [d.scrollHeight - d.clientHeight, d.scrollWidth - d.clientWidth].map(n => Math.max(n, 0)))).toEqual([0, 0]);
      expect(await list.evaluate(l => l.scrollWidth - l.clientWidth)).toBeLessThanOrEqual(0);
      const overflow = await list.evaluate(l => l.scrollHeight - l.clientHeight);
      if (total === fits) expect(overflow).toBeLessThanOrEqual(0);
      else expect(overflow).toBeGreaterThan(0);
      await expect(modal.getByRole('button', { name: 'Guardar', exact: true })).toBeInViewport({ ratio: 1 });
      if (device === 'escritorio') {
        const tops = await list.locator('.vacunarow').nth(1).evaluate(r => [...r.querySelectorAll('input,select')].map(f => Math.round(f.getBoundingClientRect().top)));
        expect(new Set(tops).size).toBe(1);
        await tab(page, 'Datos').click();
        expect((await modal.boundingBox()).height).toBe(box.height);
        await shot(page, `${device}-${total}-datos`);
      }
    }
  });
}

test('las pestañas guardan ambas partes y muestran dónde falta un dato', async ({ page, watch }) => {
  doses(2);
  await login(page, accounts.admin);
  await search(page, '99999991');
  await row(page).getByRole('button', { name: 'Editar este Usuario' }).click();
  await ajaxIdle(page);
  const modal = page.locator('#at-admin-create');
  const names = modal.locator('input[name=nombres]'), rows = modal.locator('.vacunarow');
  const save = modal.getByRole('button', { name: 'Guardar', exact: true });
  await expect(tab(page, 'Datos')).toHaveAttribute('aria-selected', 'true');
  await expect(names).toBeFocused();
  await expect(rows.first()).toBeHidden();

  // Solo datos: no se envían vacunas.
  const sent = watch.count('UserVaccine');
  await save.click();
  await ajaxIdle(page);
  await expect(tab(page, 'Datos')).toHaveAttribute('aria-selected', 'true');
  expect(watch.count('UserVaccine')).toBe(sent);

  // Con el teclado se pasa a Vacunas; un cambio ahí se guarda aunque se vuelva a Datos.
  await tab(page, 'Datos').focus();
  await page.keyboard.press('ArrowRight');
  await expect(tab(page, /^Vacunas/)).toBeFocused();
  await expect(names).toBeHidden();
  await rows.last().locator('input[name=fecha]').fill('2021-05-06');
  await tab(page, 'Datos').click();
  await save.click();
  await ajaxIdle(page);
  expect(watch.count('UserVaccine')).toBe(sent + 1);
  await expect.poll(() => sql(`SELECT COUNT(*) FROM dbo.UsuarioVacuna WHERE IdUsuario=${student} AND CONVERT(char(10),Fecha,23)='2021-05-06';`)).toBe('1');

  // Un dato vacío en la otra pestaña la muestra y pone el foco en él.
  const saves = watch.count('CreateModifyUsuario');
  await names.fill('');
  await tab(page, /^Vacunas/).click();
  await save.click();
  await ajaxIdle(page);
  await expect(names).toBeFocused();
  expect(watch.count('CreateModifyUsuario')).toBe(saves);

  // "Seguir editando" vuelve a la pestaña del cambio.
  await tab(page, /^Vacunas/).click();
  await page.mouse.click(4, 400);
  await page.getByRole('button', { name: 'Seguir editando' }).click();
  await expect(names).toBeFocused();
  await names.fill('Alumno');

  // Agregar suma una fila, la deja a la vista y actualiza el contador; eliminar pide confirmación.
  await tab(page, /^Vacunas/).click();
  await modal.getByRole('button', { name: 'Agregar otra Vacuna' }).click();
  await expect(rows).toHaveCount(3);
  await expect(tab(page, /^Vacunas/)).toContainText('3');
  await expect(rows.last().locator('select')).toBeFocused();
  await rows.last().getByRole('button', { name: 'Eliminar esta Vacuna' }).click();
  await page.locator('#at-admin-delete').getByRole('button', { name: 'Eliminar' }).click();
  await expect(rows).toHaveCount(2);
  await expect(tab(page, /^Vacunas/)).toContainText('2');
});
