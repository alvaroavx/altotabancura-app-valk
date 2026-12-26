import { test, expect, accounts, login, prepareAccounts, ajaxIdle, search } from './helpers.mjs';

test.beforeAll(() => prepareAccounts());

const tables = { Docentes: 'docentetable', Universidades: 'universidadtable', Sedes: 'sedetable', Carreras: 'carrerastable', Vacunas: 'vacunastable' };
// Una sola fila: todos los controles visibles comparten el centro vertical y caben en pantalla.
const row = locator => locator.evaluateAll(elements => {
  const boxes = elements.map(e => e.getBoundingClientRect()).filter(b => b.width);
  const middles = boxes.map(b => b.top + b.height / 2);
  return { spread: Math.max(...middles) - Math.min(...middles), left: Math.min(...boxes.map(b => b.left)), right: Math.max(...boxes.map(b => b.right)) };
});
async function shot(page, name, target) {
  if (!process.env.VALK_SHOTS) return;
  await page.addStyleTag({ content: '#resultsrow tbody td:not(:last-child){color:transparent!important}' });
  await target.scrollIntoViewIfNeeded();
  await page.screenshot({ path: `${process.env.VALK_SHOTS}/pag-${name}.png` });
}

for (const [device, viewport] of [['escritorio', { width: 1280, height: 800 }], ['tableta', { width: 768, height: 900 }], ['móvil', { width: 390, height: 800 }]]) {
  test(`paginador en una fila con "Ir a" en ${device}`, async ({ page, watch }) => {
    await page.setViewportSize(viewport);
    await login(page, accounts.admin);
    await search(page, '');
    const last = Number(await page.locator('#paginacion .irpagina').getAttribute('max'));
    for (const target of [1, Math.round(last / 2), last]) {
      if (target !== 1) {
        await page.locator('#paginacion .irpagina').fill(String(target));
        await page.locator('#paginacion .irpagina').press('Enter');
        await ajaxIdle(page);
      }
      await expect(page.locator('.pagina.activa')).toHaveText(String(target));
      const box = await row(page.locator('#paginacion .paginas > *, #paginacion .irpagina'));
      expect(box.spread).toBeLessThan(2);
      expect(box.left).toBeGreaterThanOrEqual(0);
      expect(box.right).toBeLessThanOrEqual(viewport.width);
      if (target !== 1 && target !== last) await shot(page, `${device}-alumnos`, page.locator('#paginacion'));
    }

    let jumps = 0;
    for (const [name, id] of Object.entries(tables)) {
      await page.getByRole('navigation', { name: 'Secciones de administración' }).getByRole('button', { name }).click();
      await ajaxIdle(page);
      const wrapper = page.locator(`#${id}_wrapper`);
      await expect(wrapper).toBeVisible();
      const info = () => page.evaluate(i => $('#' + i).DataTable().page.info(), id);
      const jump = wrapper.locator('.irpagina');
      const { pages } = await info();
      // DataTables muestra todos los números hasta siete páginas.
      await expect(jump).toHaveCount(pages > 7 ? 1 : 0);
      const pager = await row(wrapper.locator('.paginate_button'));
      expect(pager.right, name).toBeLessThanOrEqual(viewport.width);
      if (pages <= 7) continue;
      jumps++;
      const middle = Math.round(pages / 2);
      for (const [value, expected] of [[middle, middle], [pages + 50, pages], [0, 1], [middle, middle]]) {
        await jump.fill(String(value));
        await jump.press('Enter');
        expect((await info()).page + 1).toBe(expected);
        await expect(jump).toHaveValue(String(expected));
        await expect(wrapper.locator('.paginate_button.current')).toHaveText(String(expected));
        const box = await row(wrapper.locator('.paginate_button, .irpagina'));
        expect(box.spread, name).toBeLessThan(2);
        expect(box.right, name).toBeLessThanOrEqual(viewport.width);
      }
      // Los botones de siempre actualizan el campo.
      await wrapper.locator('.paginate_button.next').click();
      await expect(jump).toHaveValue(String(middle + 1));
      await shot(page, `${device}-${id}`, jump);
      // Al filtrar y quedar pocas páginas, el control se retira.
      await wrapper.locator('.dataTables_filter input').fill('zzzzzz');
      await expect(jump).toHaveCount(0);
    }
    expect(jumps).toBeGreaterThan(0);
  });
}
