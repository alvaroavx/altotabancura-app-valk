<?php
require_once __DIR__ . '/runtime-config.php';
if (session_status() !== PHP_SESSION_ACTIVE) {
    $https = (!empty($_SERVER['HTTPS']) && strtolower((string) $_SERVER['HTTPS']) !== 'off')
        || (isset($_SERVER['SERVER_PORT']) && (int) $_SERVER['SERVER_PORT'] === 443)
        || (isset($_SERVER['HTTP_X_FORWARDED_PROTO']) && strtolower((string) $_SERVER['HTTP_X_FORWARDED_PROTO']) === 'https');
    $secureOverride = getenv('VALK_SESSION_COOKIE_SECURE');
    $secureCookie = $secureOverride === false || $secureOverride === ''
        ? $https
        : filter_var($secureOverride, FILTER_VALIDATE_BOOLEAN);

    ini_set('session.use_strict_mode', '1');
    ini_set('session.use_only_cookies', '1');
    session_set_cookie_params([
        'lifetime' => 0,
        'path' => '/',
        'secure' => $secureCookie,
        'httponly' => true,
        'samesite' => 'Lax',
    ]);
    session_start();
}
/**********************************************************************************************************************/
if(isset($_SERVER['APPL_PHYSICAL_PATH'])){
	define('Root_Fisica', rtrim($_SERVER['APPL_PHYSICAL_PATH'], '/\\') . '/');
	define('WebServer','IIS');
}
else{
	$DocumentRoot = isset($_SERVER['CONTEXT_DOCUMENT_ROOT']) && $_SERVER['CONTEXT_DOCUMENT_ROOT'] !== ''
		? $_SERVER['CONTEXT_DOCUMENT_ROOT']
		: $_SERVER['DOCUMENT_ROOT'];
	define('Root_Fisica', rtrim($DocumentRoot, '/\\').'/');
	define('WebServer','APACHE');
}
define('Root_Valk','valk/');
define('File_Constants',constant('Root_Valk').'constants.php');
define('File_Tools', constant('Root_Valk').'tools.php');
/**********************************************************************************************************************/
require_once(constant('Root_Fisica').constant('File_Constants'));
require_once(constant('Root_Fisica').constant('File_Tools'));
Params($Constants);
require_once(constant('Root_Fisica').constant('File_Preloader'));
Params($Manifest);
Params($Var);
Params($Keys);
require_once(constant('Root_Fisica').constant('File_Wiss'));

require_once(constant('Root_Fisica').constant('File_Valk'));
/**********************************************************************************************************************/
date_default_timezone_set(constant("TimeZone"));
error_reporting((constant("Entorno_Error")) ? E_ALL : 0);
ini_set('display_errors', constant("Entorno_Error"));
/**********************************************************************************************************************/
$Wiss = new Wiss();
