import { test, expect, accounts, login, prepareAccounts, ajaxIdle, search } from './helpers.mjs';

test.beforeAll(() => prepareAccounts());

/** Botones visibles sin title propio o heredado, o con uno que no explica nada. */
const untitled = page => page.evaluate(() => {
  const vague = /^(Grabar|Guardar|Cancelar|Crear|Eliminar|Editar|Alumnos|Docentes|Universidades|Sedes|Carreras|Vacunas)$/;
  return Array.from(document.querySelectorAll('button, [role=button], .paginate_button, th.sorting, th.sorting_asc, th.sorting_desc'))
    .filter(e => e.getClientRects().length && !(e.matches('th') && !e.textContent.trim()))
    .filter(e => { const title = e.closest('[title]')?.title.trim(); return !title || vague.test(title); })
    .map(e => (e.id || e.className) + ': ' + (e.matches('td *') ? '' : e.textContent.trim().slice(0, 40)));
});
const check = async (page, where) => expect.poll(() => untitled(page), { message: where, timeout: 5000 }).toEqual([]);

test('todos los botones del portal de administración explican qué hacen', async ({ page, watch }) => {
  await login(page, accounts.admin);
  const nav = name => page.getByRole('navigation', { name: 'Secciones de administración' }).getByRole('button', { name }).click();
  await check(page, 'inicio');
  await expect(page.locator('#signout')).toHaveAttribute('title', 'Salir de tu cuenta');

  // Alumnos: resultados, filtro abierto y puesto, selección, ficha, vacunas y alta.
  await search(page, '');
  await check(page, 'alumnos');
  await page.locator('.at-admin-filter-trigger', { hasText: 'Carreras' }).click();
  await check(page, 'lista de carreras');
  await page.locator('.at-admin-filter-open .opcion_filtro').first().click();
  await ajaxIdle(page);
  await check(page, 'filtro puesto');
  await page.getByRole('button', { name: 'Eliminar filtros' }).click();
  await ajaxIdle(page);
  await search(page, '99999991');
  await page.locator('.check_usuario').first().check();
  await expect(page.locator('#certificado_button')).toBeVisible();
  await check(page, 'alumno seleccionado');
  await page.getByRole('button', { name: 'Editar este Usuario' }).click();
  await ajaxIdle(page);
  await expect(page.locator('#editvaccines')).toHaveAttribute('title', 'Ver y editar las vacunas de este alumno');
  await check(page, 'ficha del alumno');
  await page.locator('#editvaccines').click();
  await expect(page.locator('#editvaccines')).toHaveAttribute('title', 'Ocultar las vacunas de este alumno');
  await check(page, 'vacunas del alumno');
  await page.locator('#usuarioform').getByRole('button', { name: 'Eliminar', exact: true }).click();
  await expect(page.locator('#at-admin-delete')).toBeVisible();
  await check(page, 'confirmación');
  await page.locator('#at-admin-delete').getByRole('button', { name: 'Cancelar' }).click();
  await page.locator('#at-admin-create > button').click();

  // Catálogos: tabla, edición en la fila y alta en su diálogo.
  for (const [name, id, create] of [['Alumnos', '', 'Nuevo Alumno'], ['Docentes', 'docentetable', 'Nuevo Docente'],
    ['Universidades', 'universidadtable', 'Nueva Universidad'], ['Sedes', 'sedetable', 'Nueva Sede'],
    ['Carreras', 'carrerastable', 'Nueva Carrera'], ['Vacunas', 'vacunastable', 'Nueva Vacuna']]) {
    await nav(name);
    await ajaxIdle(page);
    if (id) {
      await expect(page.locator('#' + id)).toBeVisible();
      await check(page, name);
      await page.locator(`#${id} tbody tr`).first().getByRole('button', { name: /^Editar/ }).click();
      await ajaxIdle(page);
      await check(page, name + ' en edición');
      await page.locator('dialog[open] > button').click();
    }
    await page.locator('.at-admin-heading').getByRole('button', { name: create }).click();
    await ajaxIdle(page);
    await expect(page.getByRole('dialog', { name: create })).toBeVisible();
    await check(page, create);
    await page.locator('#at-admin-create > button').click();
  }

  // El title del orden dice lo que hará el próximo clic.
  await nav('Universidades');
  const header = page.locator('#universidadtable th').first();
  await expect(header).toHaveAttribute('title', 'Ordenar por Universidad, descendente');
  await header.click();
  await expect(header).toHaveAttribute('title', 'Ordenar por Universidad, ascendente');
});
