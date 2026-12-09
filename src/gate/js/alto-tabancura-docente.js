(function ($) {
    "use strict";

    $.AltoTabancuraDocente = function () {
        const view = $("#docentes.at-teacher");
        const results = view.find("#resultsrow");
        const status = view.find("#at-teacher-status");
        let applied;
        let busy = false;

        function request(action, data) {
            return $.ajax({data: $.RawData(action, data || {})});
        }

        function filterState(key, value) {
            const element = view.find("#filtros_data [data-tipo='" + key + "']");
            return value === undefined ? element.attr("data-valor") : element.attr("data-valor", value);
        }

        function updateSelection() {
            const choices = results.find("#resultstable .check_usuario");
            const count = choices.filter(":checked").length;
            const all = results.find("#todos");
            all.prop({
                checked: count > 0 && count === choices.length,
                indeterminate: count > 0 && count < choices.length,
                disabled: choices.length === 0
            });
            results.find("#at-teacher-count").text(count + (count === 1 ? " seleccionado" : " seleccionados"));
            results.find("#topbar .rightrow").prop("hidden", count === 0);
            results.find("#certificado_button").text(count === 1 ? "Descargar certificado" : "Descargar certificados");
            results.find("#certificado_masivo_button").prop("hidden", count < 6);
            results.find("#at-teacher-min").prop("hidden", count >= 6);
        }

        function search(moveFocus = false) {
            if (busy) return;
            busy = true;
            view.find(":submit").attr("aria-disabled", "true");
            results.empty().attr("aria-busy", "true");
            status.text("Buscando alumnos…");
            function finish() {
                busy = false;
                results.removeAttr("aria-busy");
                view.find(":submit").removeAttr("aria-disabled");
                if (moveFocus) status.trigger("focus");
            }
            request("LoadResultadosPaginado", applied).done(function (html) {
                results.html(html);
                const count = results.find("#resultstable tbody .check_usuario").length;
                if (count === 0) {
                    results.find("#topbar, #resultstable").prop("hidden", true);
                    status.text("No se encontraron alumnos con los filtros aplicados.");
                } else {
                    status.text(count === 1 ? "1 alumno en esta página." : count + " alumnos en esta página.");
                    updateSelection();
                }
                request("LoadPaginacion", applied).done(function (navigation) {
                    results.find("#paginacion").html(navigation);
                }).fail(function () {
                    status.text("Se cargaron los resultados, pero falló la paginación. Vuelve a buscar.");
                }).always(finish);
            }).fail(function () {
                status.text("No se pudieron cargar los alumnos. Intenta nuevamente.");
                finish();
            });
        }

        view.on("submit", ".at-teacher-filter", function (event) {
            event.preventDefault();
            if (busy) return;
            const form = new FormData(this);
            const filters = {};
            for (const key of ["sede", "carrera", "fechavacunadesde", "fechavacunahasta"]) {
                filters[key] = form.get(key) || "";
                filterState(key, filters[key]);
            }
            applied = {
                busqueda: form.get("alumno").trim(),
                iduniversidad: filterState("universidad"),
                idsede: filters.sede,
                idcarrera: filters.carrera,
                fechavacunadesde: filters.fechavacunadesde,
                fechavacunahasta: filters.fechavacunahasta,
                numeropagina: 1,
                tamanopagina: filterState("tamanopagina"),
                orderby: filterState("orderby")
            };
            filterState("numeropagina", 1);
            search();
        });
        view.on("change", "[data-teacher-size]", function () {
            if (busy) return;
            applied.tamanopagina = this.value;
            applied.numeropagina = 1;
            filterState("tamanopagina", this.value);
            filterState("numeropagina", 1);
            search(true);
        });
        view.on("click", "[data-teacher-page]", function () {
            if (busy) return;
            applied.numeropagina = Number(this.dataset.teacherPage);
            filterState("numeropagina", applied.numeropagina);
            search(true);
        });
        view.on("change", "#todos", function () {
            results.find("#resultstable .check_usuario").prop("checked", this.checked);
            updateSelection();
        });
        view.on("change", ".check_usuario", updateSelection);
        view.on("click", "#certificado_button", function () {
            $.AltoTabancuraDescargarSeleccion(this, false);
        });
        view.on("click", "#certificado_masivo_button", function () {
            $.AltoTabancuraDescargarSeleccion(this, true);
        });

        request("LoadSidebar").done(function (html) {
            view.find("#sidebar").html(html);
        }).fail(function () {
            status.text("No se pudieron cargar los filtros. Vuelve a abrir el portal docente.");
        });
    };
})(jQuery);
