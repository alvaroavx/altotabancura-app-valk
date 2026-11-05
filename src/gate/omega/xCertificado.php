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
    $Certificado = new Certificado();
    foreach ($Usuarios as $IdUsuario) {
        CrearCertificado($IdUsuario, $Certificado, '');
    }
    $Tipo = $multiple ? 'multiple' : 'individual';
    $Descarga = $multiple ? 'consolidado.pdf' : 'certificado.pdf';
    $SimularFallo = getenv('APP_ENV') === 'local' && !empty($data['simulatefailure']);
    echo GuardarCertificadoAutorizado($Certificado, $Usuarios, $Tipo, $Descarga, $SimularFallo);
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
    $Certificado = new Certificado();
    CrearCertificadoTabla($Usuarios, $Certificado, '');
    echo GuardarCertificadoAutorizado($Certificado, $Usuarios, 'table', 'consolidado-tabla.pdf');
}

function GuardarCertificadoAutorizado($Certificado, array $Usuarios, $Tipo, $NombreDescarga, $SimularFallo = false) {
    $U = new Usuario();
    $PublicId = bin2hex(random_bytes(16));
    $NombreFisico = bin2hex(random_bytes(16)).'.pdf';
    $Inicio = $U->StartCertificateDocument($Usuarios, $PublicId, $NombreFisico, $NombreDescarga, $Tipo);
    if (!is_array($Inicio) || !isset($Inicio[0]['IdDocument'])) {
        throw new RuntimeException('No fue posible iniciar la generación.');
    }
    $IdDocument = (int) $Inicio[0]['IdDocument'];
    $Directorio = constant('Root_Fisica').constant('Root_Out');
    $Final = $Directorio.$NombreFisico;
    $Temporal = $Final.'.part-'.bin2hex(random_bytes(8));
    try {
        if ($SimularFallo) {
            throw new RuntimeException('Fallo local simulado.');
        }
        $Certificado->Output('F', $Temporal, true);
        if (!is_file($Temporal) || filesize($Temporal) < 1 || !rename($Temporal, $Final)) {
            throw new RuntimeException('No fue posible publicar el documento.');
        }
        $Resultado = $U->CompleteCertificateDocument($IdDocument);
        if (is_string($Resultado)) {
            throw new RuntimeException('No fue posible completar la emisión.');
        }
    } catch (Throwable $error) {
        if (is_file($Temporal)) {
            unlink($Temporal);
        }
        if (is_file($Final)) {
            unlink($Final);
        }
        $U->FailCertificateDocument($IdDocument);
        throw $error;
    }
    return constant('Root_Base').constant('Prefix_Out').'/'.$PublicId.'.pdf';
}
