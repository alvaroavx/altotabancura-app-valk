<?php

/** Enrutador frontal de Valk. */
function AlphonseError($status = 404)
{
    http_response_code($status);
    header('Content-Type: text/plain; charset=UTF-8');
    echo $status === 400 ? 'Solicitud inválida.' : ($status === 401 ? 'Autenticación requerida.' : 'Recurso no disponible.');
    exit();
}

function AlphonseStripPrefix($path, $prefix)
{
    $prefix = '/' . trim((string) $prefix, '/');
    if ($prefix !== '/' && strncasecmp($path, $prefix, strlen($prefix)) === 0) {
        $next = substr($path, strlen($prefix), 1);
        if ($next === '' || $next === '/') {
            return substr($path, strlen($prefix)) ?: '/';
        }
    }
    return $path;
}

function AlphonseContainedFile($root, $relativePath)
{
    $rootPath = realpath($root);
    if ($rootPath === false || strpos($relativePath, "\0") !== false || strpos($relativePath, '\\') !== false) {
        return false;
    }
    $candidate = realpath($rootPath . DIRECTORY_SEPARATOR . ltrim($relativePath, '/'));
    if ($candidate === false || !is_file($candidate)) {
        return false;
    }
    $rootPrefix = rtrim($rootPath, DIRECTORY_SEPARATOR) . DIRECTORY_SEPARATOR;
    return strncmp($candidate, $rootPrefix, strlen($rootPrefix)) === 0 ? $candidate : false;
}

function AlphonseServeFile($file, $downloadName = '')
{
    $extension = strtolower(pathinfo($file, PATHINFO_EXTENSION));
    $mimeTypes = [
        'bm' => 'image/bmp', 'bmp' => 'image/bmp',
        'css' => 'text/css; charset=UTF-8', 'gif' => 'image/gif',
        'jpeg' => 'image/jpeg', 'jpg' => 'image/jpeg',
        'mjpg' => 'video/x-motion-jpeg', 'png' => 'image/png',
        'pdf' => 'application/pdf', 'js' => 'application/javascript; charset=UTF-8',
        'ico' => 'image/x-icon', 'svg' => 'image/svg+xml',
        'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        'woff2' => 'font/woff2',
    ];
    if (!isset($mimeTypes[$extension])) {
        AlphonseError(404);
    }
    // Un archivo no necesita la sesión: no hacer esperar al resto de la pantalla.
    session_write_close();
    header('Content-Type: ' . $mimeTypes[$extension]);
    if ($downloadName !== '') {
        header('Content-Disposition: attachment; filename="' . basename($downloadName) . '"');
        header('Content-Transfer-Encoding: binary');
    } else {
        $modified = filemtime($file);
        header('Last-Modified: ' . gmdate('r', $modified));
        header('Cache-Control: public, max-age=31536000');
        $etag = '"' . md5($modified . $file) . '"';
        header('Etag: ' . $etag);
        header('Pragma:');
        if (strpos($_SERVER['HTTP_IF_NONE_MATCH'] ?? '', $etag) !== false) {
            http_response_code(304);
            exit();
        }
        if ($extension === 'js' || $extension === 'css') {
            echo ValkComprimir((string) file_get_contents($file));
            exit();
        }
    }
    readfile($file);
    exit();
}

$requestPath = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH);
if (!is_string($requestPath)) {
    AlphonseError(400);
}
$Url = rawurldecode($requestPath);
$Url = AlphonseStripPrefix($Url, constant('Prefix_Fisico'));
$Url = AlphonseStripPrefix($Url, strtolower(constant('Gate')));
$Url = '/' . ltrim($Url, '/');

if (strpos($Url, "\0") !== false || strpos($Url, '\\') !== false || preg_match('~(?:^|/)\.\.(?:/|$)~', $Url)) {
    AlphonseError(404);
}
if (in_array(strtolower($Url), ['/test.php', '/valk/test.php', '/log.txt'], true)) {
    AlphonseError(404);
}

