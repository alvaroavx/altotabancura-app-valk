<?php
// Instrumentación exclusivamente local: guardar solo archivos y números de línea.
if (extension_loaded('pcov') && getenv('APP_ENV') === 'local') {
    \pcov\start();
    register_shutdown_function(static function (): void {
        \pcov\stop();
        $coverage = \pcov\collect();
        $file = '/coverage/php/' . bin2hex(random_bytes(16)) . '.json';
        @file_put_contents($file, json_encode($coverage), LOCK_EX);
    });
}
