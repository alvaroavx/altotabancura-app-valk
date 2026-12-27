(function ($) {
    "use strict";

    const viewNames = {
        alumnos: "Alumnos", docentes: "Docentes", universidades: "Universidades",
        sedes: "Sedes", carreras: "Carreras", vacunas: "Vacunas"
    };
    const panelViews = {
        resultstable: "alumnos", usuarioform: "alumnos", docenteform: "docentes",
        universidadform: "universidades", sedeform: "sedes", carreraform: "carreras", vacunaform: "vacunas"
    };
    const fieldNames = {
        alumno: "Nombre, apellido o RUT", nombres: "Nombres", apellidos: "Apellidos",
        rut: "RUT", fechanacimiento: "Fecha de nacimiento", username: "Usuario",
        password: "Contraseña", nombre: "Nombre", carrera: "Carrera", sede: "Sede",
        institucion: "Institución", universidad: "Universidad", vacuna: "Vacuna",
        numero: "Dosis", fecha: "Fecha de vacunación", folio: "Lote", codigo: "Código",
        valencia: "Valencia", select: "Registros por página"
    };
    const removal = /^\$\.(DeleteUsuario|DeleteDocente|DeleteUniversidad|DeleteSede|DeleteCarrera|DeleteVacuna|RemoveVaccine)\(/;
    const writes = /^(CreateModify(?:Usuario|Universidad|Sede|Carrera|Vacuna)|Remove(?:Usuario|Universidad|Sede|Carrera|Vacuna)|UserVaccine|DetachVaccine)$/;
    const reads = /^Load(?:Admin|Sidebar|Topbar|Resultados|ResultadosPaginado|Paginacion|(?:Docente|Universidad|Sede|Carrera|Vacuna)(?:Admin|Form)|AlumnoForm|Usuario|Docente)$/;
    const forms = {
        LoadAlumnoForm: "#usuarioform", LoadUsuario: "#usuarioform",
        LoadDocenteForm: "#docenteform", LoadDocente: "#docenteform",
        LoadUniversidadForm: "#universidadform", LoadSedeForm: "#sedeform",
        LoadCarreraForm: "#carreraform", LoadVacunaForm: "#vacunaform"
    };

    // Las tablas usan los mismos nombres que los formularios.
    const headerNames = { "Username": "Usuario", "Rut": "RUT", "Fecha Nacimiento": "Fecha de nacimiento" };
    const singular = {
        registros: "registro", docentes: "docente", universidades: "universidad",
        sedes: "sede", carreras: "carrera", vacunas: "vacuna"
    };

    const actionName = $.AltoTabancuraAccion;

    // Qué hace cada botón, para el title que se ve al pasar el mouse. Los que ya lo explican
    // desde el servidor ("Editar esta Sede", "Modificar Vacunas") se conservan.
    const subjects = {
        Alumno: "alumno", Usuario: "alumno", Docente: "docente", Universidad: "universidad",
        Sede: "sede", Carrera: "carrera", Vacuna: "vacuna"
    };
    const feminine = /^(universidad|sede|carrera|vacuna)$/;
    const navTitles = {
        alumnos: "Buscar y administrar alumnos", docentes: "Administrar docentes",
        universidades: "Administrar universidades", sedes: "Administrar sedes",
        carreras: "Administrar carreras", vacunas: "Administrar vacunas"
    };
    const actionTitles = {
        ToggleSeccion: "Mostrar u ocultar los filtros",
        LoadResultadosPaginado: "Buscar alumnos con los filtros actuales",
        CleanFilters: "Quitar la búsqueda y todos los filtros",
        GenerarMultiplesCertificados: "Descargar los certificados de los alumnos seleccionados",
        GenerarCertificadoTabla: "Descargar un certificado en formato tabla con los alumnos seleccionados",
        GenerarCertificado: "Descargar el certificado de este alumno en PDF"
    };

    function describe(control) {
        const text = control.textContent.trim();
        const data = control.dataset;
        if (data.adminView) return navTitles[data.adminView];
        if (control.matches(".pagina, .paginate_button")) {
            const disabled = control.classList.contains("disabled");
            if (control.classList.contains("previous")) return disabled ? "Ya estás en la primera página" : "Ir a la página anterior";
            if (control.classList.contains("next")) return disabled ? "Ya estás en la última página" : "Ir a la página siguiente";
            return control.matches(".activa, .current") ? "Página actual" : "Ir a la página " + text;
        }
        const action = /^\$\.(\w+)\(/.exec(control.getAttribute("onclick") || "")?.[1] || "";
        if (action === "EditVaccines") {
            return /^Ocultar/.test(text) ? "Ocultar las vacunas de este alumno" : "Ver y editar las vacunas de este alumno";
        }
        if (action === "EditThis") return control.title === "Cancelar" ? "Descartar los cambios de esta fila" : "";
        if (/^Cancelar/.test(text)) return "Cerrar el formulario sin guardar";
        const [, verb, name] = /^(Load|Save|Delete)(Alumno|Usuario|Docente|Universidad|Sede|Carrera|Vacuna)(?:Form)?$/.exec(action) || [];
        const subject = subjects[name];
        const female = feminine.test(subject);
        if (verb === "Load" && action.endsWith("Form")) return "Crear " + (female ? "una nueva " : "un nuevo ") + subject;
        if (verb === "Save") return (/^Crear/.test(text) ? "Crear " : "Guardar los datos de ") + (female ? "esta " : "este ") + subject;
        if (verb === "Delete" && !control.title) return "Eliminar " + (female ? "esta " : "este ") + subject;
        return actionTitles[action] || "";
    }

    function addTitles(container) {
        const set = (element, title) => { if (title && element.title !== title) element.title = title; };
        container.querySelectorAll("button, [onclick]:not([onclick='']):not(input), .paginate_button").forEach(control => {
            set(control, describe(control));
            // El title propio de un icono interior taparía el del botón.
            if (control.title) control.querySelectorAll("[title]").forEach(inner => inner.removeAttribute("title"));
        });
        // Rótulos con icono: no son botones y algunos nombran otra ficha.
        container.querySelectorAll(".titulo > .icon[title]").forEach(label => label.removeAttribute("title"));
        container.querySelectorAll("thead th").forEach(header => {
            const name = header.textContent.trim();
            if (!name || !header.matches(".sorting, .sorting_asc, .sorting_desc")) return;
            set(header, "Ordenar por " + name + (header.matches(".sorting_asc") ? ", descendente" : ", ascendente"));
        });
    }

    let disconnect;
    $.AltoTabancuraAdmin = function () {
        if (disconnect) disconnect();
        const root = document.querySelector(".at-admin");
        const events = $(document);
        const results = root.querySelector("#resultsrow");
        const status = root.querySelector("#at-admin-status");
        const title = root.querySelector("#at-admin-title");
        const dialog = root.querySelector("#at-admin-delete");
        // La última columna de cada tabla son los botones: no se ordena por ella.
        if ($.fn.dataTable) $.fn.dataTable.defaults.aoColumnDefs = [{ bSortable: false, aTargets: [-1] }];
        const requests = new Map();
        let origin;
        let confirmed;
        let activeColumn;
        let previousPanels = new Set();
        let fieldCount = 0;
        let batchMessage = "";
        let formOrigin;

        const menu = root.querySelector("#at-admin-menu");
        const toggle = root.querySelector("#at-admin-menu-toggle");
        const sidebar = root.querySelector("#sidebar");

        // Filtros adicionales: un botón por filtro y su lista superpuesta. Se combina
        // uno de cada tipo; elegir otro del mismo tipo reemplaza solo a ese.
        const filterTypes = {
            "1": { key: "universidad", label: "Universidad", plural: "universidades" },
            "2": { key: "sede", label: "Sede", plural: "sedes" },
            "3": { key: "carrera", label: "Carrera", plural: "carreras" }
        };
        const filterValue = key => sidebar.querySelector("#filtros_data [data-tipo='" + key + "']")?.dataset.valor || "";
        const optionName = option => Array.from(option.childNodes)
            .filter(node => node.nodeName !== "I").map(node => node.textContent.trim()).filter(Boolean).join(" ");
        const normalise = value => value.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLocaleLowerCase("es").trim();

        function searchOptions(input) {
            const query = normalise(input.value);
            let found = false;
            input.parentElement.querySelectorAll(".opcion_filtro").forEach(option => {
                const matches = normalise(optionName(option)).includes(query);
                option.classList.toggle("at-admin-filter-search-hidden", !matches);
                found = found || matches;
            });
            input.parentElement.querySelector(".at-admin-filter-empty").hidden = found;
        }

        function closeFilter(refocus) {
            const filter = sidebar.querySelector(".at-admin-filter-open");
            if (!filter) return;
            const trigger = filter.querySelector(".at-admin-filter-trigger");
            filter.classList.remove("at-admin-filter-open");
            trigger.setAttribute("aria-expanded", "false");
            if (refocus) trigger.focus();
        }

        function openFilter(filter) {
            closeFilter(false);
            filter.classList.add("at-admin-filter-open");
            filter.querySelector(".at-admin-filter-trigger").setAttribute("aria-expanded", "true");
            const input = filter.querySelector(".at-admin-filter-search");
            if (input) {
                input.value = "";
                searchOptions(input);
            }
            const list = filter.querySelector(".valores");
            list.scrollTop = 0;
            (input || list.querySelector("input"))?.focus();
        }

        // #filtros_data es la fuente de verdad: también la restablece "Eliminar filtros".
        function showActiveFilter() {
            const details = sidebar.querySelector(".at-admin-filter-details");
            if (!details) return;
            const active = {};
            details.querySelectorAll(".opcion_filtro").forEach(option => {
                const type = filterTypes[option.dataset.tipo];
                const selected = Boolean(type) && filterValue(type.key) === option.dataset.valor;
                if (option.classList.contains("selected") !== selected) option.classList.toggle("selected", selected);
                option.setAttribute("aria-pressed", String(selected));
                if (selected) active[type.key] = type.label + ": " + optionName(option);
            });
            const texts = Object.values(filterTypes).filter(type => active[type.key]).map(type => active[type.key]);
            const chips = Array.from(details.querySelectorAll(".at-admin-filter-chip"));
            // Solo se redibuja si cambió: el observador de la barra vuelve a llamar aquí.
            if (JSON.stringify(chips.map(chip => chip.firstElementChild.textContent)) !== JSON.stringify(texts)) {
                chips.forEach(chip => chip.remove());
                Object.values(filterTypes).filter(type => active[type.key]).forEach(type => {
                    const chip = document.createElement("div");
                    chip.className = "at-admin-filter-chip";
                    const text = document.createElement("span");
                    text.textContent = active[type.key];
                    const remove = document.createElement("button");
                    remove.type = "button";
                    remove.textContent = "×";
                    remove.dataset.filterKey = type.key;
                    remove.setAttribute("aria-label", "Quitar filtro " + active[type.key]);
                    remove.title = "Quitar filtro " + active[type.key];
                    chip.append(text, remove);
                    details.append(chip);
                });
            }
            const dates = details.querySelector(".valores input[type=date]")?.closest(".filtro");
            dates?.classList.toggle("at-admin-filter-active",
                Boolean(filterValue("fechavacunadesde") || filterValue("fechavacunahasta")));
        }

        function applyFilter(key, value) {
            $.ActualizaFiltros(key, value);
            showActiveFilter();
        }

        function prepareFilters() {
            const details = sidebar.querySelector(".at-admin-filter-details");
            if (!details) return;
            if (!details.open) details.open = true;
            details.querySelectorAll(".filtro").forEach((filter, index) => {
                if (filter.querySelector(":scope > .at-admin-filter-trigger")) return;
                const list = filter.querySelector(":scope > .valores");
                const name = filter.querySelector(":scope > .nombre > span")?.textContent.trim();
                if (!list || !name) return;
                if (!list.id) list.id = "at-admin-filter-" + index;
                list.classList.remove("hidden");
                const trigger = document.createElement("button");
                trigger.type = "button";
                trigger.className = "at-admin-filter-trigger";
                trigger.textContent = name;
                trigger.setAttribute("aria-expanded", "false");
                trigger.setAttribute("aria-controls", list.id);
                filter.prepend(trigger);
                const type = filterTypes[list.querySelector(".opcion_filtro")?.dataset.tipo];
                trigger.title = type ? "Filtrar alumnos por " + type.key : "Filtrar alumnos por fecha de vacunación";
                if (!type) return;
                list.querySelectorAll(".opcion_filtro").forEach(option => { option.title = "Filtrar por " + optionName(option); });
                const input = document.createElement("input");
                input.type = "search";
                input.className = "at-admin-filter-search";
                input.placeholder = "Buscar " + type.plural;
                input.setAttribute("aria-label", input.placeholder);
                input.autocomplete = "off";
                const empty = document.createElement("p");
                empty.className = "at-admin-filter-empty";
                empty.setAttribute("role", "status");
                empty.textContent = "Sin coincidencias";
                empty.hidden = true;
                list.prepend(input, empty);
            });
            showActiveFilter();
        }

        sidebar.addEventListener("input", event => {
            if (event.target.matches(".at-admin-filter-search")) searchOptions(event.target);
        });
        sidebar.addEventListener("change", event => {
            if (event.target.matches(".at-admin-filter-details input[type=date]")) showActiveFilter();
        });
        // En captura: la opción heredada conmutaría la lista por su cuenta.
        sidebar.addEventListener("click", event => {
            const trigger = event.target.closest(".at-admin-filter-trigger");
            if (trigger) {
                const filter = trigger.parentElement;
                if (filter.classList.contains("at-admin-filter-open")) closeFilter(true);
                else openFilter(filter);
                return;
            }
            const option = event.target.closest(".at-admin-filter-details .opcion_filtro");
            if (option) {
                event.preventDefault();
                event.stopPropagation();
                closeFilter(true);
                applyFilter(filterTypes[option.dataset.tipo].key, option.dataset.valor);
                return;
            }
            const remove = event.target.closest(".at-admin-filter-chip button");
            if (remove) {
                const type = Object.keys(filterTypes).find(id => filterTypes[id].key === remove.dataset.filterKey);
                sidebar.querySelector(".opcion_filtro[data-tipo='" + type + "']")?.closest(".filtro")
                    .querySelector(".at-admin-filter-trigger").focus();
                applyFilter(remove.dataset.filterKey, "");
            }
        }, true);
        sidebar.addEventListener("keydown", event => {
            const filter = event.target.closest(".at-admin-filter-open");
            if (!filter) return;
            if (event.key === "Escape") {
                event.preventDefault();
                event.stopPropagation();
                closeFilter(true);
                return;
            }
            const input = filter.querySelector(".at-admin-filter-search");
            if (!input || (event.key !== "ArrowDown" && event.key !== "ArrowUp")) return;
            event.preventDefault();
            const stops = [input, ...filter.querySelectorAll(".opcion_filtro:not(.at-admin-filter-search-hidden)")];
            const next = stops.indexOf(event.target) + (event.key === "ArrowDown" ? 1 : -1);
            stops[Math.min(Math.max(next, 0), stops.length - 1)].focus();
        });
        sidebar.addEventListener("focusout", event => {
            const filter = event.target.closest(".at-admin-filter-open");
            if (filter && event.relatedTarget && !filter.contains(event.relatedTarget)) closeFilter(false);
        });
        events.on("pointerdown.atAdmin", event => {
            if (!event.target.closest(".at-admin-filter-open")) closeFilter(false);
        });

        // Orden de alumnos: lo resuelve el servidor sobre todas las páginas. Cada columna
        // usa su valor de orderby para ascendente y el siguiente para descendente.
        const sortColumns = { "Nombre": 1, "RUT": 3, "Fecha de nacimiento": 5, "Carrera": 7, "Sede": 9, "Universidad": 11 };
        let sortFocus;

        function prepareSorting() {
            const head = results.querySelector("#resultstable")?.tHead;
            const data = sidebar.querySelector("#filtros_data [data-tipo=orderby]");
            if (!head || !data) return;
            const order = Number(data.dataset.valor) || 1;
            for (const header of head.rows[0].cells) {
                const name = header.textContent.trim();
                const column = sortColumns[name];
                if (!column) continue;
                let button = header.querySelector("button");
                if (!button) {
                    button = document.createElement("button");
                    button.type = "button";
                    button.className = "at-admin-sort";
                    button.textContent = name;
                    header.replaceChildren(button);
                    header.dataset.sortColumn = column;
                }
                const direction = order === column ? "ascending" : order === column + 1 ? "descending" : "none";
                if (header.getAttribute("aria-sort") !== direction) {
                    header.setAttribute("aria-sort", direction);
                    // Las mismas clases, y por tanto flechas, que usan las demás tablas.
                    header.classList.remove("sorting_disabled", "sorting", "sorting_asc", "sorting_desc");
                    header.classList.add({ ascending: "sorting_asc", descending: "sorting_desc", none: "sorting" }[direction]);
                }
                if (sortFocus === column) {
                    sortFocus = undefined;
                    button.focus({ preventScroll: true });
                }
            }
        }

        results.addEventListener("click", event => {
            const header = event.target.closest("#resultstable th[data-sort-column]");
            if (!header) return;
            const column = Number(header.dataset.sortColumn);
            sortFocus = column;
            sidebar.querySelector("#filtros_data [data-tipo=numeropagina]").dataset.valor = "1";
            $.ActualizaFiltros("orderby", header.getAttribute("aria-sort") === "ascending" ? column + 1 : column);
        });

        // "Ir a" en las tablas que pagina DataTables, igual que en alumnos: solo si hay
        // más páginas que los números visibles.
        function preparePageJumps() {
            results.querySelectorAll(".dataTables_wrapper").forEach(wrapper => {
                const table = wrapper.querySelector("table");
                const pager = wrapper.querySelector(".dataTables_paginate");
                if (!pager || !$.fn.dataTable.isDataTable(table)) return;
                const info = $(table).DataTable().page.info();
                const visible = pager.querySelectorAll("span > .paginate_button").length;
                let label = wrapper.querySelector(".at-admin-page-jump");
                if (info.pages <= visible) {
                    label?.remove();
                    return;
                }
                if (!label) {
                    label = document.createElement("label");
                    label.className = "at-admin-page-jump";
                    const input = document.createElement("input");
                    input.type = "number";
                    input.className = "irpagina";
                    input.min = "1";
                    label.append("Ir a ", input);
                    pager.after(label);
                    input.addEventListener("change", () => {
                        const page = Math.min(Math.max(parseInt(input.value, 10) || 1, 1), Number(input.max));
                        input.value = page;
                        $(table).DataTable().page(page - 1).draw("page");
                    });
                }
                const input = label.querySelector("input");
                const current = info.page + 1 + "/" + info.pages;
                if (label.dataset.current === current) return;
                label.dataset.current = current;
                input.max = info.pages;
                input.value = info.page + 1;
                input.setAttribute("aria-label", "Ir a la página, de 1 a " + info.pages);
            });
        }

        // El encabezado se carga aparte y trae el usuario en un texto solo para lectores de pantalla.
        function greet() {
            const brand = document.querySelector("#header #brand");
            const signout = document.querySelector("#header #signout");
            if (brand) brand.title = "Volver al inicio del portal";
            if (signout) signout.title = "Salir de tu cuenta";
            const greeting = document.querySelector("#header #greets.at-visually-hidden");
            if (!greeting) return;
            const account = greeting.textContent.replace(/^[^,]*,\s*/, "").trim();
            if (!account) return;
            greeting.textContent = "Hola, " + account.split("@")[0];
            greeting.title = account;
            greeting.classList.remove("at-visually-hidden");
        }
        greet();
        document.querySelector("#at-back-to-top").title = "Subir al comienzo de la página";
        events.on("ajaxComplete.atAdmin", greet);

        // Cerrado, el menú queda como una barra de iconos; en móvil, donde ya son solo iconos, se oculta.
        function setMenuOpen(open) {
            const focused = menu.contains(document.activeElement);
            root.dataset.menuOpen = String(open);
            if (focused && !menu.getClientRects().length) toggle.focus();
            toggle.setAttribute("aria-expanded", String(open));
            toggle.title = open ? "Contraer el menú" : "Expandir el menú";
            toggle.setAttribute("aria-label", open ? "Ocultar menú" : "Mostrar menú");
        }
        setMenuOpen(true);
        toggle.addEventListener("click", () => {
            const open = root.dataset.menuOpen !== "true";
            setMenuOpen(open);
            if (open) menu.querySelector('[aria-current="page"]').focus();
        });

        function openSection(section, load) {
            root.dataset.adminView = section;
            title.textContent = viewNames[section];
            root.querySelectorAll("[data-create-view]").forEach(button => {
                button.hidden = button.dataset.createView !== section;
            });
            root.querySelectorAll(".at-admin-nav button").forEach(button => {
                if (button.dataset.adminView === section) button.setAttribute("aria-current", "page");
                else button.removeAttribute("aria-current");
            });
            if (load && section !== "alumnos" && !$.IsAdminUp()) {
                $.LoadAdmin();
            }
        }

        function decorate(container) {
            // Las acciones heredadas conservan su nodo, selectores y eventos de jQuery.
            container.querySelectorAll("div[onclick]:not([data-at-control])").forEach(control => {
                if (!control.getAttribute("onclick").trim() || control.closest("button")) return;
                const accessible = control.getAttribute("title") || control.textContent.trim() ||
                    (control.closest(".botones") ? "Mostrar u ocultar filtro" : "");
                if (!accessible) return;
                control.dataset.atControl = "";
                control.setAttribute("role", "button");
                control.tabIndex = 0;
                control.setAttribute("aria-label", accessible);
                if (control.matches(".formbotones > .icon, .usuariobotones > .icon")) {
                    control.classList.add("at-admin-icon-action");
                    control.dataset.atLabel = accessible.startsWith("Grabar") ? "Guardar" :
                        accessible.split(" ")[0];
                }
            });
            container.querySelectorAll("[onclick^='$.Delete'], [onclick^='$.RemoveVaccine(']").forEach(control => {
                if (!control.classList.contains("at-admin-danger") && removal.test(control.getAttribute("onclick"))) {
                    control.classList.add("at-admin-danger");
                }
            });
            container.querySelectorAll("form input:not([type=hidden]), form select, .formulario:not(tr) > input:not([type=hidden]), .formulario:not(tr) > select, .vacunarow input, .vacunarow select, #alumno, #sidebar input[type=date]").forEach(field => {
                if (field.dataset.atField || field.labels?.length) return;
                const text = fieldNames[field.name] || field.getAttribute("placeholder") ||
                    (field.type === "date" ? field.parentElement.textContent.trim() : "");
                if (!text) return;
                field.dataset.atField = "";
                const wrapper = document.createElement("label");
                wrapper.className = "at-admin-field";
                const caption = document.createElement("span");
                caption.id = "at-admin-field-" + (++fieldCount);
                caption.textContent = text;
                field.before(wrapper);
                wrapper.append(caption, field);
                field.setAttribute("aria-labelledby", caption.id);
            });
            // El icono acompaña al texto del botón; no debe sumarse a su nombre accesible.
            container.querySelectorAll(".botonesformulario .icon").forEach(icon => icon.setAttribute("aria-hidden", "true"));
            container.querySelectorAll("input[name=fechanacimiento][onfocus]").forEach(keepBirthDate);
            container.querySelectorAll("#docenteform input[name=password]:not([data-at-password])").forEach(protectPassword);
            container.querySelectorAll("thead th").forEach(header => {
                const name = headerNames[header.textContent.trim()];
                if (name && !header.children.length) header.textContent = name;
            });
            container.querySelectorAll(".info, .dataTables_info").forEach(info => {
                const text = info.textContent.replace(/^(\s*Mostrando 1 )(\w+)/, (all, start, noun) => start + (singular[noun] || noun));
                if (text !== info.textContent) info.textContent = text;
            });
            container.querySelectorAll("table").forEach(table => {
                const headers = Array.from(table.tHead?.rows[0]?.cells || [], cell => cell.textContent.trim());
                if (!headers.length) return;
                if (!table.hasAttribute("role")) table.setAttribute("role", "table");
                table.querySelectorAll("thead, tbody, tfoot").forEach(group => group.setAttribute("role", "rowgroup"));
                table.tHead.rows[0].setAttribute("role", "row");
                for (const header of table.tHead.rows[0].cells) {
                    header.setAttribute("role", "columnheader");
                    header.scope = "col";
                }
                for (const body of table.tBodies) for (const row of body.rows) {
                    if (row.dataset.atRow) continue;
                    row.dataset.atRow = "";
                    row.setAttribute("role", "row");
                    Array.from(row.cells).forEach((cell, index) => {
                        cell.setAttribute("role", "cell");
                        if (cell.colSpan === 1 && headers[index]) cell.dataset.atLabel = headers[index];
                        const check = cell.querySelector("input[type=checkbox]");
                        const name = row.cells[1]?.textContent.trim();
                        if (check && name) check.setAttribute("aria-label", "Seleccionar a " + name);
                    });
                }
            });
            // El servidor omite "Eliminar" en los registros en uso: se muestra inactivo y con el motivo.
            container.querySelectorAll(":is(#universidadtable,#sedetable,#carrerastable,#vacunastable) .formbotones.view:not([data-at-uses])").forEach(actions => {
                const uses = parseInt(actions.closest("tr").querySelector('[data-at-label="Usos"]')?.textContent, 10);
                if (Number.isNaN(uses)) return;
                actions.dataset.atUses = uses;
                if (!uses || actions.querySelector("[onclick^='$.Delete']")) return;
                const blocked = document.createElement("div");
                blocked.className = "icon small at-admin-icon-action at-admin-in-use";
                blocked.title = "No se puede eliminar: tiene " + uses + (uses === 1 ? " uso" : " usos");
                blocked.dataset.atLabel = "Eliminar";
                blocked.setAttribute("role", "button");
                blocked.setAttribute("aria-disabled", "true");
                blocked.setAttribute("aria-label", blocked.title);
                blocked.tabIndex = 0;
                blocked.innerHTML = '<div class="trash"></div>';
                actions.append(blocked);
            });
            container.querySelector("#todos")?.setAttribute("aria-label", "Seleccionar esta página");
            ["#usermessage", ".usermessage"].forEach(selector => {
                container.querySelectorAll(selector).forEach(element => element.setAttribute("role", "status"));
            });
        }

        /**
         * Valk cambia este campo de texto a fecha al enfocarlo y el navegador descarta "01-01-2000",
         * de modo que guardar borraba la fecha. Se convierte al enfocar y, si no cambió, se repone tal cual.
         */
        function keepBirthDate(field) {
            field.removeAttribute("onfocus");
            const original = field.value;
            const parts = /^(\d{2})[-/](\d{2})[-/](\d{4})$/.exec(original);
            const iso = parts ? parts[3] + "-" + parts[2] + "-" + parts[1] : original;
            // Un valor que no es fecha se deja como texto para no perderlo.
            if (iso && !/^\d{4}-\d{2}-\d{2}$/.test(iso)) return;
            field.addEventListener("focus", () => {
                const value = field.value === original ? iso : field.value;
                field.type = "date";
                field.value = value;
                if (value && !field.value) {
                    field.type = "text";
                    field.value = original;
                }
            });
            field.addEventListener("blur", () => {
                if (field.type !== "date" || (field.value && field.value !== iso) || field.validity.badInput) return;
                const value = field.value ? original : "";
                field.type = "text";
                field.value = value;
            });
            field.dataset.atIso = iso;
        }

        /**
         * Valk envía "******" cuando la contraseña no cambia. Al entrar al campo se vacía, para no escribir
         * a continuación de los asteriscos, y si queda vacío se reponen.
         */
        function protectPassword(field) {
            const unchanged = field.value;
            field.dataset.atPassword = "";
            field.type = "password";
            field.autocomplete = "new-password";
            if (unchanged) {
                field.placeholder = "Escribe la contraseña nueva";
                field.addEventListener("focus", () => { if (field.value === unchanged) field.value = ""; });
                field.addEventListener("blur", () => { if (!field.value) field.value = unchanged; });
            }
            const box = document.createElement("div");
            box.className = "at-admin-password";
            const toggle = document.createElement("button");
            toggle.type = "button";
            const show = visible => {
                field.type = visible ? "text" : "password";
                toggle.textContent = visible ? "Ocultar" : "Mostrar";
                toggle.title = (visible ? "Ocultar" : "Mostrar") + " la contraseña escrita";
                toggle.setAttribute("aria-label", toggle.textContent + " contraseña");
            };
            toggle.addEventListener("click", () => show(field.type === "password"));
            show(false);
            field.before(box);
            box.append(field, toggle);
        }

        /** Campos de un modal que ya no tienen el valor con que se abrieron. */
        function changedFields(modal) {
            return Array.from(modal.querySelectorAll("input:not([type=hidden]), select")).filter(field => {
                if (field.matches("select")) {
                    const initial = Array.from(field.options).findIndex(option => option.defaultSelected);
                    return field.selectedIndex !== Math.max(initial, 0);
                }
                if ("atPassword" in field.dataset && !field.value) return false;
                return field.value !== field.defaultValue && !(field.type === "date" && field.value === field.dataset.atIso);
            });
        }

        const leaveDialog = document.createElement("dialog");
        leaveDialog.id = "at-admin-leave";
        leaveDialog.setAttribute("aria-labelledby", "at-admin-leave-title");
        leaveDialog.setAttribute("aria-describedby", "at-admin-leave-text");
        leaveDialog.innerHTML = '<form method="dialog"><h2 id="at-admin-leave-title">¿Salir sin guardar?</h2>' +
            '<p id="at-admin-leave-text">Si sales se perderán los datos.</p><div class="at-admin-dialog-actions">' +
            '<button class="adminbtn" value="seguir" title="Volver al formulario">Seguir editando</button>' +
            '<button class="adminbtn at-admin-danger" value="salir" title="Cerrar el formulario y perder los cambios">Salir sin guardar</button>' +
            '</div></form>';
        root.append(leaveDialog);
        let leaving;
        leaveDialog.addEventListener("close", () => {
            if (leaveDialog.returnValue === "salir") leaving.close();
            else showField(changedFields(leaving)[0]);
        });

        /** Todas las salidas de un formulario pasan por aquí: ×, Cancelar, Escape y clic afuera. */
        function requestClose(modal) {
            if (!modal.open || leaveDialog.open) return;
            if (!changedFields(modal).length) {
                modal.close();
                return;
            }
            leaving = modal;
            leaveDialog.returnValue = "";
            leaveDialog.showModal();
        }

        function closeFromOutside(modal, close) {
            const isOutside = event => {
                const box = modal.getBoundingClientRect();
                return event.target === modal && (event.clientX < box.left || event.clientX > box.right ||
                    event.clientY < box.top || event.clientY > box.bottom);
            };
            // El clic debe empezar y terminar afuera: seleccionar texto y soltar fuera no cierra.
            let started = false;
            modal.addEventListener("pointerdown", event => { started = isOutside(event); });
            modal.addEventListener("click", event => {
                // El segundo clic de un doble clic en "Editar" cae sobre el fondo recién abierto.
                if (started && isOutside(event) && event.detail < 2) close();
                started = false;
            });
        }
        function guardClose(modal) {
            closeFromOutside(modal, () => requestClose(modal));
            modal.addEventListener("cancel", event => {
                if (event.target !== modal) return;
                event.preventDefault();
                requestClose(modal);
            });
            // El navegador puede forzar el cierre en un segundo Escape sin pasar por "cancel".
            modal.addEventListener("keydown", event => {
                if (event.key !== "Escape") return;
                event.preventDefault();
                requestClose(modal);
            });
        }
        closeFromOutside(dialog, () => dialog.close());
        closeFromOutside(leaveDialog, () => leaveDialog.close());

        const createDialog = document.createElement("dialog");
        createDialog.id = "at-admin-create";
        createDialog.innerHTML = '<button type="button" class="adminbtn" aria-label="Cerrar" title="Cerrar sin guardar">×</button>';
        root.append(createDialog);
        createDialog.firstElementChild.onclick = () => requestClose(createDialog);
        guardClose(createDialog);
        const loading = document.createElement("p");
        loading.setAttribute("role", "status");
        createDialog.append(loading);
        createDialog.addEventListener("close", () => {
            const panel = createDialog.querySelector("[id]");
            if (!panel) return;
            $(panel).empty().removeClass("open");
            createDialog.replaceWith(panel);
            root.append(createDialog);
            if (document.activeElement === document.body) (formOrigin?.isConnected ? formOrigin : title).focus();
            // La lista muestra lo guardado sin perder página, filtros ni orden.
            if (studentsChanged && results.querySelector("#resultstable")) $.LoadResultadosPaginado();
            studentsChanged = false;
        });
        let studentsChanged = false;

        // La ficha del alumno se reparte en dos pestañas. Para Valk las vacunas se guardan solo si su
        // sección está "open", así que se marca al visitarla: guardar solo los datos sigue igual.
        let studentTab = "datos";
        function selectTab(name) {
            const sheet = createDialog.querySelector("#usuarioform .formulario");
            if (!sheet?.querySelector(".at-admin-tabs")) return;
            studentTab = name;
            sheet.dataset.atTab = name;
            sheet.querySelectorAll("[role=tab]").forEach(tab => {
                const active = tab.dataset.tab === name;
                tab.setAttribute("aria-selected", String(active));
                tab.tabIndex = active ? 0 : -1;
            });
            if (name === "vacunas") sheet.querySelector("#vacunasformulario").classList.add("open");
        }
        function showField(field) {
            if (!field) return;
            if (field.closest("#usuarioform")) selectTab(field.closest("#vacunasformulario") ? "vacunas" : "datos");
            field.focus();
        }
        function prepareTabs() {
            const sheet = createDialog.querySelector("#usuarioform .formulario");
            const doses = sheet?.querySelector("#vacunasformulario");
            if (!doses) return;
            const rows = doses.querySelectorAll(".vacunarow");
            if (!sheet.querySelector(".at-admin-tabs")) {
                // El botón que mostraba y ocultaba las vacunas queda reemplazado por la pestaña.
                sheet.querySelector("#editvaccines")?.removeAttribute("onclick");
                const tabs = document.createElement("div");
                tabs.className = "at-admin-tabs";
                tabs.setAttribute("role", "tablist");
                tabs.setAttribute("aria-label", "Ficha del alumno");
                tabs.innerHTML = '<button type="button" role="tab" id="at-admin-tab-datos" data-tab="datos" aria-controls="formAlumno" title="Ver los datos del alumno">Datos</button>' +
                    '<button type="button" role="tab" id="at-admin-tab-vacunas" data-tab="vacunas" aria-controls="vacunasformulario" title="Ver y editar las vacunas de este alumno">Vacunas <span></span></button>';
                sheet.querySelector(".titulo").after(tabs);
                [["#formAlumno", "datos"], ["#vacunasformulario", "vacunas"]].forEach(([selector, name]) => {
                    const panel = sheet.querySelector(selector);
                    panel.setAttribute("role", "tabpanel");
                    panel.setAttribute("aria-labelledby", "at-admin-tab-" + name);
                });
                tabs.addEventListener("click", event => {
                    const tab = event.target.closest("[role=tab]");
                    if (tab) selectTab(tab.dataset.tab);
                });
                tabs.addEventListener("keydown", event => {
                    if (!/^Arrow(Left|Right)$/.test(event.key)) return;
                    event.preventDefault();
                    selectTab(studentTab === "datos" ? "vacunas" : "datos");
                    tabs.querySelector("[aria-selected=true]").focus();
                });
                selectTab(studentTab);
                if (studentTab === "vacunas") tabs.querySelector("[aria-selected=true]").focus();
            } else if (rows.length > Number(sheet.dataset.atDoses)) {
                const added = rows[rows.length - 1];
                added.scrollIntoView({ block: "nearest" });
                added.querySelector("select")?.focus();
            }
            sheet.dataset.atDoses = rows.length;
            const count = sheet.querySelector(".at-admin-tabs span");
            if (count.textContent !== String(rows.length)) count.textContent = rows.length;
        }
        // Al guardar con un campo vacío en la otra pestaña, se muestra esa pestaña.
        createDialog.addEventListener("click", event => {
            if (!event.target.closest("[onclick^='$.SaveUsuario(']")) return;
            const sheet = createDialog.querySelector("#usuarioform .formulario:has(.at-admin-tabs)");
            if (!sheet) return;
            const missing = Array.from(sheet.querySelectorAll("#formAlumno :is(input,select), #vacunasformulario.open .vacunarow :is(input,select)"))
                .filter(field => !field.value.trim() && field.name !== "fechanacimiento");
            const current = studentTab === "vacunas" ? "#vacunasformulario" : "#formAlumno";
            showField(missing.find(field => field.closest(current)) || missing[0]);
        });

        /** Abre en el modal el panel que Valk rellena con el formulario. */
        function openPanel(panel, name) {
            $(panel).empty().removeClass("open");
            panel.after(createDialog);
            createDialog.append(panel);
            loading.textContent = "Cargando…";
            createDialog.setAttribute("aria-label", name);
            createDialog.showModal();
        }

        // Los catálogos traen los campos de edición dentro de cada fila. Se editan en este modal
        // y, al guardar, los valores vuelven a la fila para que Valk la envíe como siempre.
        const editDialog = document.createElement("dialog");
        editDialog.id = "at-admin-edit";
        root.querySelector(".at-admin-content").append(editDialog);
        guardClose(editDialog);

        /** Marca los campos vacíos y avisa en el modal. Devuelve si se puede guardar. */
        function validate(modal, fields) {
            // Una vacuna que ya estaba sin lote puede seguir así; el resto es obligatorio.
            const empty = fields.filter(field => {
                const missing = !field.value.trim() && field.dataset.original !== "";
                if (missing) field.setAttribute("aria-invalid", "true");
                else field.removeAttribute("aria-invalid");
                return missing;
            });
            showMessage(modal, empty.length ? "Completa los campos marcados." : "");
            empty[0]?.focus();
            return !empty.length;
        }
        function showMessage(modal, text) {
            let message = modal.querySelector(".at-admin-edit-message");
            if (!message) {
                message = document.createElement("p");
                message.className = "at-admin-edit-message";
                message.setAttribute("role", "alert");
                modal.querySelector(".botonesformulario").append(message);
            }
            message.textContent = text;
        }

        /** Las fichas de alumno y docente se titulan como los demás modales. */
        function nameSheet() {
            const sheet = createDialog.querySelector(":is(#usuarioform,#docenteform) > .formulario");
            const id = sheet?.querySelector("input[name=idusuario]");
            const label = sheet?.querySelector(".titulo > .icon")?.firstChild;
            if (!id || !label) return;
            const isNew = id.value === "0";
            const name = (isNew ? "Nuevo " : "Editar ") + (sheet.closest("#docenteform") ? "Docente" : "Alumno");
            if (label.data.trim() !== name) label.data = name + " ";
            createDialog.setAttribute("aria-label", name);
            const save = sheet.querySelector("[onclick^='$.SaveDocente(']")?.firstChild;
            if (isNew && save?.data.trim() === "Guardar") save.data = "Crear ";
        }

        const catalogPanel = () => createDialog.open &&
            createDialog.querySelector(":scope > :is(#universidadform,#sedeform,#carreraform,#vacunaform)");

        /** Valk vacía el formulario de alta antes de enviarlo: aquí espera a la respuesta para no perder lo escrito. */
        function saveNewEntry(panel, control, event) {
            const fields = Array.from(panel.querySelectorAll("input:not([type=hidden]), select"));
            if (!validate(createDialog, fields)) return;
            panel.classList.remove("open");
            try {
                control.onclick(event);
            } finally {
                panel.classList.add("open");
            }
        }

        function openRowEditor(row) {
            const save = row.querySelector("[onclick^='$.Save']");
            const name = "Editar " + /^\$\.Save(\w+)\(/.exec(save.getAttribute("onclick"))[1];
            editDialog.setAttribute("aria-label", name);
            editDialog.innerHTML = '<button type="button" class="adminbtn" data-edit-close aria-label="Cerrar" title="Cerrar sin guardar">×</button>' +
                '<div class="formulario"><div class="titulo"></div><form novalidate><div class="botonesformulario">' +
                '<button type="button" class="adminbtn cancel" data-edit-close title="Cerrar el formulario sin guardar">Cancelar <div class="icon small" aria-hidden="true"><div class="cancel"></div></div></button>' +
                '<button type="submit" class="adminbtn success" title="Guardar los cambios">Guardar <div class="icon small" aria-hidden="true"><div class="okey2"></div></div></button>' +
                '<p class="at-admin-edit-message" role="alert"></p></div></form></div>';
            editDialog.querySelector(".titulo").textContent = name;
            const form = editDialog.querySelector("form");
            const fields = Array.from(row.querySelectorAll("input.rework, select.rework"), source => {
                const field = source.cloneNode(true);
                field.removeAttribute("id");
                field.className = "adminput";
                const options = document.getElementById(source.dataset.opciones || "");
                if (options) {
                    const current = source.dataset.saved ?? source.value;
                    field.innerHTML = options.innerHTML;
                    Array.from(field.options).forEach(option => { option.defaultSelected = option.value === current; });
                    field.value = current;
                } else {
                    field.value = source.defaultValue ?? source.value;
                }
                const label = document.createElement("label");
                label.className = "at-admin-field";
                const caption = document.createElement("span");
                caption.textContent = fieldNames[source.name] || source.name;
                label.append(caption, field);
                form.querySelector(".botonesformulario").before(label);
                return { source, field };
            });
            editDialog.querySelectorAll("[data-edit-close]").forEach(button => { button.onclick = () => requestClose(editDialog); });
            form.onsubmit = event => {
                event.preventDefault();
                if (!validate(editDialog, fields.map(({ field }) => field))) return;
                fields.forEach(({ source, field }) => {
                    if (source.matches("select")) {
                        // Si el guardado falla, al reabrir se muestra lo que sigue vigente.
                        source.dataset.saved ??= source.value;
                        source.replaceChildren(field.selectedOptions[0].cloneNode(true));
                    }
                    source.value = field.value.trim();
                });
                save.click();
            };
            editDialog.showModal();
            fields[0].field.focus();
        }

        dialog.querySelector('[value="cancelar"]').title = "Volver sin eliminar";
        dialog.querySelector('[value="eliminar"]').title = "Confirmar la eliminación";
        addTitles(root.querySelector(".at-admin-nav"));
        addTitles(root.querySelector(".at-admin-heading"));

        function render() {
            if (createDialog.open && !loading.textContent && !createDialog.querySelector(".open")) createDialog.close();
            decorate(results);
            nameSheet();
            prepareTabs();
            prepareSorting();
            preparePageJumps();
            decorate(sidebar);
            prepareFilters();
            addTitles(results);
            addTitles(sidebar);
            const active = results.querySelector(".admincol.active");
            const opened = new Set(Array.from(results.querySelectorAll(
                "#resultstable, #usuarioform:has(form), #docenteform:has(form), .admincol [id$='form'].open"
            ), panel => panel.id));
            const newPanel = Array.from(opened).find(id => !previousPanels.has(id));
            if (active && active !== activeColumn) {
                openSection(active.id.replace(/row$/, ""), false);
            } else if (newPanel) {
                openSection(panelViews[newPanel], false);
            }
            previousPanels = opened;
            activeColumn = active;
        }

        root.querySelector(".at-admin-nav").addEventListener("click", event => {
            const button = event.target.closest("button[data-admin-view]");
            if (button) openSection(button.dataset.adminView, true);
        });
        root.addEventListener("keydown", event => {
            if (event.key === "Escape" && !dialog.open && root.dataset.menuOpen === "true" &&
                (menu.contains(event.target) || event.target === toggle)) {
                event.preventDefault();
                setMenuOpen(false);
                toggle.focus();
                return;
            }
            const control = event.target.closest("[data-at-control]");
            if (control === event.target && (event.key === "Enter" || event.key === " ") && !event.repeat) {
                event.preventDefault();
                control.click();
            }
        });
        root.addEventListener("click", event => {
            const control = event.target.closest("[onclick]");
            if (!control) return;
            const handler = control.getAttribute("onclick");
            if (removal.test(handler) && confirmed !== control) {
                event.preventDefault();
                event.stopImmediatePropagation();
                origin = control;
                const action = control.getAttribute("title") || control.textContent.trim();
                dialog.querySelector("p").textContent = "¿Confirmas esta operación? " + action + ".";
                dialog.returnValue = "";
                dialog.showModal();
                return;
            }
            if (createDialog.contains(control) && /^Cancelar/i.test(control.textContent.trim())) {
                event.preventDefault();
                event.stopImmediatePropagation();
                requestClose(createDialog);
                return;
            }
            const newEntry = /^\$\.Save(Universidad|Sede|Carrera|Vacuna)\(/.test(handler) && catalogPanel();
            if (newEntry && newEntry.contains(control)) {
                event.preventDefault();
                event.stopImmediatePropagation();
                saveNewEntry(newEntry, control, event);
                return;
            }
            const action = /^\$\.(Load\w+)\(/.exec(handler)?.[1];
            if (forms[action] && control.matches("[data-create-view], #topbar .adminbtn")) {
                event.preventDefault();
                event.stopImmediatePropagation();
                const panel = root.querySelector(forms[action]);
                if (!panel) {
                    status.textContent = "Espera a que termine de cargar la sección.";
                    return;
                }
                formOrigin = control;
                studentTab = "datos";
                openPanel(panel, control.textContent.trim());
                $[action]();
                return;
            }
            if (/^\$\.EditThis\(/.test(handler)) {
                event.preventDefault();
                event.stopImmediatePropagation();
                openRowEditor(control.closest("tr"));
                return;
            }
            // Las fichas de alumno y docente siguen su acción de Valk, pero dentro del modal.
            const record = { LoadUsuario: "Editar Alumno", ShowVaccines: "Editar Alumno", LoadDocente: "Editar Docente" };
            const opening = /^\$\.(\w+)\(/.exec(handler)?.[1];
            if (record[opening] && !createDialog.contains(control)) {
                const panel = root.querySelector(forms[opening] || "#usuarioform");
                if (panel) {
                    formOrigin = control;
                    studentTab = opening === "ShowVaccines" ? "vacunas" : "datos";
                    openPanel(panel, record[opening]);
                }
            }
        }, true);
        dialog.addEventListener("close", () => {
            const target = origin;
            origin = undefined;
            if (!target?.isConnected) return;
            if (dialog.returnValue === "eliminar") {
                confirmed = target;
                try {
                    target.click();
                } finally {
                    confirmed = undefined;
                }
                status.focus();
            } else {
                target.focus();
            }
        });

        let frame;
        const observer = new MutationObserver(() => {
            cancelAnimationFrame(frame);
            frame = requestAnimationFrame(render);
        });
        for (const container of [results, root.querySelector("#sidebar")]) {
            observer.observe(container, { childList: true, subtree: true, attributes: true, attributeFilter: ["class"] });
        }
        disconnect = () => {
            observer.disconnect();
            cancelAnimationFrame(frame);
            events.off(".atAdmin");
        };
        // Valk reconstruye la tabla del catálogo después de guardar: se repone cómo estaba.
        // Al crear no, porque el filtro anterior podría ocultar el registro nuevo.
        const tables = {
            LoadDocenteAdmin: "#docentetable", LoadUniversidadAdmin: "#universidadtable", LoadSedeAdmin: "#sedetable",
            LoadCarreraAdmin: "#carrerastable", LoadVacunaAdmin: "#vacunastable"
        };
        const tableStates = new Map();
        let keepTables = false;
        function saveTable(action) {
            tableStates.delete(action);
            if (!keepTables || !$.fn.dataTable.isDataTable(tables[action])) return;
            const table = $(tables[action]).DataTable();
            tableStates.set(action, { search: table.search(), order: table.order(), length: table.page.len(), page: table.page() });
        }
        function restoreTable(action) {
            const state = tableStates.get(action);
            tableStates.delete(action);
            if (!state || !$.fn.dataTable.isDataTable(tables[action])) return;
            const table = $(tables[action]).DataTable();
            table.search(state.search).order(state.order).page.len(state.length).draw();
            table.page(Math.max(0, Math.min(state.page, table.page.info().pages - 1))).draw(false);
        }

        events.on("ajaxSend.atAdmin", function (event, xhr, settings) {
            if (!root.isConnected) return;
            const action = actionName(settings);
            if (writes.test(action)) {
                keepTables = !createDialog.open || Number(createDialog.querySelector("[name=idusuario]")?.value) > 0;
            }
            if (tables[action]) saveTable(action);
            if (!writes.test(action) && !reads.test(action)) return;
            if (!requests.size) {
                batchMessage = "";
                delete status.dataset.error;
            }
            requests.set(xhr, action);
            // Valk vacía la ficha al recargarla después de guardar: el modal espera abierto.
            if (createDialog.open && forms[action] && createDialog.querySelector(forms[action])) loading.textContent = "Cargando…";
            results.setAttribute("aria-busy", "true");
            if (!batchMessage) status.textContent = writes.test(action) ? "Procesando cambios…" : "Cargando…";
        });
        events.on("ajaxComplete.atAdmin", function (event, xhr) {
            if (!root.isConnected) {
                disconnect();
                return;
            }
            const action = requests.get(xhr);
            if (!action) return;
            requests.delete(xhr);
            if (tables[action]) restoreTable(action);
            if (xhr.status >= 400 || xhr.status === 0) {
                if (createDialog.open && forms[action]) loading.textContent = "No se pudo cargar el formulario.";
                batchMessage = "No se pudo completar la operación. Intenta nuevamente.";
                status.dataset.error = "true";
                if (writes.test(action) && (editDialog.open || catalogPanel())) {
                    showMessage(editDialog.open ? editDialog : createDialog, "No se pudo guardar. Intenta nuevamente.");
                }
            } else if (writes.test(action) && !status.dataset.error) {
                batchMessage = "Solicitud completada.";
                if (editDialog.open) {
                    editDialog.close();
                    status.focus();
                } else if (catalogPanel()) {
                    createDialog.close();
                } else if (createDialog.open && createDialog.querySelector("#usuarioform")) {
                    if (action === "RemoveUsuario") createDialog.close();
                    else studentsChanged = true;
                }
            }
            if (forms[action] && xhr.status === 200) {
                const form = root.querySelector(forms[action]);
                requestAnimationFrame(() => {
                    if (!form?.isConnected) return;
                    if (createDialog.contains(form)) {
                        loading.textContent = form.querySelector("input,select") ? "" : "No se pudo cargar el formulario.";
                    }
                    decorate(form);
                    nameSheet();
                    prepareTabs();
                    const field = form.querySelector('input:not([type="hidden"]), select');
                    if (field?.checkVisibility({ visibilityProperty: true })) field.focus();
                });
            }
            if (!requests.size) {
                results.removeAttribute("aria-busy");
                status.textContent = batchMessage;
            }
        });
        openSection("alumnos", false);
    };
})(jQuery);
