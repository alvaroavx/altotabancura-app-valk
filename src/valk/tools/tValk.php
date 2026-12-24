<?php

function LoadModulo($Manifest, $Modulos){
	foreach($Modulos as $mod){
		$ModRoot = constant('Root_Fisica').constant('Root_Mu').'v'.$Manifest['Version']['Valk'].'/'.$mod.'.php';
		if(file_exists($ModRoot)) {
			require_once($ModRoot);
		}
		else{
			return 0;
		}
	}
	return 1;
}

/** Comprime una respuesta de texto si el navegador lo acepta y nadie más lo hace. */
function ValkComprimir($Contenido){
	if (strlen($Contenido) < 2048 || headers_sent() || !function_exists('gzencode')
		|| ini_get('zlib.output_compression')
		|| stripos($_SERVER['HTTP_ACCEPT_ENCODING'] ?? '', 'gzip') === false) {
		return $Contenido;
	}
	$Comprimido = gzencode($Contenido, 5);
	if ($Comprimido === false) {
		return $Contenido;
	}
	header('Content-Encoding: gzip');
	header('Vary: Accept-Encoding');
	return $Comprimido;
}

function LoadVendor($Vendors){
	foreach($Vendors as $ven){
		$VenRoot = constant('Root_Fisica').constant('Root_Vendor').$ven.'/doorlock.php';
		if(file_exists($VenRoot)) {
			require_once($VenRoot);
		}
	}
}