<?php

class Universidad extends Wiss {

    /** Resultado ya consultado en esta petición: los formularios lo piden una vez por fila. */
    private static $Todas = null;

    public function Get($IdUniversidad) {
        $Datos['IdUniversidad'] = $IdUniversidad;
        return Wiss::Query('spSel_Universidad', $Datos);
    }

    public function GetAll() {
        return self::$Todas ??= Wiss::Query('spSel_Universidad', array());
    }

    public function GetAllWithSedes() {
        $Datos = array();
        return Wiss::Query('spSel_UniversidadSedes', $Datos);
    }

    public function CreateModify($IdUniversidad, $Nombre) {
        $Datos['IdUniversidad'] = $IdUniversidad;
        self::$Todas = null;
        $Datos['Nombre'] = Latin1ToUtf8($Nombre);
        return Wiss::Query('spIns_Universidad', $Datos);
    }

    public function Remove($IdUniversidad) {
        $Datos['IdUniversidad'] = $IdUniversidad;
        self::$Todas = null;
        return Wiss::Query('spDel_Universidad', $Datos);
    }
}
