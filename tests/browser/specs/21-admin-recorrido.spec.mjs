import { test, expect, accounts, login, prepareAccounts, ajaxIdle, search } from './helpers.mjs';

test.beforeAll(() => prepareAccounts());
test.use({ viewport: { width: 1366, height: 768 } });

const opener = page => page.getByRole('button', { name: 'Cómo usar el portal' });
const tour = page => page.locator('#at-admin-tour');
const step = async (page, number) => {
  await expect(tour(page).locator('.at-admin-tour-step')).toHaveText(new RegExp(`^Paso ${number} de `));
  await ajaxIdle(page);
};
const next = page => tour(page).locator('[data-tour=next]').click();
const readOnly = watch => expect(watch.actions.filter(a => /^(CreateModify|Remove|UserVaccine|DetachVaccine|Generar)/.test(a))).toEqual([]);

for (const [width, height] of [[1366, 768], [1024, 700]]) test(`recorre todas las secciones a ${width} px, destaca algo en cada paso y no guarda nada`, async ({ page, watch }) => {
  await page.setViewportSize({ width, height });
  await login(page, accounts.admin);
  await opener(page).click();
  await step(page, 1);
  const total = Number((await tour(page).locator('.at-admin-tour-step').textContent()).split(' de ')[1]);
  const views = new Set();
  for (let number = 1; number <= total; number++) {
    await step(page, number);
    await page.waitForTimeout(300); // Fin de la transición del recuadro.
    if (process.env.VALK_SHOTS) await page.screenshot({ path: `${process.env.VALK_SHOTS}/${width}-${String(number).padStart(2, '0')}.png` });
    const state = await page.evaluate(() => {
      const box = element => { const b = element.getBoundingClientRect(); return { l: b.left, t: b.top, r: b.right, b: b.bottom }; };
      const card = box(document.querySelector('.at-admin-tour-card')), hole = document.querySelector('.at-admin-tour-hole');
      const area = hole.getClientRects().length ? box(hole) : null;
      return { view: document.querySelector('.at-admin').dataset.adminView, area,
        inside: card.l >= 0 && card.t >= 0 && card.r <= innerWidth && card.b <= innerHeight,
        overlap: Boolean(area) && card.l < area.r && card.r > area.l && card.t < area.b && card.b > area.t };
    });
    views.add(state.view);
    expect.soft(state.inside, `paso ${number}: tarjeta dentro de la pantalla`).toBe(true);
    expect.soft(Boolean(state.area), `paso ${number}: destaca un elemento`).toBe(number > 1);
    expect.soft(state.overlap, `paso ${number}: la tarjeta no tapa lo destacado`).toBe(false);
    await expect(tour(page).locator('[data-tour=next]')).toBeFocused();
    if (number < total) await next(page);
  }
  expect([...views]).toEqual(['alumnos', 'docentes', 'universidades', 'sedes', 'carreras', 'vacunas']);
  await expect(tour(page).locator('[data-tour=next]')).toHaveText('Terminar');
  await next(page);
  await expect(tour(page)).toHaveCount(0);
  await expect(page.locator('#at-admin-title')).toHaveText('Alumnos');
  await expect(opener(page)).toBeFocused();
  readOnly(watch);
});

