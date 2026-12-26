import { test, expect, accounts, login, prepareAccounts, ajaxIdle, search } from './helpers.mjs';

test.beforeAll(() => prepareAccounts());

test('"Volver arriba" no tapa el contenido en escritorio y es un icono en tableta y móvil', async ({ page, watch }) => {
  await login(page, accounts.admin);
  await search(page, '');
  await page.locator('.pagesize').selectOption('20');
  await ajaxIdle(page);
  const up = page.getByRole('button', { name: 'Volver arriba' });
  const menu = page.locator('.at-admin-sidebar');
  const shot = async name => {
    if (!process.env.VALK_SHOTS) return;
    await page.addStyleTag({ content: '#resultsrow tbody td:not(:last-child){color:transparent!important}' });
    await page.screenshot({ path: `${process.env.VALK_SHOTS}/arriba-${name}.png` });
  };
  const bottom = () => page.evaluate(() => window.scrollTo(0, document.body.scrollHeight));
  const inside = async () => {
    const [b, m] = [await up.boundingBox(), await menu.boundingBox()];
    expect(b.x).toBeGreaterThanOrEqual(m.x);
    expect(b.x + b.width).toBeLessThanOrEqual(m.x + m.width);
    return b;
  };

  await page.mouse.move(700, 500);
  await page.mouse.wheel(0, 500);
  await expect(up).toBeVisible();
  expect((await inside()).width).toBe(200);
  await shot('abierto');
  await page.evaluate(() => document.querySelector('#at-admin-menu-toggle').click());
  await expect.poll(async () => (await up.boundingBox()).width).toBe(36);
  await inside();
  await shot('cerrado');
  await bottom();
  await inside();
  await shot('final');
  await up.click();
  await expect.poll(() => page.evaluate(() => scrollY)).toBe(0);
  await expect(up).toBeHidden();

  for (const width of [768, 390]) {
    await page.setViewportSize({ width, height: 800 });
    await page.evaluate(() => window.scrollTo(0, 600));
    await expect(up).toBeVisible();
    const box = await up.boundingBox();
    expect(box.width).toBe(44);
    expect(box.x + box.width).toBeLessThanOrEqual(width);
    await shot(String(width));
    // Al final de la página el paginador queda libre.
    await bottom();
    const pager = await page.locator('#paginacion').boundingBox();
    expect(pager.y + pager.height).toBeLessThanOrEqual((await up.boundingBox()).y);
  }
});
