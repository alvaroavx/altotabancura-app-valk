<?php

class CertificateAuthorization
{
    public static function authorizeGeneration(array $data)
    {
        $multiple = !empty($data['multiple']);
        if ($multiple && Sesion('perfil') === 'alumno') {
            return self::deny(403);
        }

        $source = $multiple ? ($data['usuarios'] ?? '') : ($data['idusuario'] ?? '');
        $ids = self::normalizeIds($source, $multiple);
        if ($ids === null) {
            return self::deny(400);
        }
        return self::authorizeIds($ids, true);
    }

    public static function authorizeTable(array $data)
    {
        if (Sesion('perfil') === 'alumno') {
            return self::deny(403);
        }
        $ids = self::normalizeIds($data['usuarios'] ?? '', true);
        return $ids === null ? self::deny(400) : self::authorizeIds($ids, false);
    }

    public static function normalizeIds($source, $multiple)
    {
        if (is_array($source)) {
            $parts = $source;
        } else {
            $value = trim((string) $source);
            $parts = $multiple ? explode(',', $value) : [$value];
        }
        if (!$parts) {
            return null;
        }
        $ids = [];
        foreach ($parts as $part) {
            $value = trim((string) $part);
            if ($value === '' || !ctype_digit($value) || (int) $value < 1) {
                return null;
            }
            $id = (int) $value;
            if (isset($ids[$id])) {
                return null;
            }
            $ids[$id] = $id;
        }
        return array_values($ids);
    }

    public static function resolveDownload($publicId)
    {
        if (ValidaSesion() !== 1 || !preg_match('/^[a-f0-9]{32}$/', (string) $publicId)) {
            return null;
        }
        $usuario = new Usuario();
        $rows = $usuario->GetCertificateDocument((string) $publicId);
        return is_array($rows) && isset($rows[0]['PhysicalName']) ? $rows[0] : null;
    }

    private static function authorizeIds(array $ids, $requiresVaccines)
    {
        $usuario = new Usuario();
        $rows = $usuario->AuthorizeCertificateTargets($ids);
        if (!is_array($rows) || count($rows) !== count($ids)) {
            return self::deny(404);
        }
        foreach ($rows as $row) {
            if (empty($row['Existe'])) {
                return self::deny(404);
            }
            if (empty($row['Autorizado'])) {
                return self::deny(403);
            }
            if ($requiresVaccines && (int) $row['Vacunas'] < 1) {
                return self::deny(400);
            }
        }
        return true;
    }

    private static function deny($status)
    {
        return ['authorized' => false, 'status' => (int) $status];
    }
}