test('se puede retroceder, saltar en cualquier paso y volver a donde se estaba', async ({ page, watch }) => {
  await login(page, accounts.admin);
  await search(page, '99999991');
  await page.locator('#at-admin-menu-toggle').click();
  await opener(page).click();
  await step(page, 1);
  await expect(page.locator('.at-admin')).toHaveAttribute('data-menu-open', 'true');
  for (let number = 1; number < 14; number++) { await page.keyboard.press('ArrowRight'); await step(page, number + 1); }
  await expect(page.locator('#at-admin-title')).toHaveText('Docentes');
  // Atrás: la ficha se vuelve a abrir en Vacunas y luego en Datos.
  await tour(page).getByRole('button', { name: 'Anterior' }).click();
  await step(page, 13);
  await expect(page.locator('#at-admin-tab-vacunas')).toHaveAttribute('aria-selected', 'true');
  await page.keyboard.press('ArrowLeft');
  await step(page, 12);
  await expect(page.locator('#at-admin-tab-datos')).toHaveAttribute('aria-selected', 'true');
  await page.keyboard.press('ArrowLeft');
  await step(page, 11);
  await expect(page.locator('#at-admin-create')).toBeHidden();
  await page.keyboard.press('ArrowLeft');
  await step(page, 10);
  await expect(page.locator('.check_usuario:checked')).toHaveCount(1);

  await tour(page).getByRole('button', { name: 'Saltar tutorial' }).click();
  await expect(tour(page)).toHaveCount(0);
  await expect(page.locator('.check_usuario:checked')).toHaveCount(0);
  await expect(page.locator('.at-admin')).toHaveAttribute('data-menu-open', 'false');
  await expect(page.locator('#resultstable tbody tr')).toHaveCount(1);

  // Escape con un formulario abierto cierra ambos y no pregunta nada; se puede repetir.
  await opener(page).click();
  for (let number = 1; number < 5; number++) { await step(page, number); await next(page); }
  await step(page, 5);
  await expect(page.locator('#at-admin-create')).toBeVisible();
  await page.keyboard.press('Escape');
  await expect(page.locator('dialog[open]')).toHaveCount(0);

  // Al salir mientras carga un paso no queda nada abierto.
  await expect(opener(page)).toBeFocused();
  await opener(page).click();
  for (let number = 1; number < 5; number++) { await step(page, number); if (number < 4) await next(page); }
  await page.evaluate(() => {
    document.querySelector('#at-admin-tour [data-tour=next]').click();
    document.querySelector('.at-admin-tour-skip').click();
  });
  await expect(opener(page)).toBeFocused();
  await expect(page.locator('dialog[open]')).toHaveCount(0);

  // Desde otra sección vuelve a esa sección.
  await page.locator('.at-admin-nav [data-admin-view=sedes]').click();
  await ajaxIdle(page);
  await opener(page).click();
  for (let number = 1; number < 5; number++) { await step(page, number); await next(page); }
  await step(page, 5);
  await page.keyboard.press('Escape');
  await expect(page.locator('#at-admin-title')).toHaveText('Sedes');
  await expect(page.locator('#sedetable')).toBeVisible();
  readOnly(watch);
});

test('solo existe en el portal de administración y en escritorio', async ({ page }) => {
  await login(page, accounts.admin);
  await opener(page).click();
  await step(page, 1);
  await page.setViewportSize({ width: 800, height: 768 });
  await expect(tour(page)).toHaveCount(0);
  await expect(page.locator('#at-admin-tour-start')).toBeHidden();
  await page.setViewportSize({ width: 390, height: 844 });
  await expect(page.locator('#at-admin-tour-start')).toBeHidden();
  await page.context().clearCookies();
  await login(page, accounts.teacher);
  await expect(page.locator('#at-admin-tour-start')).toHaveCount(0);
});

test('la ayuda queda al pie del menú, sin chocar con Volver arriba', async ({ page }) => {
  await login(page, accounts.admin);
  const bottom = () => opener(page).evaluate(button => innerHeight - button.getBoundingClientRect().bottom);
  for (const open of ['true', 'false']) {
    await expect(page.locator('.at-admin')).toHaveAttribute('data-menu-open', open);
    expect(await bottom()).toBeCloseTo(16, 0);
    if (process.env.VALK_SHOTS) await page.screenshot({ path: `${process.env.VALK_SHOTS}/pie-${open}.png` });
    if (open === 'true') await page.locator('#at-admin-menu-toggle').click();
  }
  await search(page, '');
  await page.locator('.pagesize').selectOption('20');
  await ajaxIdle(page);
  // Al bajar, incluso hasta el pie de página, sigue en su sitio y "Volver arriba" va encima.
  for (const open of ['false', 'true']) {
    await expect(page.locator('.at-admin')).toHaveAttribute('data-menu-open', open);
    for (const y of [20, 300, 5000]) {
      await page.evaluate(top => scrollTo({ top, behavior: 'instant' }), y);
      await expect(page.locator('#at-back-to-top')).toBeVisible();
      expect(await bottom()).toBeCloseTo(16, 0);
      const [up, help] = [await page.locator('#at-back-to-top').boundingBox(), await page.locator('.at-admin-help').boundingBox()];
      expect(up.y + up.height).toBeLessThanOrEqual(help.y);
      if (process.env.VALK_SHOTS) await page.screenshot({ path: `${process.env.VALK_SHOTS}/baja-${open}-${y}.png` });
    }
    if (open === 'false') await page.evaluate(() => document.querySelector('#at-admin-menu-toggle').click());
  }
  // Justo sobre el alto mínimo y en una ventana más baja, no tapa las opciones del menú.
  for (const height of [560, 360]) {
    await page.setViewportSize({ width: 1366, height });
    await page.evaluate(() => scrollTo({ top: 0, behavior: 'instant' }));
    expect(await page.evaluate(() => document.querySelector('.at-admin-help').getBoundingClientRect().top
      >= document.querySelector('[data-admin-view=vacunas]').getBoundingClientRect().bottom), `alto ${height}`).toBe(true);
  }
});
