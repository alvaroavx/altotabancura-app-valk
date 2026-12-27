/**
 * Recorrido guiado del portal de administración, solo para escritorio.
 * Muestra las pantallas reales: cambia de sección, carga la lista y abre formularios, pero nunca guarda.
 */
(function ($) {
    "use strict";

    const desktop = window.matchMedia("(min-width: 57.01rem)");
    const rows = table => [table + " thead", table + " tbody tr:nth-child(-n+3)"];

    /*
     * view: sección que se muestra. target: lo que se destaca; sin target, la tarjeta va al centro.
     * list: necesita la lista de alumnos. mark: marca el primer alumno. form: formulario que se abre.
     */
    const catalog = (view, table, title, text) => ({
        view, title, text, target: [".at-admin-heading", "#" + table + "_filter", ...rows("#" + table)]
    });
    const steps = [
        { title: "Te mostramos cómo usar el portal",
            text: "Recorreremos cada sección y lo que puedes hacer en ella. Es solo una demostración: no se guardará ningún cambio. Puedes salir cuando quieras y volver a verla desde Cómo usar el portal, en el menú." },
        { target: [".at-admin-nav", ".at-admin-help"], title: "Todo parte en el menú lateral",
            text: "En Personas administras alumnos y docentes. En Catálogos, las universidades, sedes, carreras y vacunas que se usan en sus fichas." },
        { target: ["#at-admin-menu-toggle"], title: "Más espacio para trabajar",
            text: "Este botón contrae el menú y deja solo los iconos. Vuelve a presionarlo para verlo completo." },

        { view: "alumnos", target: ["[data-create-view=alumnos]"], title: "Crea nuevos alumnos",
            text: "Desde aquí agregas un alumno. En cada sección, el botón para crear está en este mismo lugar." },
        { view: "alumnos", form: "nuevo", target: ["#at-admin-create"], title: "Completa sus datos",
            text: "Al crearlo, el alumno ya puede ingresar: su usuario es el RUT sin puntos ni dígito verificador, y su contraseña, los primeros cuatro dígitos. Si sales con datos sin guardar, el portal te avisa." },
        { view: "alumnos", target: ["#sidebar .at-admin-field:has(#alumno)", "#sidebar .button.filter"], title: "Busca un alumno",
            text: "Escribe su nombre, apellido o RUT y presiona Enter o Aplicar filtros. Si lo dejas vacío, verás a todos." },
        { view: "alumnos", target: [".at-admin-filter-trigger"], title: "Filtra la lista",
            text: "Elige una universidad, una sede, una carrera o las fechas de vacunación. Puedes combinarlos entre sí y con la búsqueda. Eliminar filtros los quita todos." },
        { view: "alumnos", list: true, target: rows("#resultstable"), title: "Revisa los resultados",
            text: "Presiona el título de una columna para ordenar por ella; si lo presionas otra vez, se invierte el orden." },
        { view: "alumnos", list: true, target: ["#resultsrow .paginas"], title: "Avanza entre las páginas",
            text: "Usa los números o escribe una página en Ir a. Sobre la tabla puedes elegir cuántos registros ver a la vez." },
        { view: "alumnos", list: true, mark: true, target: ["#topbar", "#resultstable tbody tr:first-child"], title: "Descarga varios certificados",
            text: "Marca a los alumnos que necesites o usa Seleccionar todos para la página completa. Descargar certificados los reúne en un solo PDF. Si marcas más de cinco, también puedes bajarlos en Formato tabla." },
        { view: "alumnos", list: true, target: ["#resultstable tbody tr:first-child .usuariobotones"], title: "Abre la ficha de un alumno",
            text: "Editar abre sus datos y Vacunas va directo a sus dosis. Ambos abren la misma ficha." },
        { view: "alumnos", list: true, form: "datos", target: ["#at-admin-create"], title: "Edita sus datos",
            text: "Corrige lo que necesites y presiona Guardar. PDF descarga su certificado y Eliminar borra al alumno, siempre pidiendo confirmación antes." },
        { view: "alumnos", list: true, form: "vacunas", target: ["#at-admin-create"], title: "Registra sus vacunas",
            text: "Agrega una dosis, indica su número, vacuna y fecha, y presiona Guardar. El botón rojo elimina esa dosis de inmediato, después de que confirmes." },

        catalog("docentes", "docentetable", "Administra a los docentes",
            "Crea sus cuentas, búscalos con el filtro de la tabla, edítalos o elimínalos. Los docentes consultan a los alumnos de su institución y descargan sus certificados."),
        { view: "docentes", form: "docente", target: ["#at-admin-create"], title: "Crea la cuenta de un docente",
            text: "Define su usuario, su contraseña y su institución. Si la olvida, edita su ficha y escribe una nueva; si no tocas ese campo, se mantiene la actual." },
        catalog("universidades", "universidadtable", "Universidades",
            "Es la base de los demás datos: cada sede pertenece a una universidad. Usos indica cuántos registros dependen de cada una."),
        { view: "universidades", target: ["#universidadtable tbody tr:first-child .formbotones.view"], title: "Edita o elimina",
            text: "Funciona igual en todos los catálogos. Si Eliminar está en gris, el registro está en uso y no se puede borrar; pasa el mouse por encima para ver el motivo." },
        catalog("sedes", "sedetable", "Sedes", "Crea las sedes de cada universidad. Son las que luego eliges en la ficha de alumnos y docentes."),
        catalog("carreras", "carrerastable", "Carreras", "Mantén aquí las carreras que se asignan a los alumnos y que usas para filtrar."),
        catalog("vacunas", "vacunastable", "Vacunas", "Agrega las vacunas con su lote. Las que crees aquí quedan disponibles al registrar dosis en la ficha del alumno."),

        { target: ["#userpanel"], title: "Tu cuenta", text: "Aquí ves con qué cuenta ingresaste. Al terminar, presiona Cerrar sesión, sobre todo si compartes el computador." },
        { target: ["#at-admin-tour-start"], title: "¡Listo, ya conoces el portal!",
            text: "Si tienes dudas, vuelve a ver este recorrido cuando quieras desde aquí." }
    ];

    const visible = element => element.getClientRects().length > 0;
    const frame = () => new Promise(resolve => requestAnimationFrame(resolve));

    /** Espera a que terminen las cargas y el portal prepare lo que llegó. */
    async function idle() {
        const limit = Date.now() + 20000;
        do {
            await new Promise(resolve => setTimeout(resolve, 40));
        } while ($.active && Date.now() < limit);
        await frame();
        await frame();
    }

    let running = false;
    function start(trigger) {
        const root = document.querySelector(".at-admin");
        if (running || !root || !desktop.matches) return;
        running = true;

        const formDialog = root.querySelector("#at-admin-create");
        const toggle = root.querySelector("#at-admin-menu-toggle");
        const navButton = view => root.querySelector(".at-admin-nav [data-admin-view=" + view + "]");
        const initial = {
            view: root.dataset.adminView, menu: root.dataset.menuOpen,
            list: Boolean(root.querySelector("#resultstable")), scroll: window.scrollY
        };
        let current = 0;
        let form = "";
        let marked;
        let busy = false;
        let ended = false;

        const dialog = document.createElement("dialog");
        dialog.id = "at-admin-tour";
        dialog.setAttribute("aria-labelledby", "at-admin-tour-title");
        dialog.setAttribute("aria-describedby", "at-admin-tour-text");
        dialog.innerHTML = '<div class="at-admin-tour-hole"></div><div class="at-admin-tour-card">' +
            '<div class="at-admin-tour-top"><span class="at-admin-tour-step"></span>' +
            '<button type="button" class="at-admin-tour-skip" title="Salir y volver a donde estabas">Saltar tutorial</button></div>' +
            '<div aria-live="polite"><h2 id="at-admin-tour-title"></h2><p id="at-admin-tour-text"></p></div>' +
            '<div class="at-admin-tour-actions"><button type="button" class="adminbtn" data-tour="back" title="Volver al paso anterior">Anterior</button>' +
            '<button type="button" class="adminbtn success" data-tour="next" title="Ir al paso siguiente">Siguiente</button></div></div>';
        root.append(dialog);
        const hole = dialog.querySelector(".at-admin-tour-hole");
        const card = dialog.querySelector(".at-admin-tour-card");
        const back = dialog.querySelector("[data-tour=back]");
        const next = dialog.querySelector("[data-tour=next]");
        const skip = dialog.querySelector(".at-admin-tour-skip");

        function targets() {
            return (steps[current].target || []).flatMap(selector => Array.from(root.ownerDocument.querySelectorAll(selector))).filter(visible);
        }
        function bounds(elements) {
            const boxes = elements.map(element => element.getBoundingClientRect());
            return {
                left: Math.min(...boxes.map(box => box.left)), top: Math.min(...boxes.map(box => box.top)),
                right: Math.max(...boxes.map(box => box.right)), bottom: Math.max(...boxes.map(box => box.bottom))
            };
        }

        /** Ubica el foco y la tarjeta: al lado de lo destacado si cabe; si no, abajo o arriba. */
        function place() {
            const width = document.documentElement.clientWidth;
            const height = window.innerHeight;
            const elements = targets();
            const size = { width: card.offsetWidth, height: card.offsetHeight };
            const clamp = (value, max) => Math.max(16, Math.min(value, max - 16));
            let left = (width - size.width) / 2;
            let top = (height - size.height) / 2;
            dialog.classList.toggle("at-admin-tour-centered", !elements.length);
            if (elements.length) {
                const box = bounds(elements);
                const area = {
                    left: Math.max(box.left - 6, 4), top: Math.max(box.top - 6, 4),
                    right: Math.min(box.right + 6, width - 4), bottom: Math.min(box.bottom + 6, height - 4)
                };
                Object.assign(hole.style, {
                    left: area.left + "px", top: area.top + "px",
                    width: Math.max(area.right - area.left, 0) + "px", height: Math.max(area.bottom - area.top, 0) + "px"
                });
                const gap = 16;
                if (width - area.right >= size.width + gap * 2) {
                    left = area.right + gap;
                    top = area.top;
                } else if (height - area.bottom >= size.height + gap * 2) {
                    left = area.left;
                    top = area.bottom + gap;
                } else if (area.top >= size.height + gap * 2) {
                    left = area.left;
                    top = area.top - gap - size.height;
                } else if (area.left >= size.width + gap * 2) {
                    left = area.left - gap - size.width;
                    top = area.top;
                } else {
                    left = width;
                    top = height;
                }
            }
            card.style.left = clamp(left, width - size.width) + "px";
            card.style.top = clamp(top, height - size.height) + "px";
        }

        function reveal() {
            const elements = targets();
            if (!elements.length || form) return;
            const box = bounds(elements);
            // Deja espacio para la tarjeta bajo lo destacado.
            const needed = box.bottom - box.top + card.offsetHeight + 40;
            const start = window.innerHeight > needed ? (window.innerHeight - needed) / 2 : 16;
            if (box.top < 16 || box.bottom + card.offsetHeight + 40 > window.innerHeight) window.scrollBy({ top: box.top - start, behavior: "instant" });
        }

        function closeForm() {
            form = "";
            if (formDialog?.open) formDialog.close();
        }
        function unmark() {
            if (marked?.isConnected && marked.checked) marked.click();
            marked = undefined;
        }
        async function showView(view) {
            if (root.dataset.adminView === view) return;
            navButton(view).click();
            await idle();
        }
        async function showList() {
            if (root.querySelector("#resultstable")) return;
            $.LoadResultadosPaginado();
            await idle();
        }
        async function openForm(name) {
            const record = name === "datos" || name === "vacunas";
            const opener = root.querySelector(record ? "#resultstable tbody [onclick^='$.LoadUsuario(']" :
                "[data-create-view=" + (name === "docente" ? "docentes" : "alumnos") + "]");
            if (!opener) return;
            if (!(record && (form === "datos" || form === "vacunas"))) {
                closeForm();
                // El cierre del formulario repone su panel en un evento posterior.
                await idle();
                opener.click();
                await idle();
            }
            if (record) formDialog.querySelector("#at-admin-tab-" + name)?.click();
            form = name;
            // Lo último en abrirse queda encima: se vuelve a abrir la guía sobre el formulario.
            if (dialog.open) dialog.close();
            if (!ended) dialog.showModal();
        }

        async function show(index) {
            if (busy || ended) return;
            busy = true;
            dialog.setAttribute("aria-busy", "true");
            const step = steps[index];
            try {
                if (!step.mark) unmark();
                if (form && !step.form) {
                    closeForm();
                    await idle();
                }
                if (step.view) await showView(step.view);
                if (step.list && !ended) await showList();
                if (step.form && !ended) await openForm(step.form);
                if (step.mark && !ended && !root.querySelector(".check_usuario:checked")) {
                    marked = root.querySelector(".check_usuario");
                    marked?.click();
                }
            } finally {
                busy = false;
                dialog.removeAttribute("aria-busy");
            }
            if (ended) {
                restore();
                return;
            }
            current = index;
            dialog.querySelector(".at-admin-tour-step").textContent = "Paso " + (index + 1) + " de " + steps.length;
            dialog.querySelector("h2").textContent = step.title;
            dialog.querySelector("p").textContent = step.text;
            const last = index === steps.length - 1;
            back.hidden = index === 0;
            skip.hidden = last;
            next.textContent = index === 0 ? "Comenzar" : last ? "Terminar" : "Siguiente";
            next.title = last ? "Cerrar el recorrido" : "Ir al paso siguiente";
            reveal();
            place();
            next.focus();
        }

        async function restore() {
            unmark();
            const hadForm = Boolean(form);
            closeForm();
            if (hadForm) await idle();
            if (root.isConnected) {
                await showView(initial.view);
                if (initial.list && initial.view === "alumnos") await showList();
                if (root.dataset.menuOpen !== initial.menu) toggle.click();
                window.scrollTo({ top: initial.scroll, behavior: "instant" });
                if (desktop.matches) trigger.focus({ preventScroll: true });
            }
            running = false;
        }
        function end() {
            if (ended) return;
            ended = true;
            window.removeEventListener("resize", onResize);
            window.removeEventListener("scroll", place, true);
            if (dialog.open) dialog.close();
            dialog.remove();
            // Si hay un paso cargando, él mismo repone la pantalla al terminar.
            if (!busy) restore();
        }
        function onResize() {
            if (desktop.matches) place();
            else end();
        }
        const move = step => {
            if (current + step >= steps.length) end();
            else if (current + step >= 0) show(current + step);
        };

        next.onclick = () => move(1);
        back.onclick = () => move(-1);
        skip.onclick = end;
        dialog.addEventListener("cancel", event => { event.preventDefault(); end(); });
        dialog.addEventListener("keydown", event => {
            // Las teclas son de la guía: el portal, detrás, no debe atenderlas.
            event.stopPropagation();
            if (event.key === "Escape") {
                event.preventDefault();
                end();
            } else if (event.key === "ArrowRight" || event.key === "ArrowLeft") {
                event.preventDefault();
                if (!event.repeat) move(event.key === "ArrowRight" ? 1 : -1);
            }
        });
        window.addEventListener("resize", onResize);
        window.addEventListener("scroll", place, true);

        if (initial.menu !== "true") toggle.click();
        dialog.showModal();
        show(0);
    }

    $(document).on("click", "#at-admin-tour-start", function () { start(this); });
})(jQuery);
