const params = new URLSearchParams(location.search);
const requested = params.get('vista');
const profile = ['acceso', 'alumno', 'docente', 'admin'].includes(requested) ? requested : 'acceso';
const root = document.querySelector('main');
const panel = profile === 'docente' || profile === 'admin' ? 'operacion' : profile;
root.append(document.getElementById(panel).content.cloneNode(true));
document.body.dataset.profile = profile;
document.querySelector('[data-view="' + profile + '"]').setAttribute('aria-current', 'page');
document.querySelector('#contexto').textContent = {
  acceso: 'Plataforma de certificados', alumno: 'Portal de alumnos',
  docente: 'Portal docente', admin: 'Administración'
}[profile];

document.querySelector('[data-signout]').hidden = profile === 'acceso';

const people = [
  ['Camila Ejemplo Soto', '99.999.991-3', 'Enfermería'],
  ['Mateo Ejemplo Díaz', '99.999.992-1', 'Enfermería'],
  ['Isabel Ejemplo Muñoz', '99.999.993-K', 'Kinesiología'],
  ['Bruno Ejemplo Ramos', '99.999.994-8', 'Enfermería'],
  ['Laura Ejemplo Vega', '99.999.995-6', 'Kinesiología'],
  ['Daniel Ejemplo Lara', '99.999.996-4', 'Enfermería'],
  ['Lucía Ejemplo Mora', '99.999.997-2', 'Kinesiología'],
  ['Felipe Ejemplo Reyes', '99.999.998-0', 'Enfermería'],
  ['Irene Ejemplo Fuentes', 'FIC-009', 'Enfermería'],
  ['Martín Ejemplo Peña', 'FIC-010', 'Kinesiología'],
  ['Sara Ejemplo Ruiz', 'FIC-011', 'Enfermería'],
  ['Diego Ejemplo Vera', 'FIC-012', 'Kinesiología']
];
const editor = document.querySelector('#editor');
const confirmation = document.querySelector('#confirmar');
const search = root.querySelector('[data-search]');
const rows = root.querySelector('[data-rows]');
let filtered = people;
let page = 0;
let pageSize = 10;
const count = () => rows.querySelectorAll('input:checked').length;

function selection() {
  const selected = count();
  const master = root.querySelector('[data-select-page]');
  const available = rows.querySelectorAll('input').length;
  master.checked = selected > 0 && selected === available;
  master.indeterminate = selected > 0 && selected < available;
  master.disabled = available === 0;
  root.querySelector('[data-selection]').textContent = selected + ' seleccionados';
  root.querySelector('[data-context-actions]').hidden = selected === 0;
  root.querySelector('#minimo').hidden = selected === 0 || selected >= 6;
  root.querySelector('[data-bulk]').disabled = selected === 0;
  root.querySelector('[data-format]').disabled = selected < 6;
}

function renderRows() {
  const pages = Math.max(1, Math.ceil(filtered.length / pageSize));
  root.querySelector('[data-count]').textContent = filtered.length + ' resultados';
  root.querySelector('[data-page-label]').textContent = 'Página ' + (page + 1) + ' de ' + pages;
  root.querySelector('[data-page="-1"]').disabled = page === 0;
  root.querySelector('[data-page="1"]').disabled = page + 1 >= pages;
  const current = filtered.slice(page * pageSize, (page + 1) * pageSize);
  rows.innerHTML = current.length ? '<table class="people" role="table"><caption class="sr">Alumnos encontrados</caption><thead role="rowgroup"><tr role="row"><th scope="col" role="columnheader">Selección</th><th scope="col" role="columnheader">Alumno</th><th scope="col" role="columnheader">RUT</th><th scope="col" role="columnheader">Carrera</th><th scope="col" role="columnheader">Acciones</th></tr></thead><tbody role="rowgroup">' + current.map(([name, rut, career]) => {
    const edit = profile === 'admin' ? '<button class="button secondary" type="button" data-edit="Consultar vacunas">Vacunas</button><button class="button secondary" type="button" data-edit="Editar alumno" data-name="' + name + '">Editar</button>' : '';
    return '<tr role="row"><td role="cell"><label class="row-check"><input type="checkbox"><span class="sr">Seleccionar a ' + name + '</span></label></td><td role="cell" data-label="Alumno"><strong>' + name + '</strong></td><td role="cell" data-label="RUT">' + rut + '</td><td role="cell" data-label="Carrera">' + career + '</td><td role="cell"><details><summary>Ficha</summary><dl><dt>Fecha de nacimiento</dt><dd>14/03/2002</dd><dt>Sede</dt><dd>Sede Central</dd>' + (profile === 'admin' ? '<dt>Universidad</dt><dd>Universidad de Ejemplo</dd><dt>Vacunas</dt><dd>2 registros</dd>' : '') + '</dl></details><div class="actions"><button class="button secondary" type="button" data-download aria-label="Descargar certificado de ' + name + '">Descargar</button>' + edit + '</div></td></tr>';
  }).join('') + '</tbody></table>' : '<p>No se encontraron alumnos con los filtros aplicados.</p>';
  selection();
}

