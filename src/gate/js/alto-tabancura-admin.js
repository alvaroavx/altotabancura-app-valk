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

    const actionName = $.AltoTabancuraAccion;

    let disconnect;
    $.AltoTabancuraAdmin = function () {
        if (disconnect) disconnect();
        const root = document.querySelector(".at-admin");
        const events = $(document);
        const results = root.querySelector("#resultsrow");
        const status = root.querySelector("#at-admin-status");
        const title = root.querySelector("#at-admin-title");
        const dialog = root.querySelector("#at-admin-delete");
        const requests = new Map();
        let origin;
        let confirmed;
        let activeColumn;
        let previousPanels = new Set();
        let fieldCount = 0;
        let batchMessage = "";
        const formOrigins = new Map();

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
                if (!type) return;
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
        const sortColumns = { "Nombre": 1, "Rut": 3, "Fecha Nacimiento": 5, "Carrera": 7, "Sede": 9, "Universidad": 11 };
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
            const greeting = document.querySelector("#header #greets.at-visually-hidden");
            if (!greeting) return;
            const account = greeting.textContent.replace(/^[^,]*,\s*/, "").trim();
            if (!account) return;
            greeting.textContent = "Hola, " + account.split("@")[0];
            greeting.title = account;
            greeting.classList.remove("at-visually-hidden");
        }
        greet();
        events.on("ajaxComplete.atAdmin", greet);

        // Cerrado, el menú queda como una barra de iconos; en móvil, donde ya son solo iconos, se oculta.
        function setMenuOpen(open) {
            const focused = menu.contains(document.activeElement);
            root.dataset.menuOpen = String(open);
            if (focused && !menu.getClientRects().length) toggle.focus();
            toggle.setAttribute("aria-expanded", String(open));
            toggle.title = open ? "Ocultar menú" : "Mostrar menú";
            toggle.setAttribute("aria-label", toggle.title);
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
            container.querySelectorAll("form input:not([type=hidden]), form select, .vacunarow input, .vacunarow select, #alumno, #sidebar input[type=date]").forEach(field => {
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
            container.querySelector("#todos")?.setAttribute("aria-label", "Seleccionar esta página");
            ["#usermessage", ".usermessage"].forEach(selector => {
                container.querySelectorAll(selector).forEach(element => element.setAttribute("role", "status"));
            });
        }

        const createDialog = document.createElement("dialog");
        createDialog.id = "at-admin-create";
        createDialog.innerHTML = '<button type="button" class="adminbtn" aria-label="Cerrar">×</button>';
        root.append(createDialog);
        createDialog.firstElementChild.onclick = () => createDialog.close();
        const loading = document.createElement("p");
        loading.setAttribute("role", "status");
        createDialog.append(loading);
        createDialog.addEventListener("close", () => {
            const panel = createDialog.querySelector("[id]");
            if (!panel) return;
            $(panel).empty().removeClass("open");
            createDialog.replaceWith(panel);
            root.append(createDialog);
        });

        function render() {
            if (createDialog.open && !loading.textContent && !createDialog.querySelector(".open")) createDialog.close();
            decorate(results);
            prepareSorting();
            preparePageJumps();
            decorate(sidebar);
            prepareFilters();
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
            const action = /^\$\.(Load\w+|Close\w+)\(/.exec(handler)?.[1];
            if (forms[action] && control.matches("[data-create-view], [title='Nuevo Alumno']")) {
                event.preventDefault();
                event.stopImmediatePropagation();
                const panel = root.querySelector(forms[action]);
                if (!panel) {
                    status.textContent = "Espera a que termine de cargar la sección.";
                    return;
                }
                $(panel).empty().removeClass("open");
                panel.after(createDialog);
                createDialog.append(panel);
                loading.textContent = "Cargando…";
                createDialog.setAttribute("aria-label", control.title || control.textContent.trim());
                createDialog.showModal();
                $[action]();
                return;
            }
            if (forms[action] && !root.querySelector(forms[action])?.classList.contains("open")) {
                formOrigins.set(forms[action], control);
            }
            const closing = action === "CloseAlumnoForm" ? "#usuarioform" :
                action === "CloseDocenteForm" ? "#docenteform" : forms[action];
            if (closing && root.querySelector(closing)?.classList.contains("open") &&
                /^Cancelar/i.test(control.textContent.trim())) {
                const target = formOrigins.get(closing);
                requestAnimationFrame(() => (target?.isConnected ? target : title).focus());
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
        events.on("ajaxSend.atAdmin", function (event, xhr, settings) {
            if (!root.isConnected) return;
            const action = actionName(settings);
            if (!writes.test(action) && !reads.test(action)) return;
            if (!requests.size) {
                batchMessage = "";
                delete status.dataset.error;
            }
            requests.set(xhr, action);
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
            if (xhr.status >= 400 || xhr.status === 0) {
                if (createDialog.open && forms[action]) loading.textContent = "No se pudo cargar el formulario.";
                batchMessage = "No se pudo completar la operación. Intenta nuevamente.";
                status.dataset.error = "true";
            } else if (writes.test(action) && !status.dataset.error) {
                batchMessage = "Solicitud completada.";
            }
            if (forms[action] && xhr.status === 200) {
                const form = root.querySelector(forms[action]);
                requestAnimationFrame(() => {
                    if (!form?.isConnected) return;
                    if (createDialog.contains(form)) {
                        loading.textContent = form.querySelector("input,select") ? "" : "No se pudo cargar el formulario.";
                    }
                    decorate(form);
                    const field = form.querySelector('input:not([type="hidden"]), select');
                    if (field?.getClientRects().length) field.focus();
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
