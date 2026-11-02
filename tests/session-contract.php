<?php

putenv('VALK_SESSION_IDLE_TIMEOUT=1');
define('Gate', 'SessionContract');

session_save_path(sys_get_temp_dir());
session_id('valk-session-contract-' . bin2hex(random_bytes(8)));
session_start();

require getcwd() . '/valk/tools/tSesion.php';

$firstToken = CsrfToken();
if (strlen($firstToken) !== 64 || !ctype_xdigit($firstToken)) {
    fwrite(STDERR, "El token CSRF no tiene el formato esperado.\n");
    exit(1);
}

if (!ValidaCsrfToken($firstToken) || ValidaCsrfToken('token-invalido')) {
    fwrite(STDERR, "La validación CSRF no discrimina tokens.\n");
    exit(1);
}

SetSesion('idusuario', 123);
SetSesion('perfil', 'alumno');
SetSesion('last_activity', time() - 2);

if (ValidaSesion() !== 0) {
    fwrite(STDERR, "La sesión vencida continuó autenticada.\n");
    exit(1);
}

if (Sesion('idusuario') != '0') {
    fwrite(STDERR, "La sesión vencida conservó la identidad.\n");
    exit(1);
}

if (CsrfToken() === $firstToken) {
    fwrite(STDERR, "El token CSRF no rotó al invalidar la sesión.\n");
    exit(1);
}

echo "Contratos de sesión y CSRF: OK\n";
