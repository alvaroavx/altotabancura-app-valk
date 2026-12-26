import { test, expect, accounts, login, ajaxIdle, search } from './helpers.mjs';
import path from 'node:path';

const section = (page, name) => page.getByRole('navigation', { name: 'Secciones de administración' }).getByRole('button', { name, exact: true });
const heading = page => page.locator('#at-admin-title');
const modal = page => page.getByRole('dialog', { name: 'Confirmar eliminación' });

test('Administrador navega con teclado y edita fichas sin cambiar su selección de búsqueda', async ({ page }) => {
  await login(page, accounts.admin);
  const alumnos = section(page, 'Alumnos');
  await expect(alumnos).toHaveAttribute('aria-current', 'page');
  await alumnos.focus();
  await page.keyboard.press('Tab');
  await expect(section(page, 'Docentes')).toBeFocused();
  await page.keyboard.press('Enter');
  await expect(heading(page)).toHaveText('Docentes');
  await expect(page.locator('#docentetable')).toBeVisible();
  await page.keyboard.press('Tab');
  await expect(section(page, 'Universidades')).toBeFocused();
  await page.keyboard.press('Space');
  await expect(heading(page)).toHaveText('Universidades');
  await expect(page.locator('#universidadtable')).toBeVisible();
  await alumnos.click();
  await search(page, '99999991');
  const row = page.locator('#resultstable tbody tr').filter({ hasText: '99.999.991-3' });
  const edit = row.getByRole('button', { name: 'Editar este Usuario' });
  await edit.focus();
  await page.keyboard.press('Space');
  const form = page.locator('#formAlumno');
  const names = form.getByRole('textbox', { name: 'Nombres', exact: true });
  await expect(names).toBeFocused();
  await expect(names).toHaveValue('Alumno');
  await page.locator('#usuarioform').getByRole('button', { name: 'Cancelar', exact: true }).click();
  await expect(form).toHaveCount(0);
  await expect(edit).toBeFocused();
  await expect(page.locator('#alumno')).toHaveValue('99999991');
});

test('Catálogo crea, edita y elimina una universidad ficticia con confirmación', async ({ page, watch }) => {
  const name = 'QA Fase3 ' + Date.now();
  let currentName = name;
  await login(page, accounts.admin);
  await section(page, 'Universidades').click();
  const panel = page.locator('#universidadesrow');
  const filter = panel.locator('#universidadtable_filter input');
  const row = () => panel.locator('#universidadtable tbody tr').filter({ hasText: currentName });
  try {
    await page.getByRole('button', { name: 'Nueva Universidad' }).click();
    await panel.locator('#formUniversidad').getByRole('textbox', { name: 'Nombre', exact: true }).fill(name);
    await panel.locator('#formUniversidad').getByRole('button', { name: 'Crear' }).click();
    await ajaxIdle(page);
    await filter.fill(name);
    await expect(row()).toHaveCount(1);
    await row().getByRole('button', { name: 'Editar esta Universidad' }).click();
    const next = name + ' editada';
    const editor = page.getByRole('dialog', { name: 'Editar universidad' });
    await editor.getByRole('textbox', { name: 'Nombre', exact: true }).fill(next);
    await editor.getByRole('button', { name: 'Guardar' }).click();
    currentName = next;
    await ajaxIdle(page);
    await filter.fill(next);
    await expect(row()).toHaveCount(1);
    const before = watch.count('RemoveUniversidad');
    const remove = row().getByRole('button', { name: 'Eliminar esta Universidad' });
    await remove.focus();
    await page.keyboard.press('Enter');
    await expect(modal(page)).toBeVisible();
    await expect(modal(page).getByRole('button', { name: 'Cancelar' })).toBeFocused();
    await page.keyboard.press('Escape');
    await expect(modal(page)).not.toBeVisible();
    await expect(remove).toBeFocused();
    expect(watch.count('RemoveUniversidad')).toBe(before);
    await remove.click();
    await modal(page).getByRole('button', { name: 'Eliminar' }).click();
    await ajaxIdle(page);
    await filter.fill(next);
    await expect(row()).toHaveCount(0);
    expect(watch.count('RemoveUniversidad')).toBe(before + 1);
  } finally {
    await filter.fill(name);
    const leftover = panel.locator('#universidadtable tbody tr').filter({ hasText: name }).getByRole('button', { name: 'Eliminar esta Universidad' });
    if (await leftover.count() === 1) {
      await leftover.click();
      await modal(page).getByRole('button', { name: 'Eliminar' }).click();
      await ajaxIdle(page);
    }
  }
});

test('Administrador agrega una dosis al fixture por el flujo existente y la retira con confirmación', async ({ page, watch }) => {
  await login(page, accounts.admin);
  await search(page, '99999991');
  await page.locator('#resultstable tbody tr').filter({ hasText: '99.999.991-3' }).getByRole('button', { name: 'Modificar Vacunas' }).click();
  const vaccines = page.locator('#vacunasformulario');
  await expect(vaccines).toBeVisible();
  const rows = vaccines.locator('.vacunarow[data-idusuariovacuna]');
  const count = await rows.count();
  const before = watch.count('UserVaccine');
  await vaccines.getByRole('button', { name: 'Agregar otra Vacuna' }).first().click();
  await expect(rows).toHaveCount(count + 1);
  expect(watch.count('UserVaccine')).toBe(before + 1);
  const added = rows.last();
  await expect(added.getByLabel('Dosis', { exact: true })).toBeVisible();
  await added.getByRole('button', { name: 'Eliminar esta Vacuna' }).click();
  await modal(page).getByRole('button', { name: 'Eliminar' }).click();
  await expect(rows).toHaveCount(count);
  expect(watch.count('DetachVaccine')).toBe(1);
});

