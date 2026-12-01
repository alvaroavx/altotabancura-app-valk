<?php

function ValkConfig(string $name, string $default = ''): string
{
    $environment = getenv($name);
    if ($environment !== false && $environment !== '') {
        return $environment;
    }

    static $settings;
    if ($settings === null) {
        $path = dirname(__DIR__, 2) . '/valk-private/config.php';
        $settings = is_file($path) ? require $path : [];
        if (!is_array($settings)) {
            throw new RuntimeException('Configuración privada de Valk inválida.');
        }
    }

    $value = $settings[$name] ?? '';
    return is_string($value) && $value !== '' ? $value : $default;
}
