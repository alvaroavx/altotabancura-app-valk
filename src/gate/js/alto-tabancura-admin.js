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

    function actionName(settings) {
        if (typeof settings.data !== "string") return "";
        const value = new URLSearchParams(settings.data).get("rawdata");
        if (!value) return "";
        try {
            return /<njong>valk<alvax>([^<]+)/.exec(decodeURIComponent($.base64.decode(value)))?.[1] || "";
        } catch (error) {
            return "";
        }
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

        function setMenuOpen(open) {
            if (!open && menu.contains(document.activeElement)) toggle.focus();
            root.dataset.menuOpen = String(open);
            menu.hidden = !open;
            menu.inert = !open;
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
            decorate(sidebar);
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
