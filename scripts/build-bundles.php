<?php
/**
 * Regenera los bundles JS de src/cache desde las fuentes, igual que Valk en
 * producción (valk/scripts.php y valk/mu/v1.0/Scripts.php).
 *
 * Es necesario porque en el laboratorio Apache no puede escribir en src/cache
 * y en el hosting los bundles se publican por FTP.
 *
 * Uso:  php scripts/build-bundles.php [directorio-destino]
 *       Sin argumento escribe en src/cache. tests/bundles.sh lo usa con un
 *       directorio temporal para detectar bundles desactualizados.
 */

$Src = dirname(__DIR__).'/src/';
$Destino = rtrim($argv[1] ?? $Src.'cache', '/').'/';

/** Copia literal de LimpiaMinimizador (valk/tools/tFormato.php). */
function LimpiaMinimizador($Contenido) {
    $Contenido = preg_replace('/(?<!:)\/\/.*/', '', $Contenido);
    $Contenido = str_replace(PHP_EOL, '', $Contenido);
    $Contenido = str_replace('\t', '', $Contenido);
    $Contenido = str_replace('../../', '../', $Contenido);
    $Contenido = preg_replace('/\/\*(.|[\r\n])*?\*\//', ' ', $Contenido);
    $Contenido = preg_replace('/\s+/', ' ', $Contenido);
    return $Contenido;
}

$Construct = [];
require $Src.'gate/construct.php';

// jx (omega) y ja (alfa): módulos de gate/js minimizados, en el orden de construct.php.
foreach (['x' => 'jx1.0.js', 'a' => 'ja1.0.js'] as $Prefijo => $Archivo) {
    $Bundle = '';
    foreach ($Construct as $co) {
        $Fuente = $Src.'gate/js/j'.$Prefijo.$co.'.js';
        if (is_file($Fuente) && filesize($Fuente) > 0) {
            $Bundle .= LimpiaMinimizador(file_get_contents($Fuente));
        }
    }
    file_put_contents($Destino.$Archivo, $Bundle);
}

// jv: módulos Valk sin minimizar. Así se publicó desde 74d49eb y facilita el
// diagnóstico en producción; Valk los minimizaría si regenerara el archivo.
$Jv = '';
foreach (['valk.login', 'valk.core', 'valk.watchdog'] as $Nombre) {
    $Jv .= file_get_contents($Src.'valk/js/v1.0/'.$Nombre.'.js');
}
file_put_contents($Destino.'jv1.0.js', $Jv);

echo "Bundles escritos en $Destino\n";
