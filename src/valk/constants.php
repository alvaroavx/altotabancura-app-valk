<?php
$Constants['TimeZone']          = 'America/Santiago';
/**********************************************************************************************************************/
$Constants['Prefix']['Alfa']    = 'a';
$Constants['Prefix']['Class']   = 'c';
$Constants['Prefix']['Default'] = 'd';
$Constants['Prefix']['Endpoint']= 'e';
$Constants['Prefix']['Fonts']   = 'f';
$Constants['Prefix']['Gate']    = 'g';
$Constants['Prefix']['Res']     = 'i';
$Constants['Prefix']['Js']      = 'j';
$Constants['Prefix']['Cache']   = 'k';
$Constants['Prefix']['Lang']    = 'l';
$Constants['Prefix']['Out']     = 'o';
$Constants['Prefix']['Ro']      = 'r';
$Constants['Prefix']['Css']     = 's';
$Constants['Prefix']['Tools']   = 't';
$Constants['Prefix']['Upload']  = 'u';
$Constants['Prefix']['Valk']    = 'v';
$Constants['Prefix']['Commands']= 'w';
$Constants['Prefix']['Omega']   = 'x';
/**********************************************************************************************************************/
$Constants['Root']['Cache']     = 'cache/';
$Constants['Root']['Vendor']    = 'vendor/';
$Constants['Root']['Out']       = ValkConfig('APP_OUTPUT_DIR', 'out/');
$Constants['Root']['Endpoint']  = 'endpoint/';
$Constants['Root']['Res']       = 'res/';
$Constants['Root']['Static']    = 'static/';
$Constants['Root']['Gate']      = 'gate/';
/**********************************************************************************************************************/
$Constants['File']['Manifest']  = 'manifest.php';
/**********************************************************************************************************************/
$Constants['Root']['Ro']        = constant('Root_Valk').'ro/';
$Constants['Root']['Mu']        = constant('Root_Valk').'mu/';
$Constants['Root']['Commands']  = constant('Root_Valk').'commands/';
$Constants['Root']['Default']   = constant('Root_Valk').'default/';
$Constants['Root']['Tools']     = constant('Root_Valk').'tools/';

$Constants['Root']['JsValk']    = constant('Root_Valk').'js/';
$Constants['Root']['CssValk']   = constant('Root_Valk').'css/';
/*****************************************************************************************/
$Constants['File']['Alphonse']  = constant('Root_Valk').'alphonse.php';
$Constants['File']['Meta']      = constant('Root_Valk').'meta.php';
$Constants['File']['Class']     = constant('Root_Valk').'class.php';
$Constants['File']['Styles']    = constant('Root_Valk').'styles.php';
$Constants['File']['Snitch']    = constant('Root_Valk').'snitch.php';
$Constants['File']['Scripts']   = constant('Root_Valk').'scripts.php';
$Constants['File']['Kirito']    = constant('Root_Valk').'kirito.php';
$Constants['File']['Endpoint']  = constant('Root_Valk').'endpoint.php';
$Constants['File']['Gatekeeper']= constant('Root_Valk').'gatekeeper.php';
$Constants['File']['Wiss']      = constant('Root_Valk').'Wiss.php';
$Constants['File']['Steins']    = constant('Root_Valk').'Steins.php';
$Constants['File']['Valk']      = constant('Root_Valk').'cValk.php';
$Constants['File']['Preloader'] = constant('Root_Valk').'preloader.php';
$Constants['File']['Ro']        = constant('Root_Valk').'ro.php';
$Constants['File']['D_Manifest']= $Constants['Root']['Default'].$Constants['Prefix']['Default'].'Manifest.php';
$Constants['File']['D_Keys']    = $Constants['Root']['Default'].$Constants['Prefix']['Default'].'Keys.php';
$Constants['File']['D_Var']     = $Constants['Root']['Default'].$Constants['Prefix']['Default'].'Var.php';
$Constants['File']['D_Meta']    = $Constants['Root']['Default'].$Constants['Prefix']['Default'].'Meta.php';
/**********************************************************************************************************************/
$Constants['Root']['Css']       = $Constants['Root']['Gate'].'css/';
$Constants['Root']['Js']        = $Constants['Root']['Gate'].'js/';
$Constants['Root']['Class']     = $Constants['Root']['Gate'].'class/';
$Constants['Root']['Lang']      = $Constants['Root']['Gate'].'lang/';
$Constants['Root']['Alfa']      = $Constants['Root']['Gate'].'alfa/';
$Constants['Root']['Omega']     = $Constants['Root']['Gate'].'omega/';
/**********************************************************************************************************************/
$Constants['File']['Shortcut']  = $Constants['Root']['Gate'].'shortcut.php';
$Constants['File']['Construct'] = $Constants['Root']['Gate'].'construct.php';
$Constants['File']['Gate_Var']  = $Constants['Root']['Gate'].'var.php';
$Constants['File']['Gate_Meta'] = $Constants['Root']['Gate'].'meta.php';
$Constants['File']['Gate_Keys'] = $Constants['Root']['Gate'].'keys.php';
/**********************************************************************************************************************/
