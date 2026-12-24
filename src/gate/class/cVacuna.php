<?php

class Vacuna extends Wiss {

    /** Resultado ya consultado en esta petición: los formularios lo piden una vez por fila. */
    private static $Todas = null;

    public function  Get($IdUniversidad) {
        $Datos['IdUniversidad'] = $IdUniversidad;
        return Wiss::Query('spSel_Carrera', $Datos);
    }

    public function GetAll() {
        return self::$Todas ??= Wiss::Query('spSel_Vacuna', array());
    }

    public function CreateModify($IdVacuna, $Vacuna, $Lote) {
        $Datos['IdVacuna'] = $IdVacuna;
        self::$Todas = null;
        $Datos['Vacuna'] = Latin1ToUtf8($Vacuna);
        $Datos['Lote'] = Latin1ToUtf8($Lote);
        return Wiss::Query('spIns_Vacuna', $Datos);
    }

    public function Remove($IdVacuna) {
        $Datos['IdVacuna'] = $IdVacuna;
        self::$Todas = null;
        return Wiss::Query('spDel_Vacuna', $Datos);
    }

    /**
     * Crea, actualiza y asocia vacunas a los usuarios
     * @param $IdUsuarioVacuna
     * @param $IdVacuna
     * @param $IdUsuario
     * @param $Numero
     * @param $Fecha
     * @return mixed
     */
    public function UserVaccine($IdUsuarioVacuna, $IdVacuna, $IdUsuario, $Numero, $Fecha) {
        $Datos['IdUsuarioVacuna'] = $IdUsuarioVacuna;
        $Datos['IdVacuna'] = $IdVacuna;
        $Datos['IdUsuario'] = $IdUsuario;
        $Datos['Numero'] = $Numero;
        $Datos['Fecha'] = $Fecha;
        self::$Todas = null;
        return Wiss::Query('spIns_UsuarioVacuna', $Datos);
    }

    public function DetachVaccine($IdUsuarioVacuna) {
        $Datos['IdUsuarioVacuna'] = $IdUsuarioVacuna;
        self::$Todas = null;
        return Wiss::Query('spDel_UsuarioVacuna', $Datos);
    }

    /**
     * Obtiene la ultima vacuna ingresada al usuario
     * @param $IdUsuario
     * @return mixed
     */
    public function GetLast($IdUsuario) {
        $Datos['IdUsuario'] = $IdUsuario;
        return Wiss::Query('spSel_VacunaUltima', $Datos);
    }

}
