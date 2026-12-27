import { test, expect, accounts, login, prepareAccounts, ajaxIdle, search } from './helpers.mjs';

test.beforeAll(() => prepareAccounts());

const section = (page, name) => page.getByRole('navigation', { name: 'Secciones de administración' }).getByRole('button', { name, exact: true });

test('B-02 cada sección muestra solo su panel sin recargar la administración', async ({ page, watch }) => {
  await login(page, accounts.admin);
  const before = watch.count('LoadAdmin');
  for (const [name, id] of [['Docentes', 'docentesrow'], ['Universidades', 'universidadesrow'], ['Sedes', 'sedesrow'], ['Carreras', 'carrerasrow'], ['Vacunas', 'vacunasrow']]) {
    await section(page, name).click();
    await expect(page.locator('#at-admin-title')).toHaveText(name);
    await expect(page.locator('.admincol:visible')).toHaveCount(1);
    await expect(page.locator('#' + id)).toBeVisible();
  }
  await ajaxIdle(page);
  expect(watch.count('LoadAdmin')).toBe(before);
});

test('B-02 Docentes muestra la tabla y solo "Nuevo Docente" abre el alta', async ({ page, watch }) => {
  await login(page, accounts.admin);
  await section(page, 'Docentes').click();
  await ajaxIdle(page);
  await expect(page.locator('#docentetable')).toBeVisible();
  expect(watch.count('LoadDocenteForm')).toBe(0);
  await page.getByRole('button', { name: 'Nuevo Docente', exact: true }).click();
  await expect(page.locator('#docenteform')).toHaveClass(/open/);
});

test('B-02 una sección elegida desde resultados carga el panel sin abrir el alta', async ({ page, watch }) => {
  await login(page, accounts.admin);
  await search(page, '99999991');
  await section(page, 'Vacunas').click();
  await expect(page.locator('#vacunastable')).toBeVisible();
  await ajaxIdle(page);
  await expect(page.locator('#at-admin-title')).toHaveText('Vacunas');
  expect(watch.count('LoadVacunaForm')).toBe(0);
  await section(page, 'Alumnos').click();
  await expect(page.locator('#alumno')).toHaveValue('99999991');
});

test('B-03 "Eliminar filtros" del administrador vuelve a buscar', async ({ page, watch }) => {
  await login(page, accounts.admin);
  await search(page, '99999991');
  const before = watch.count('LoadResultadosPaginado');
  await page.locator('#sidebar [onclick="$.CleanFilters();"]').click();
  await ajaxIdle(page);
  expect(watch.count('LoadResultadosPaginado')).toBe(before + 1);
  await expect(page.locator('#alumno')).toHaveValue('');
});

test('B-03 "Eliminar filtros" no cierra una ficha abierta ni borra sus fechas', async ({ page, watch }) => {
  await login(page, accounts.admin);
  await search(page, '99999991');
  await page.locator('#resultstable [onclick^="$.LoadUsuario("]').first().click();
  await expect(page.locator('#usuarioform')).toHaveClass(/open/);
  await ajaxIdle(page);
  await page.getByRole('tab', { name: /^Vacunas/ }).click();
  const birth = page.locator('#vacunasformulario input[type=date][name=fecha]').first();
  await expect(birth).toBeVisible();
  const birthValue = await birth.inputValue();
  expect(birthValue).not.toBe('');
  const before = watch.count('LoadResultadosPaginado');
  // La ficha es un modal: el botón queda detrás y solo se alcanza desde código.
  await page.locator('#sidebar [onclick="$.CleanFilters();"]').evaluate(el => el.click());
  await ajaxIdle(page);
  await expect(page.locator('#usuarioform')).toHaveClass(/open/);
  await expect(birth).toHaveValue(birthValue);
  expect(watch.count('LoadResultadosPaginado')).toBe(before);
});

test('B-03 "Eliminar filtros" del docente espera a Buscar', async ({ page, watch }) => {
  await login(page, accounts.teacher);
  await search(page, '99999991');
  const before = watch.count('LoadResultadosPaginado');
  await page.locator('#contenido_filtros summary').click();
  await page.getByRole('button', { name: 'Eliminar filtros' }).click();
  await ajaxIdle(page);
  await expect(page.locator('#alumno')).toHaveValue('');
  expect(watch.count('LoadResultadosPaginado')).toBe(before);
  await expect(page.locator('#resultstable')).toBeVisible();
});

test('B-09 cambiar el tamaño de página pide y muestra hasta 20 filas', async ({ page, watch }) => {
  await login(page, accounts.admin);
  await search(page, '');
  await page.locator('.pagesize').selectOption('20');
  await ajaxIdle(page);
  const rows = await page.locator('#resultstable tbody tr[data-idusuario]').count();
  expect(rows).toBeGreaterThan(10);
  expect(rows).toBeLessThanOrEqual(20);
  await expect(page.locator('.pagesize')).toHaveValue('20');
});