function message(element, text) {
  element.hidden = false;
  element.textContent = text;
}

if (search) {
  root.querySelector('[data-scope]').textContent = profile === 'docente' ? 'Universidad de Ejemplo · Consulta docente' : 'Gestión de alumnos';
  if (profile === 'admin') root.querySelectorAll('[data-admin]').forEach(element => { element.hidden = false; });
  search.addEventListener('submit', event => {
    event.preventDefault();
    const values = new FormData(search);
    const query = values.get('alumno').trim().toLocaleLowerCase('es');
    const career = values.get('carrera');
    filtered = people.filter(person => {
      const matches = person.slice(0, 2).join(' ').toLocaleLowerCase('es').includes(query);
      return matches && (!career || career === person[2]);
    });
    page = 0;
    renderRows();
    message(root.querySelector('[data-panel=alumnos] [data-status]'), filtered.length + ' resultados para la búsqueda de ejemplo.');
  });
  root.querySelector('[data-page-size]').addEventListener('change', event => {
    pageSize = Number(event.target.value);
    page = 0;
    renderRows();
  });
  rows.addEventListener('change', selection);
  root.querySelector('[data-select-page]').addEventListener('change', event => {
    rows.querySelectorAll('input').forEach(input => { input.checked = event.target.checked; });
    selection();
  });
  renderRows();
}

function previewRequest(button, status, pending, outcome, failed = false) {
  const label = button.textContent;
  button.disabled = true;
  button.textContent = pending;
  status.classList.remove('error');
  message(status, pending);
  setTimeout(() => {
    button.textContent = label;
    button.disabled = false;
    status.classList.toggle('error', failed);
    message(status, outcome);
  }, 450);
}

root.addEventListener('submit', event => {
  if (!event.target.matches('[data-login]')) return;
  event.preventDefault();
  const form = event.target;
  const status = form.querySelector('[data-status]');
  status.id = 'login-estado';
  status.setAttribute('aria-live', 'polite');
  previewRequest(form.querySelector('button'), status, 'Ingresando…',
    'No se pudieron verificar tus datos. Revisa el usuario y la contraseña e inténtalo nuevamente.', true);
  form.querySelectorAll('input').forEach(input => {
    input.setAttribute('aria-describedby', input.getAttribute('aria-describedby').split(' ')[0] + ' login-estado');
  });
});
root.addEventListener('click', event => {
  const button = event.target.closest('button');
  if (!button) return;
  if (button.matches('[data-download]')) {
    const failed = params.get('estado') === 'error';
    previewRequest(button, button.closest('section').querySelector('[data-status]'),
      'Preparando certificado…', failed ? 'No se pudo preparar el certificado. Intenta de nuevo.' : 'Descarga iniciada.', failed);
  }
  if (button.matches('[data-page]')) {
    page += Number(button.dataset.page);
    renderRows();
  }
  if (button.matches('[data-section]')) {
    root.querySelectorAll('[data-section]').forEach(item => {
      if (item === button) item.setAttribute('aria-current', 'page');
      else item.removeAttribute('aria-current');
    });
    root.querySelectorAll('[data-panel]').forEach(item => { item.hidden = item.dataset.panel !== button.dataset.section; });
  }
  if (button.matches('[data-edit]')) {
    const title = button.dataset.edit;
    editor.querySelector('h2').textContent = title;
    const fields = title.endsWith('alumno') ? ['Nombres','Apellidos','RUT','Universidad','Sede','Carrera'] :
      title.endsWith('docente') ? ['Nombres','Apellidos','Usuario','Contraseña','Universidad'] :
      title === 'Consultar vacunas' ? ['Vacuna', 'Dosis', 'Fecha', 'Lote', 'Observaciones'] : ['Nombre'];
    editor.querySelector('[data-editor-fields]').replaceChildren(...fields.map(text => {
      const label = document.createElement('label');
      const input = document.createElement('input');
      label.className = 'dialog-field';
      label.append(text, input);
      if (text === 'Contraseña') input.type = 'password';
      if (text === 'Nombres' && button.dataset.name) input.value = button.dataset.name.split(' ')[0];
      return label;
    }));
    editor.querySelector('[data-delete]').hidden = !title.startsWith('Editar');
    editor.showModal();
  }
});
editor.querySelector('[data-delete]').addEventListener('click', () => confirmation.showModal());
confirmation.addEventListener('close', () => {
  if (confirmation.returnValue === 'eliminar') editor.close();
  confirmation.returnValue = '';
});
