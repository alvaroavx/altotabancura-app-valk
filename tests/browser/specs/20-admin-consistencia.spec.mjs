import { test, expect, accounts, login, prepareAccounts, ajaxIdle, search, valkAction, sql } from './helpers.mjs';

const tag = 'VALK QA alta';
const clean = () => {
  sql(`DELETE FROM dbo.Sede WHERE Nombre='${tag}';`);
  sql(`DELETE FROM dbo.Universidad WHERE Nombre='${tag}';`);
  sql(`DELETE FROM dbo.Carrera WHERE Nombre='${tag}';`);
  sql(`DELETE FROM dbo.Vacuna WHERE Vacuna='${tag}';`);
};
test.beforeAll(() => { prepareAccounts(); clean(); });
test.afterAll(() => { clean(); prepareAccounts(); });

const nav = (page, name) => page.getByRole('navigation', { name: 'Secciones de administración' }).getByRole('button', { name, exact: true }).click();
const create = (page, name) => page.locator('.at-admin-heading').getByRole('button', { name }).click();
const payload = request => decodeURIComponent(Buffer.from(new URLSearchParams(request.postData()).get('rawdata'), 'base64').toString());

test('la contraseña del docente no se mezcla con los asteriscos', async ({ page }) => {
  await login(page, accounts.admin);
  await nav(page, 'Docentes');
  await page.locator('#docentetable_filter input').fill('docente.prueba@local.test');
  const modal = page.locator('#at-admin-create'), password = modal.locator('input[name=password]');
  const sent = [];
  // Se responde aquí para no cambiar la cuenta de prueba.
  await page.route('**/g', route => {
    if (valkAction(route.request()) !== 'CreateModifyUsuario') return route.fallback();
    sent.push(payload(route.request()));
    return route.fulfill({ status: 200, body: '' });
  });
  const open = async () => {
    await page.locator('#docentetable tbody tr').getByRole('button', { name: 'Editar este Docente' }).click();
    await ajaxIdle(page);
    await expect(password).toHaveValue('******');
  };
  const save = async () => { await modal.getByRole('button', { name: 'Guardar', exact: true }).click(); await ajaxIdle(page); await expect(modal).toBeHidden(); };

  // Pasar por el campo no es un cambio.
  await open();
  await expect(password).toHaveAttribute('type', 'password');
  await password.focus();
  await expect(password).toHaveValue('');
  await page.keyboard.press('Escape');
  await expect(modal).toBeHidden();

  await open();
  await password.click();
  await save();
  await open();
  await password.click();
  await page.keyboard.type('NuevaClave1');
  await modal.getByRole('button', { name: 'Mostrar contraseña' }).click();
  await expect(password).toHaveAttribute('type', 'text');
  await modal.getByRole('button', { name: 'Ocultar contraseña' }).click();
  await expect(password).toHaveAttribute('type', 'password');
  if (process.env.VALK_SHOTS) await page.screenshot({ path: `${process.env.VALK_SHOTS}/docente.png` });
  await save();
  expect(sent).toHaveLength(2);
  sent.forEach(body => { expect(body).toContain('CreateModifyUsuario'); expect(body).not.toContain('***'); });
  expect(sent[0]).not.toContain('NuevaClave1');
  expect(sent[1]).toContain('NuevaClave1');
});

test('crear en un catálogo exige los datos y no los pierde si falla', async ({ page, watch }) => {
  watch.expectStatus(500);
  await login(page, accounts.admin);
  for (const [section, button, action, table] of [
    ['Universidades', 'Nueva Universidad', 'CreateModifyUniversidad', 'universidadtable'], ['Sedes', 'Nueva Sede', 'CreateModifySede', 'sedetable'],
    ['Carreras', 'Nueva Carrera', 'CreateModifyCarrera', 'carrerastable'], ['Vacunas', 'Nueva Vacuna', 'CreateModifyVacuna', 'vacunastable'],
  ]) {
    await nav(page, section);
    await create(page, button);
    await ajaxIdle(page);
    const modal = page.getByRole('dialog', { name: button }), save = modal.getByRole('button', { name: 'Crear', exact: true });
    const fields = modal.locator('input:not([type=hidden]), select');
    const before = watch.count(action);
    await save.click();
    await expect(modal.getByRole('alert')).toHaveText('Completa los campos marcados.');
    await expect(fields.first()).toBeFocused();
    expect(watch.count(action)).toBe(before);

    for (const field of await fields.all()) {
      if (await field.evaluate(f => f.matches('select'))) await field.selectOption({ index: 1 });
      else await field.fill(tag);
    }
    const fail = route => valkAction(route.request()) === action ? route.fulfill({ status: 500, body: '' }) : route.fallback();
    await page.route('**/g', fail);
    await save.click();
    await expect(modal.getByRole('alert')).toHaveText('No se pudo guardar. Intenta nuevamente.');
    await expect(fields.last()).toHaveValue(tag);
    if (process.env.VALK_SHOTS && section === 'Sedes') await page.screenshot({ path: `${process.env.VALK_SHOTS}/falla.png` });
    await page.unroute('**/g', fail);

    await save.click();
    await ajaxIdle(page);
    await expect(modal).toBeHidden();
    await page.locator(`#${table}_filter input`).fill(tag);
    await expect(page.locator(`#${table} tbody tr`).filter({ hasText: tag })).toHaveCount(1);
    await expect(page.locator(`#${table}_info`)).toHaveText(new RegExp(`^Mostrando 1 ${button.split(' ')[1].toLowerCase()} `));
    // La columna de botones no se ordena; las demás sí.
    await expect(page.locator(`#${table} thead th`).last()).toHaveClass(/sorting_disabled/);
    await expect(page.locator(`#${table} thead th`).first()).toHaveClass(/sorting_asc/);
  }
});

test('títulos, botones y nombres coinciden entre vistas', async ({ page }) => {
  await login(page, accounts.admin);
  await search(page, '99999991');
  const modal = page.locator('#at-admin-create'), heading = modal.locator('.formulario > .titulo').first();
  const close = () => modal.locator('> button').click();
  await expect(page.locator('#resultstable thead')).toContainText('RUT');
  await expect(page.locator('#resultstable thead')).toContainText('Fecha de nacimiento');
  await expect(page.locator('.results_admin .info, #resultsrow .info').first()).toHaveText('Mostrando 1 registro');
  await page.locator('#resultstable').getByRole('button', { name: 'Modificar Vacunas' }).click();
  await expect(heading).toHaveText('Editar Alumno');
  await expect(page.getByRole('dialog', { name: 'Editar Alumno', exact: true })).toBeVisible();
  await ajaxIdle(page);
  await close();
  for (const [section, name] of [['Alumnos', 'Alumno'], ['Docentes', 'Docente']]) {
    await nav(page, section);
    await create(page, 'Nuevo ' + name);
    await ajaxIdle(page);
    await expect(heading).toHaveText('Nuevo ' + name);
    await expect(modal.getByRole('button', { name: 'Crear', exact: true })).toBeVisible();
    await close();
  }
  await expect(page.locator('#docentetable thead')).toContainText('Usuario');
  await expect(page.locator('#docentetable thead')).not.toContainText('Username');
  await page.locator('#docentetable tbody tr').first().getByRole('button', { name: 'Editar este Docente' }).click();
  await expect(heading).toHaveText('Editar Docente');
  await expect(modal.getByRole('button', { name: 'Guardar', exact: true })).toBeVisible();
});
