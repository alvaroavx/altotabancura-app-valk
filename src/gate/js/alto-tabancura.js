(function ($) {
    "use strict";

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
