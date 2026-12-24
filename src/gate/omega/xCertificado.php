<?php

/**
 * Se genera un certificado de forma individual
 * @param $IdUsuario
 * @param $Certificado
 * @param $NombreArchivo
 */
function CrearCertificado($IdUsuario, $Certificado, $NombreArchivo) {

    /* Obtencion datos usuario */
    $U = new Usuario();
    $Usuario = $U->GetById($IdUsuario)[0];
    $Vacunas = $U->GetVaccines($IdUsuario);

    /* Vacunas */
    if (!empty($Vacunas)) {
        /* Datos Certificado */
        $Codigo = hash('md5', $Usuario['Rut']);

        if($NombreArchivo=="") {
            $NombreArchivo = str_replace(' ', '.', $Usuario['Rut'] . ' ' . $Usuario['Nombres']);
        }
        /* Generación Certificado */
        $Certificado->SetFont('Arial', '', 14);
        $Certificado->AddPage();
        $Certificado->Body($Usuario['Nombres'] . ' ' . $Usuario['Apellidos'], $Usuario['Rut'], $Usuario['Carrera'], $Usuario['Sede'], $Usuario['Universidad']);

        $Header = array('Vacuna', 'Lote', 'Dosis', 'Fecha');
        $Data = array();
        foreach ($Vacunas as $V) {
            if ($V['Vacuna'] == 'SIN INFORMACIÓN') {
                $V['Vacuna'] = 'SIN INFO';
            }
            if ($V['Lote'] == '') {
                $V['Lote'] = 'SIN INFO';
            }
            $FechaVac = CheckFecha($V['Fecha']);
            array_push($Data, array($V['Vacuna'], $V['Lote'], $V['Dosis'], $FechaVac));
        }
        $Certificado->Vaccines($Header, $Data);

        $Certificado->Body2();
        $Certificado->Signature(count($Vacunas));
        $Certificado->Codigo($Codigo);
        $Certificado->PiePagina();
    }
    else {

    }
}

/**
 * Se envia a generar uno o muchos certificados
 * @param $data
 */
function GenerarCertificado($data) {
    $multiple = !empty($data['multiple']);
    $Usuarios = CertificateAuthorization::normalizeIds($multiple ? $data['usuarios'] : $data['idusuario'], $multiple);
    if ($Usuarios === null) {
        throw new InvalidArgumentException('Solicitud inválida.');
    }
    $Tipo = $multiple ? 'multiple' : 'individual';
    $Descarga = 'consolidado.pdf';
    if (!$multiple) {
        $Alumno = (new Usuario())->GetById($Usuarios[0])[0];
        $Rut = strtoupper(str_replace(['.', '-', ' '], '', trim($Alumno['Rut'])));
        $Descarga = preg_match('/^[0-9]+[0-9K]$/D', $Rut)
            ? 'CertificadoVacunas_'.$Rut.'.pdf' : 'certificado.pdf';
    }
    $SimularFallo = getenv('APP_ENV') === 'local' && !empty($data['simulatefailure']);
    echo GuardarCertificadoAutorizado($Usuarios, $Tipo, $Descarga, $SimularFallo);
}

function CrearCertificadoTabla($Usuarios, $Certificado, $NombreArchivo) {

    /* Generación Certificado */
    $Certificado->SetFont('Arial', '', 14);
    $Certificado->AddPage();
    $Certificado->BodyTabla();
    $Certificado->VaccinesTabla();

    /* Obtencion datos usuario */
    foreach ($Usuarios as $Usuario) {
        $U = new Usuario();
        $Usuario = $U->GetInfoCertificadoTabla($Usuario);
        /*echo '<pre>'.print_r($Usuario).'</pre>';
        echo '<pre>'.count($Usuario).'</pre>';*/
        $Certificado->UsuariosTabla($Usuario);
        /*echo '<script>console.log('.$Usuario['Vacuna'].');</script>';
        if(!in_array($Usuario['Vacuna'], $Vacunas) && $Usuario['Vacuna'] != '') {
            array_push($Vacunas, $Usuario['Vacuna']);
        }*/
    }

    $Certificado->PiePaginaTabla();

}