$root = constant('Root_Fisica');
$staticFile = false;
if (preg_match('~^/' . preg_quote(constant('Prefix_Cache'), '~') . '/(.+\.(?:js|css))$~i', $Url, $matches)) {
    $staticFile = AlphonseContainedFile($root . constant('Root_Cache'), $matches[1]);
} elseif (preg_match('~^/res/alto-tabancura/(inter|heebo)\.woff2$~', $Url, $matches)) {
    $staticFile = AlphonseContainedFile($root . 'res/alto-tabancura', $matches[1] . '.woff2');
} elseif (preg_match('~^/(res|static)/(.+\.(?:png|bmp|jpe?g|svg|ico|gif|mjpg))$~i', $Url, $matches)) {
    $staticFile = AlphonseContainedFile($root . $matches[1], $matches[2]);
} elseif (preg_match('~^/(valk/(?:js|css)|vendor|gate/(?:js|css))/(.+\.(?:js|css))$~i', $Url, $matches)) {
    $staticFile = AlphonseContainedFile($root . $matches[1], $matches[2]);
}
if ($staticFile !== false) {
    AlphonseServeFile($staticFile);
}

if (preg_match('~^/' . preg_quote(constant('Prefix_Out'), '~') . '/([a-f0-9]{32})\.pdf$~i', $Url, $matches)) {
    if (ValidaSesion() !== 1) {
        AlphonseError(401);
    }
    require_once($root . constant('File_Class'));
    $document = CertificateAuthorization::resolveDownload(strtolower($matches[1]));
    if ($document === null) {
        AlphonseError(404);
    }
    // Los certificados no se guardan en disco: se reconstruyen en memoria
    // para el mismo emisor. SQL ya autorizó el documento al actor.
    require_once($root . constant('Root_Omega') . constant('Prefix_Omega') . 'Usuario.php');
    require_once($root . constant('Root_Omega') . constant('Prefix_Omega') . 'Certificado.php');
    $remembered = CertificadoDocumentoRecordado(strtolower($matches[1]));
    if ($remembered === null || $remembered['tipo'] !== $document['DocumentType']) {
        AlphonseError(404);
    }
    try {
        $pdf = ConstruirCertificadoDocumento($remembered['usuarios'], $remembered['tipo']);
    } catch (Throwable $error) {
        error_log(sprintf('[Valk] Descarga de certificado: %s: %s en %s:%d',
            get_class($error), $error->getMessage(), basename($error->getFile()), $error->getLine()));
        AlphonseError(500);
    }
    header('Content-Type: application/pdf');
    header('Content-Disposition: attachment; filename="' . basename($document['DownloadName']) . '"');
    header('Content-Length: ' . strlen($pdf));
    header('Cache-Control: private, no-store');
    echo $pdf;
    exit();
}

if (preg_match('~^/' . preg_quote(constant('Prefix_Out'), '~') . '/([A-Za-z0-9._-]+\.xlsx)$~i', $Url, $matches)) {
    $outputFile = AlphonseContainedFile($root . constant('Root_Out'), $matches[1]);
    if ($outputFile === false) {
        AlphonseError(404);
    }
    AlphonseServeFile($outputFile, $matches[1]);
}

if (preg_match('~^/' . preg_quote(constant('Prefix_Out'), '~') . '/.+\.pdf$~i', $Url)) {
    AlphonseError(ValidaSesion() === 1 ? 404 : 401);
}

if ($Url === '/' . constant('Prefix_Gate')) {
    require $root . constant('File_Gatekeeper');
    exit();
}
if (preg_match('~^/' . preg_quote(constant('Prefix_Endpoint'), '~') . '/(.+)$~', $Url, $matches)) {
    $Codigo = encrypt_decrypt('decrypt', urldecode($matches[1]));
    if (!$Codigo) {
        AlphonseError(400);
    }
    require $root . constant('File_Endpoint');
    exit();
}

if (pathinfo($Url, PATHINFO_EXTENSION) !== '') {
    AlphonseError(404);
}
$Shorts = explode('/', ltrim($Url, '/'));
$Load = constant('Default_Load');
$IdLoad = constant('Default_IdLoad');
foreach (array_values($Shorts) as $position => $shortcut) {
    if (isset($Shortcut[$shortcut])) {
        $Load = $shortcut;
        $IdLoad = isset($Shorts[$position + 1]) ? $Shorts[$position + 1] : $Shortcut[$shortcut];
    }
    break;
}
