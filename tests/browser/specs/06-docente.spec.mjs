import { test, expect, accounts, login, ajaxIdle, search, valkAction } from './helpers.mjs';

test('docente aplica filtros una vez, selecciona su página y respeta el alcance de su universidad', async ({ page, watch }) => {
  await login(page, accounts.teacher);
  const panel = page.locator('.at-teacher');
  await panel.locator('#contenido_filtros summary').click();
  await panel.locator('[name=fechavacunadesde]').fill('2000-01-01');
  await panel.locator('#alumno').fill('99999991');
  expect(watch.count('LoadResultadosPaginado')).toBe(0);
  await panel.getByRole('button', { name: 'Buscar', exact: true }).click();
  await expect(panel.locator('#resultstable tbody tr')).toHaveCount(1);
  await ajaxIdle(page);
  expect(watch.count('LoadResultadosPaginado')).toBe(1);
  expect(watch.count('LoadPaginacion')).toBe(1);
  expect(watch.count('LoadTopbar')).toBe(0);
  await panel.getByRole('checkbox', { name: 'Seleccionar esta página' }).check();
  await expect(panel.locator('#at-teacher-count')).toHaveText('1 seleccionado');
  await expect(panel.getByRole('button', { name: 'Descargar certificado', exact: true })).toBeVisible();
  await expect(panel.locator('#certificado_masivo_button')).toBeHidden();
  await panel.locator('#alumno').fill('99999995'); // Registro de la segunda universidad ficticia.
  await panel.getByRole('button', { name: 'Buscar', exact: true }).click();
  await expect(panel.getByRole('status').filter({ hasText: 'No se encontraron alumnos' })).toBeVisible();
  await expect(panel.locator('#topbar')).toBeHidden();
});

test('docente libera la carga cuando falla una búsqueda y puede reintentar', async ({ page, watch }) => {
  await login(page, accounts.teacher);
  // Simula un fallo del transporte sin afectar al servidor del laboratorio.
  await page.evaluate(() => {
    const original = $.ajax;
    window.__restoreDocenteAjax = () => { $.ajax = original; };
    $.ajax = function () {
      const pending = $.Deferred();
      window.__failDocenteAjax = () => pending.reject({ status: 503 });
      return pending.promise();
    };
  });
  await page.locator('#alumno').fill('99999991');
  await page.getByRole('button', { name: 'Buscar', exact: true }).click();
  await expect(page.locator('#at-teacher-status')).toHaveText('Buscando alumnos…');
  await expect(page.locator('#resultsrow')).toHaveAttribute('aria-busy', 'true');
  await page.evaluate(() => { window.__failDocenteAjax(); });
  await expect(page.locator('#at-teacher-status')).toHaveText('No se pudieron cargar los alumnos. Intenta nuevamente.');
  await expect(page.locator('#resultsrow')).not.toHaveAttribute('aria-busy');
  expect(watch.count('LoadPaginacion')).toBe(0);
  await page.evaluate(() => window.__restoreDocenteAjax());
  await search(page, '99999991');
  await expect(page.locator('#at-teacher-status')).toHaveText('1 alumno en esta página.');
});

test('paginación conserva la búsqueda aplicada y reinicia la selección', async ({ page, watch }) => {
  await login(page, accounts.teacher);
  // Sobre los fixtures existentes, simula un total de dos páginas para ejercitar la navegación.
  await page.route('**/g', async route => {
    if (valkAction(route.request()) !== 'LoadPaginacion') return route.continue();
    await route.fulfill({contentType: 'text/html', body:
      '<nav class="paginas"><button type="button" data-teacher-page="2">Siguiente</button></nav>'});
  });
  await search(page, '99999991');
  await page.locator('#todos').check();
  await page.locator('#alumno').fill('99999995');
  const [request] = await Promise.all([
    page.waitForRequest(candidate => valkAction(candidate) === 'LoadResultadosPaginado'),
    page.getByRole('button', { name: 'Siguiente' }).click()
  ]);
  const raw = new URLSearchParams(request.postData()).get('rawdata');
  const payload = decodeURIComponent(Buffer.from(raw, 'base64').toString('latin1'));
  expect(payload).toContain('99999991');
  expect(payload).not.toContain('99999995');
  await ajaxIdle(page);
  await expect(page.locator('#filtros_data [data-tipo=numeropagina]')).toHaveAttribute('data-valor', '2');
  await expect(page.locator('#at-teacher-status')).toBeFocused();
  await expect(page.locator('#topbar')).toBeHidden(); // La segunda página real de ese fixture está vacía.
  expect(watch.count('LoadResultadosPaginado')).toBe(2);
  expect(watch.count('LoadPaginacion')).toBe(2);
});

test('formato tabla se habilita desde seis selecciones de la página', async ({ page }) => {
  await login(page, accounts.teacher);
  await search(page, '99999991');
  // Filas sintéticas añadidas solo al DOM para comprobar el umbral visual.
  await page.locator('#resultstable tbody').evaluate(tbody => {
    const template = tbody.firstElementChild;
    for (let i = 1; i < 6; i++) tbody.appendChild(template.cloneNode(true));
  });
  await page.locator('#todos').check();
  await expect(page.locator('#at-teacher-count')).toHaveText('6 seleccionados');
  await expect(page.locator('#certificado_masivo_button')).toBeVisible();
  await page.locator('.check_usuario').last().uncheck();
  await expect(page.locator('#at-teacher-count')).toHaveText('5 seleccionados');
  await expect(page.locator('#certificado_masivo_button')).toBeHidden();
  expect(await page.locator('#todos').evaluate(element => element.indeterminate)).toBe(true);
});
