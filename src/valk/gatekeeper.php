<?php

function ValkGateError($status, $message)
{
    http_response_code($status);
    header('Content-Type: text/plain; charset=UTF-8');
    if (function_exists('CsrfToken')) {
        header('X-Valk-CSRF-Token: '.CsrfToken());
    }
    echo $message;
}

require_once(constant('Root_Fisica').constant('File_Class'));
require_once(constant('Root_Fisica').constant('Root_Valk').'action-registry.php');

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    ValkGateError(400, 'Solicitud inválida.');
    return;
}

$raw_data = null;
if(isset($_POST['rawdata'])){
    $Origen = str_replace(' ','+',$_POST['rawdata']);
    $raw_data = DecodePost($Origen);
}
elseif(isset($_POST['rawestdata'])){
    $Origen = $_POST['rawestdata'];
    $raw_data = TranscodePost($Origen);
}

if (!is_array($raw_data) || !isset($raw_data['valk']) || !is_string($raw_data['valk'])) {
    ValkGateError(400, 'Solicitud inválida.');
    return;
}
foreach($Ro as $ro_i){
	$FileRo = constant('Root_Fisica').constant('Root_Ro').constant('Prefix_Ro').$ro_i.'.php';
	if(file_exists($FileRo)){
		require_once($FileRo);
	}
}
foreach($Construct as $co){
	$FileAlfa = constant('Root_Fisica').constant('Root_Alfa').constant('Prefix_Alfa').$co.'.php';
	$FileOmega = constant('Root_Fisica').constant('Root_Omega').constant('Prefix_Omega').$co.'.php';
	$FileAO = constant('Root_Fisica').constant('Root_Omega').$co.'.php';
	if(file_exists($FileAlfa) && Sesion('admin')){
		require_once($FileAlfa);
	}
	if(file_exists($FileOmega)){
		require_once($FileOmega);
	}
	if(file_exists($FileAO)){
		require_once($FileAO);
	}
}
$actionsFile = constant('Root_Fisica').constant('Root_Gate').'actions.php';
if (!is_file($actionsFile)) {
    ValkGateError(500, 'El servicio no está disponible.');
    return;
}

try {
    $registry = new ValkActionRegistry(require $actionsFile);
    $action = $registry->resolve($raw_data['valk']);
} catch (Throwable $error) {
    ValkGateError(500, 'El servicio no está disponible.');
    return;
}

if ($action === null) {
    ValkGateError(404, 'Acción no disponible.');
    return;
}

if ($action['method'] !== ($_SERVER['REQUEST_METHOD'] ?? '')) {
    ValkGateError(400, 'Solicitud inválida.');
    return;
}

foreach ($action['required'] as $parameter) {
    if (!array_key_exists($parameter, $raw_data)) {
        ValkGateError(400, 'Solicitud inválida.');
        return;
    }
}

$authenticated = ValidaSesion() === 1;
if ($action['access'] !== 'public' && !$authenticated) {
    ValkGateError(401, 'Autenticación requerida.');
    return;
}

if ($action['access'] === 'admin' && Sesion('perfil') !== 'admin') {
    ValkGateError(403, 'Acceso denegado.');
    return;
}

if (!empty($action['profiles']) && !in_array(Sesion('perfil'), $action['profiles'], true)) {
    ValkGateError(403, 'Acceso denegado.');
    return;
}

if ($action['csrf']) {
    $csrfToken = isset($_SERVER['HTTP_X_VALK_CSRF_TOKEN'])
        ? (string) $_SERVER['HTTP_X_VALK_CSRF_TOKEN']
        : '';
    if (!ValidaCsrfToken($csrfToken)) {
        ValkGateError(403, 'Acceso denegado.');
        return;
    }
}

if ($action['authorizer'] !== null) {
    if (!is_callable($action['authorizer'])) {
        ValkGateError(500, 'El servicio no está disponible.');
        return;
    }
    $authorization = call_user_func($action['authorizer'], $raw_data);
    if ($authorization !== true) {
        $status = is_array($authorization) && in_array(($authorization['status'] ?? 0), [400, 403, 404], true)
            ? $authorization['status']
            : 403;
        ValkGateError($status, $status === 400 ? 'Solicitud inválida.' : 'Acceso denegado.');
        return;
    }
}

if (!is_callable($action['callable'])) {
    ValkGateError(500, 'El servicio no está disponible.');
    return;
}

$Variable = $raw_data;
$raw_data['Manifest'] = $Manifest;
$raw_data['Var'] = $Var;
unset($Variable['valk'],$Variable['fact'],$Variable['edward'],$Variable['load'],$Variable['idload']);
if(constant('Entorno_Developer') && !empty($raw_data['edward'])){
	Edward($raw_data['valk'], $Variable);
}
// Las lecturas no escriben en la sesión: liberarla permite atender en paralelo
// las peticiones simultáneas de una misma pantalla, que si no esperan en fila.
if (!$action['csrf'] && preg_match('/^(?:Load|Vista|SedeGuia|UserMessage|AddVaccine)/', $raw_data['valk'])) {
    CsrfToken();
    session_write_close();
}
ob_start();
try {
    call_user_func($action['callable'], $raw_data);
    $output = ob_get_clean();
} catch (Throwable $error) {
    ob_end_clean();
    $detail = sprintf('%s: %s en %s:%d', get_class($error), $error->getMessage(),
        basename($error->getFile()), $error->getLine());
    error_log('[Valk] '.$raw_data['valk'].': '.$detail);
    // Solo el perfil administrador recibe el detalle técnico para diagnóstico.
    ValkGateError(500, 'No fue posible completar la operación.'
        .(Sesion('perfil') === 'admin' ? ' Detalle: '.$detail : ''));
    return;
}
header('X-Valk-CSRF-Token: '.CsrfToken());
echo ValkComprimir($output);
