(function ($) {
    "use strict";

    /** Nombre de la acción Valk de una petición, o "" si no lo es. */
    $.AltoTabancuraAccion = function (settings) {
        if (typeof settings.data !== "string") return "";
        const value = new URLSearchParams(settings.data).get("rawdata");
        if (!value) return "";
        try {
            return /<njong>valk<alvax>([^<]+)/.exec(decodeURIComponent($.base64.decode(value)))?.[1] || "";
        } catch (error) {
            return "";
        }
    };

    // Mientras haya peticiones en curso la pantalla completa queda bloqueada:
    // ni el menú ni el teclado pueden iniciar otra.
    const loading = document.getElementById("at-loading");
    const pending = new Set();
    function updateLoading() {
        const up = pending.size > 0;
        if (up === loading.classList.contains("up")) return;
        loading.classList.toggle("up", up);
        // La capa superior del navegador la deja también sobre los diálogos abiertos.
        if (up) loading.showPopover?.();
        else loading.hidePopover?.();
    }
    $(document).on("ajaxSend.atLoading", function (event, xhr, settings) {
        if ($.AltoTabancuraAccion(settings) === "HeartBeat") return;
        pending.add(xhr);
        updateLoading();
    }).on("ajaxComplete.atLoading", function (event, xhr) {
        pending.delete(xhr);
        updateLoading();
    });
    // Si falla el código que procesa una respuesta, jQuery no avisa que terminó.
    window.addEventListener("error", function () {
        pending.forEach(xhr => { if (xhr.readyState === 4) pending.delete(xhr); });
        updateLoading();
    });
    // Un diálogo abierto deja inerte la capa y el teclado no pasa por ella: se detienen aquí.
    ["pointerdown", "mousedown", "click", "dblclick", "keydown", "keypress", "keyup"].forEach(function (type) {
        window.addEventListener(type, function (event) {
            if (!pending.size || !event.isTrusted) return;
            // Se conservan los atajos del navegador, como recargar.
            if (event.key && (/^F\d+$/.test(event.key) ||
                ((event.ctrlKey || event.metaKey || event.altKey) && !/^(Enter| )$/.test(event.key)))) return;
            event.preventDefault();
            event.stopImmediatePropagation();
        }, true);
    });

    // Observe the request sent synchronously by the existing Valk action.
    // Its payload, callbacks and download behavior remain owned by Valk.
    function observeAction(button, status, pending, action, onSuccess, error) {
        if (button.getAttribute("aria-disabled") === "true") {
            return;
        }
        let request;
        const documentEvents = $(document);
        const capture = function (event, xhr) {
            request = xhr;
        };
        button.setAttribute("aria-disabled", "true");
        status.textContent = pending;
        documentEvents.one("ajaxSend.altoTabancura", capture);
        try {
            action();
        } finally {
            documentEvents.off("ajaxSend.altoTabancura", capture);
            if (!request) {
                button.removeAttribute("aria-disabled");
                status.textContent = error;
            }
        }
        if (request) {
            request.done(function () {
                status.textContent = onSuccess();
            }).fail(function () {
                status.textContent = error;
            }).always(function () {
                button.removeAttribute("aria-disabled");
            });
        }
    }

    $.AltoTabancuraLogin = function () {
        const form = document.getElementById("form_login");
        const button = form.querySelector("#submit_login");
        const errors = form.querySelector("#error_login");
        const fields = form.querySelectorAll("#user_login, #pass_login");
        if (button.getAttribute("aria-disabled") === "true") {
            return;
        }
        fields.forEach(function (field) {
            field.removeAttribute("aria-invalid");
        });
        observeAction(button, form.querySelector("#at-login-status"), "Ingresando…", function () {
            $.Autentificar();
        }, function () {
            if (errors.textContent.trim()) {
                fields.forEach(function (field) {
                    field.setAttribute("aria-invalid", "true");
                });
            }
            return "";
        }, "No fue posible conectar con el sistema. Intenta nuevamente.");
    };

    $.AltoTabancuraDescargar = function (button, studentId) {
        const status = document.getElementById("at-download-status");
        observeAction(button, status, "Preparando certificado…", function () {
            $.GenerarCertificado(studentId);
        }, function () {
            return "Descarga iniciada.";
        }, "No fue posible preparar el certificado. Intenta nuevamente.");
    };
    $.AltoTabancuraDescargarSeleccion = function (button, formatTable) {
        const status = document.getElementById("at-teacher-download");
        observeAction(button, status, "Preparando certificados…", function () {
            if (formatTable) {
                $.GenerarCertificadoTabla();
            } else {
                $.GenerarMultiplesCertificados();
            }
        }, function () {
            return "Descarga iniciada.";
        }, "No fue posible preparar la descarga. Intenta nuevamente.");
    };
})(jQuery);

// Un disparador data-at-dialog-open identifica el <dialog> por su id.
// El consumidor puede preparar su contenido al recibir at:dialog-open.
document.addEventListener('click', function (event) {
    const trigger = event.target.closest('[data-at-dialog-open]');
    if (trigger) {
        const dialog = document.getElementById(trigger.dataset.atDialogOpen);
        if (dialog instanceof HTMLDialogElement && !dialog.open) {
            dialog.showModal();
            dialog.dispatchEvent(new Event('at:dialog-open'));
        }
        return;
    }
    const dialog = event.target.closest('dialog.at-dialog');
    if (!dialog) return;
    if (event.target.closest('[data-at-dialog-close]')) {
        dialog.close();
    } else if (event.target === dialog) {
        const r = dialog.getBoundingClientRect();
        if (event.clientX < r.left || event.clientX > r.right || event.clientY < r.top || event.clientY > r.bottom) dialog.close();
    }
});

(function () {
    const button = document.getElementById('at-back-to-top');
    function updateVisibility() {
        button.hidden = window.scrollY <= 0;
    }
    window.addEventListener('scroll', updateVisibility, { passive: true });
    window.addEventListener('pageshow', updateVisibility);
    updateVisibility();
})();
