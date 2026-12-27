<?php
include_once('valk/loader.php');
require_once(constant('File_Alphonse'));
CleanSesionCache();
echo '<!DOCTYPE html>'
    .'<html lang="es">'
    .'<head>'
    .'<meta name="valk-csrf-token" content="'.htmlspecialchars(CsrfToken(), ENT_QUOTES, 'UTF-8').'">';
include_once(constant('File_Meta'));
require_once(constant('File_Styles'));
echo '<link rel="stylesheet" href="gate/css/alto-tabancura.css?v=12">'
    .'<link rel="stylesheet" href="gate/css/alto-tabancura-docente.css?v=8">'
    .'<link rel="stylesheet" href="gate/css/alto-tabancura-admin.css?v=32">';
require_once(constant('File_Snitch'));
echo '</head>'
    .'<body onload="$.LoadCore();">';
require_once(constant('File_Kirito'));
echo '<header></header>'
    .'<div id="constructor" data-load="'.$Load.'" data-idload="'.$IdLoad.'"></div>'
    .'<div id="optionalmodal"><div id="optionalview"><div id="optionalclose"></div><div id="optionalcontenedor"></div></div></div>'
    .'<div id="blockmodal"><div id="blockview"><div id="blockclose"></div><div id="blockcontenedor"></div></div></div>'
    .'<div id="shadowmodal"></div>'
    .'<div id="loadmodal"><div id="loadview"></div></div>'
    .'<div id="at-loading" popover="manual" aria-hidden="true"><div>Cargando…</div></div>'
    .'<div id="fondo"></div>'
    .'<div id="leftcol"></div>'
    .'<div id="rightcol"></div>'
    .'<div id="midblock"></div>'
    .'<button type="button" id="at-back-to-top" hidden onclick="window.scrollTo(0, 0)">Volver arriba</button>'
    .'<footer></footer>';
require_once(constant('File_Scripts'));
echo '<script src="gate/js/alto-tabancura.js?v=5"></script>'
    .'<script src="gate/js/alto-tabancura-docente.js?v=2"></script>'
    .'<script src="gate/js/alto-tabancura-admin.js?v=19"></script>'
    .'<script src="gate/js/alto-tabancura-admin-tour.js?v=1"></script>';
echo '</body>'
    .'</html>';