/**
 * Se genera certificado masivo tipo tabla
 * @param $data
 */
function GenerarCertificadoTabla($data) {
    $Usuarios = CertificateAuthorization::normalizeIds($data['usuarios'], true);
    if ($Usuarios === null) {
        throw new InvalidArgumentException('Solicitud inválida.');
    }
    echo GuardarCertificadoAutorizado($Usuarios, 'table', 'ConsolidadoCertificadosVacunas.pdf');
}

/**
 * Construye en memoria el PDF de un documento autorizado.
 * Se usa al emitir, para validar, y al descargar, para entregarlo.
 * @param array $Usuarios
 * @param string $Tipo individual|multiple|table
 * @return string bytes del PDF
 */
function ConstruirCertificadoDocumento(array $Usuarios, $Tipo) {
    $Certificado = new Certificado();
    if ($Tipo === 'table') {
        CrearCertificadoTabla($Usuarios, $Certificado, '');
    }
    else {
        foreach ($Usuarios as $IdUsuario) {
            CrearCertificado($IdUsuario, $Certificado, '');
        }
    }
    $Pdf = $Certificado->Output('S', '', true);
    if (!is_string($Pdf) || strncmp($Pdf, '%PDF-', 5) !== 0) {
        throw new RuntimeException('No fue posible construir el documento.');
    }
    return $Pdf;
}

/**
 * Registra en la sesión del emisor los alumnos de un documento, para poder
 * reconstruirlo al descargar sin depender de escritura en disco.
 */
function RecordarCertificadoDocumento($PublicId, array $Usuarios, $Tipo) {
    $Clave = constant('Gate').'_ValkCertificados';
    $Documentos = (isset($_SESSION[$Clave]) && is_array($_SESSION[$Clave])) ? $_SESSION[$Clave] : [];
    unset($Documentos[$PublicId]);
    $Documentos[$PublicId] = ['actor' => (int) Sesion('idusuario'), 'tipo' => $Tipo, 'usuarios' => array_values($Usuarios)];
    $_SESSION[$Clave] = array_slice($Documentos, -20, null, true);
}

function CertificadoDocumentoRecordado($PublicId) {
    $Clave = constant('Gate').'_ValkCertificados';
    $Documento = $_SESSION[$Clave][$PublicId] ?? null;
    if (!is_array($Documento) || (int) ($Documento['actor'] ?? 0) !== (int) Sesion('idusuario')
        || empty($Documento['usuarios']) || !is_array($Documento['usuarios'])) {
        return null;
    }
    return $Documento;
}

function GuardarCertificadoAutorizado(array $Usuarios, $Tipo, $NombreDescarga, $SimularFallo = false) {
    $U = new Usuario();
    $PublicId = bin2hex(random_bytes(16));
    // El contrato SQL exige un nombre físico, pero el PDF no se guarda en disco:
    // la descarga lo reconstruye en memoria para el mismo emisor.
    $NombreFisico = bin2hex(random_bytes(16)).'.pdf';
    $Inicio = $U->StartCertificateDocument($Usuarios, $PublicId, $NombreFisico, $NombreDescarga, $Tipo);
    if (!is_array($Inicio) || !isset($Inicio[0]['IdDocument'])) {
        throw new RuntimeException('No fue posible iniciar la generación.');
    }
    $IdDocument = (int) $Inicio[0]['IdDocument'];
    try {
        if ($SimularFallo) {
            throw new RuntimeException('Fallo local simulado.');
        }
        // Valida que el documento se pueda construir antes de completarlo.
        ConstruirCertificadoDocumento($Usuarios, $Tipo);
        RecordarCertificadoDocumento($PublicId, $Usuarios, $Tipo);
        $Resultado = $U->CompleteCertificateDocument($IdDocument);
        if (is_string($Resultado)) {
            throw new RuntimeException('No fue posible completar la emisión.');
        }
    } catch (Throwable $error) {
        $U->FailCertificateDocument($IdDocument);
        throw $error;
    }
    return constant('Root_Base').constant('Prefix_Out').'/'.$PublicId.'.pdf';
}
