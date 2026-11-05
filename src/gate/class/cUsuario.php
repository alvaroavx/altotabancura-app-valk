<?php
/**
 * Class Usuario
 * ALVAX 02.04.2019
 */

class Usuario extends Wiss {

    /**
     * Get general, para los filtros
     * @param $Busqueda
     * @param $Filtros
     * @return mixed
     */
    public function Get($Busqueda, $Filtros) {
        $Datos['Busqueda'] = $Busqueda;
        $Datos['Filtros'] = $Filtros;
        $Datos['IdUsuario'] = Sesion('idusuario');
        return Wiss::Query('spSel_Usuario', $Datos);
    }

    /**
     * Get general version 2: paginado
     * @param $Busqueda
     * @param $IdUniversidad
     * @param $IdSede
     * @param $IdCarrera
     * @param $FechaVacunaDesde
     * @param $FechaVacunaHasta
     * @param $NumeroPagina
     * @param $TamanoPagina
     * @param $OrderBy
     * @return mixed
     */
    public function GetPaginado($Busqueda, $IdUniversidad, $IdSede, $IdCarrera, $FechaVacunaDesde, $FechaVacunaHasta, $NumeroPagina, $TamanoPagina, $OrderBy) {
        if (Sesion('perfil') === 'docente') {
            $IdUniversidad = Sesion('universidad');
        }
        $Datos['IdUsuario'] = Sesion('idusuario');
        $Datos['Busqueda'] = $Busqueda;
        $Datos['IdUniversidad'] = $IdUniversidad;
        $Datos['IdSede'] = $IdSede;
        $Datos['IdCarrera'] = $IdCarrera;
        $Datos['FechaVacunaDesde'] = $FechaVacunaDesde;
        $Datos['FechaVacunaHasta'] = $FechaVacunaHasta;
        $Datos['NumeroPagina'] = $NumeroPagina;
        $Datos['TamanoPagina'] = $TamanoPagina;
        $Datos['OrderBy'] = $OrderBy;
        return Wiss::Query('spSel_Usuario_Paginado', $Datos);
    }

    /**
     * Obtiene el numero total de resultados para calcular la paginacion
     * @param $Busqueda
     * @param $IdUniversidad
     * @param $IdSede
     * @param $IdCarrera
     * @param $FechaVacunaDesde
     * @param $FechaVacunaHasta
     * @return mixed
     */
    public function GetPaginadoTotal($Busqueda, $IdUniversidad, $IdSede, $IdCarrera, $FechaVacunaDesde, $FechaVacunaHasta) {
        if (Sesion('perfil') === 'docente') {
            $IdUniversidad = Sesion('universidad');
        }
        $Datos['IdUsuario'] = Sesion('idusuario');
        $Datos['Busqueda'] = $Busqueda;
        $Datos['IdUniversidad'] = $IdUniversidad;
        $Datos['IdSede'] = $IdSede;
        $Datos['IdCarrera'] = $IdCarrera;
        $Datos['FechaVacunaDesde'] = $FechaVacunaDesde;
        $Datos['FechaVacunaHasta'] = $FechaVacunaHasta;
        return Wiss::Query('spSel_Usuario_Total', $Datos)[0];
    }

    public function GetDocentes() {
        $Datos = array();
        return Wiss::Query('spSel_Docente', $Datos);
    }

    public function GetById($IdUsuario) {
        $Datos['IdUsuario'] = $IdUsuario;
        return Wiss::Query('spSel_Usuario_Certificado', $Datos);
    }

    public function GetByRut($Rut) {
        $Datos['Rut'] = $Rut;
        return Wiss::Query('spSel_Usuario_Rut', $Datos);
    }

    /**
     * Método para obtener informacion del usuario para el certificado tabla
     * @param $IdUsuario
     * @return mixed
     */
    public function GetInfoCertificadoTabla($IdUsuario) {
        $Datos['IdUsuario'] = $IdUsuario;
        return Wiss::Query('spSel_Usuario_CertificadoTabla', $Datos);
    }

    /**
     * Ingresar certificado emitido a la base de datos
     * @param $Codigo
     * @param $IdUsuario
     * @param $Url
     * @return mixed
     */
    public function IngresarCertificado($Codigo, $IdUsuario, $Url) {
        $Datos['Codigo'] = Latin1ToUtf8($Codigo);
        $Datos['IdUsuario'] = $IdUsuario;
        $Datos['Url'] = Latin1ToUtf8($Url);
        return Wiss::Query('spIns_Certificado', $Datos);
    }

    public function GetVaccines($IdUsuario) {
        $Datos['IdUsuario'] = $IdUsuario;
        return Wiss::Query('spSel_Usuario_Vacunas', $Datos);
    }

    public function AuthorizeCertificateTargets(array $IdsUsuario) {
        return Wiss::Query('spValk11_AutorizarUsuarios', [
            'IdActor' => Sesion('idusuario'),
            'IdsUsuario' => implode(',', $IdsUsuario),
        ]);
    }

    public function StartCertificateDocument(array $IdsUsuario, $PublicId, $PhysicalName, $DownloadName, $DocumentType) {
        return Wiss::Query('spValk11_CertificadoIniciar', [
            'IdActor' => Sesion('idusuario'), 'IdsUsuario' => implode(',', $IdsUsuario),
            'PublicId' => $PublicId, 'PhysicalName' => $PhysicalName,
            'DownloadName' => $DownloadName, 'DocumentType' => $DocumentType,
        ]);
    }

    public function CompleteCertificateDocument($IdDocument) {
        return Wiss::Query('spValk11_CertificadoCompletar', ['IdDocument' => $IdDocument, 'IdActor' => Sesion('idusuario')]);
    }

    public function FailCertificateDocument($IdDocument) {
        return Wiss::Query('spValk11_CertificadoFallar', ['IdDocument' => $IdDocument, 'IdActor' => Sesion('idusuario')]);
    }

    public function GetCertificateDocument($PublicId) {
        return Wiss::Query('spValk11_CertificadoDescargar', ['PublicId' => $PublicId, 'IdActor' => Sesion('idusuario')]);
    }

    public function CreateModify($IdUsuario, $Nombres, $Apellidos, $Username, $Rut, $FechaNacimiento, $IdCarrera, $IdSede, $Password, $IdTipoUsuario) {
        $Datos['IdUsuario'] = $IdUsuario;
        $Datos['Nombres'] = Latin1ToUtf8($Nombres);
        $Datos['Apellidos'] = Latin1ToUtf8($Apellidos);
        $Datos['Username'] = Latin1ToUtf8($Username);
        $Datos['Rut'] = $Rut;
        $Datos['FechaNacimiento'] = $FechaNacimiento;
        $Datos['IdCarrera'] = $IdCarrera;
        $Datos['IdSede'] = $IdSede;
        $Datos['Password'] = $Password;
        $Datos['IdTipoUsuario'] = $IdTipoUsuario;
        return Wiss::Query('spIns_Usuario', $Datos);
    }

    public function Remove($IdUsuario) {
        $Datos['IdUsuario'] = $IdUsuario;
        return Wiss::Query('spDel_Usuario', $Datos);
    }
}