test('Administrador renderiza todas las secciones con datos ficticios en móvil y escritorio', async ({ page }) => {
  const evidence = process.env.VALK_ADMIN_EVIDENCE;
  await login(page, accounts.admin);
  const capture = async name => {
    for (const width of [320, 360, 1280]) {
      await page.setViewportSize({ width, height: 940 });
      await page.evaluate(() => document.fonts.ready);
      const dimensions = await page.evaluate(() => ({ viewport: innerWidth, body: document.documentElement.scrollWidth }));
      expect(dimensions.body).toBe(dimensions.viewport);
      if (evidence && width !== 320) {
        await page.screenshot({ path: path.join(evidence, name + '-' + width + '.png'), fullPage: true });
      }
    }
  };
  await search(page, '99999991');
  await page.locator('#resultstable tbody tr').filter({ hasText: '99.999.991-3' }).getByRole('button', { name: 'Editar este Usuario' }).click();
  await expect(page.locator('#formAlumno')).toBeVisible();
  await ajaxIdle(page);
  await capture('admin-alumnos');
  await page.locator('#usuarioform').getByRole('button', { name: 'Cancelar', exact: true }).click();
  await section(page, 'Docentes').click();
  await expect(page.locator('#docentetable_filter input')).toBeVisible();
  await page.locator('#docentetable_filter input').fill('docente.prueba@local.test');
  await expect(page.locator('#docentetable tbody tr')).toHaveCount(1);
  await page.locator('#docentetable tbody tr').getByRole('button', { name: 'Editar este Docente' }).click();
  await expect(page.locator('#formDocente')).toBeVisible();
  await ajaxIdle(page);
  await capture('admin-docentes');
  await page.locator('#docenteform').getByRole('button', { name: 'Cancelar', exact: true }).click();
  for (const [name, id] of [['Universidades', 'universidadtable'], ['Sedes', 'sedetable'], ['Carreras', 'carrerastable'], ['Vacunas', 'vacunastable']]) {
    await section(page, name).click();
    await page.locator('#' + id + '_filter input').fill('VALK QA');
    await capture('admin-' + name.toLowerCase());
  }
});

test('El menú administrativo cede su espacio al contenido en escritorio y móvil', async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 850 });
  await login(page, accounts.admin);
  const menu = page.locator('.at-admin-sidebar');
  const toggle = page.locator('#at-admin-menu-toggle');
  const content = page.locator('.at-admin-content');
  await expect(menu).toBeVisible();
  await expect(toggle).toHaveAccessibleName('Ocultar menú');
  const logo = await page.locator('#brand').boundingBox();
  const button = await toggle.boundingBox();
  expect(button.x + button.width).toBeLessThanOrEqual(logo.x);
  expect(button.y + button.height).toBeLessThanOrEqual(60);
  const initial = await content.boundingBox();
  // El portal se nombra junto al logo, a su derecha, y el saludo va al otro extremo.
  const portal = await page.locator('#message').boundingBox();
  expect(portal.x).toBeGreaterThanOrEqual(logo.x + logo.width);
  expect(portal.x - logo.x - logo.width).toBeLessThan(40);
  const greeting = page.locator('#greets');
  await expect(greeting).toHaveText(new RegExp(`^Hola, ${accounts.admin.user.split('@')[0]}$`, 'i'));
  expect((await greeting.boundingBox()).x).toBeGreaterThan(portal.x + portal.width);
  await toggle.click();
  // Cerrado quedan solo los iconos, con su nombre accesible y en uso.
  await expect(menu).toBeVisible();
  expect((await menu.boundingBox()).width).toBe(58);
  await section(page, 'Docentes').click();
  await expect(heading(page)).toHaveText('Docentes');
  expect((await menu.boundingBox()).width).toBe(58);
  if (process.env.VALK_SHOTS) {
    await page.addStyleTag({ content: '#resultsrow tbody td:not(:last-child){color:transparent!important}' });
    await page.screenshot({ path: `${process.env.VALK_SHOTS}/menu-cerrado.png` });
    await toggle.click();
    await page.screenshot({ path: `${process.env.VALK_SHOTS}/menu-abierto.png` });
    await toggle.click();
    await page.setViewportSize({ width: 768, height: 850 });
    await page.screenshot({ path: `${process.env.VALK_SHOTS}/menu-tableta.png` });
    await page.setViewportSize({ width: 1280, height: 850 });
  }
  await expect(toggle).toHaveAttribute('aria-expanded', 'false');
  await expect(toggle).toHaveAccessibleName('Mostrar menú');
  expect((await content.boundingBox()).width).toBeGreaterThan(initial.width);
  await page.setViewportSize({ width: 390, height: 844 });
  await expect(menu).toBeHidden();
  await toggle.click();
  await expect(menu).toBeVisible();
  if (process.env.VALK_SHOTS) await page.screenshot({ path: `${process.env.VALK_SHOTS}/menu-movil.png` });
  for (const button of await menu.getByRole('button').all()) {
    const box = await button.boundingBox();
    expect(Math.min(box.width, box.height)).toBeGreaterThanOrEqual(44);
  }
  await section(page, 'Universidades').click();
  await expect(menu).toBeVisible();
  await expect(heading(page)).toHaveText('Universidades');
  await expect(page.locator('#universidadtable')).toBeVisible();
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(390);
});
