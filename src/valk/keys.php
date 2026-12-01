<?php

require_once __DIR__ . '/runtime-config.php';

$Keys['OpenSSL']['Key'] = ValkConfig('VALK_OPENSSL_KEY');
$Keys['OpenSSL']['IV'] = ValkConfig('VALK_OPENSSL_IV');
