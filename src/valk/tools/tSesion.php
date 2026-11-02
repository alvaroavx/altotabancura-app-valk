<?php
/**NJONG 06.11.18: TOOLS SESION**/
{
    /**
     * FiltrarSesion: si no estas validado desloguea
     */
    function FiltrarSesion(){
        if (! ValidaSesion()) {
            echo '<script>$.LoadMidBlock(1);</script>';
        }
    }
    /**
     * ValidaSesion: retorna sesion si existe, si no 0
     * @return integer
     */
    function ValidaAdmin()    {
        return (Sesion('admin') != '0') ? 1 : 0;
    }
    /**
     * ValidaSesion: retorna sesion si existe, si no 0
     * @return integer
     */
    function ValidaSesion()    {
        if (Sesion('idusuario') == '0') {
            return 0;
        }

        $UltimaActividad = (int) Sesion('last_activity');
        $Timeout = ValkSessionIdleTimeout();
        if ($UltimaActividad > 0 && $Timeout > 0 && (time() - $UltimaActividad) > $Timeout) {
            ResetSesion();
            return 0;
        }

        SetSesion('last_activity', time());
        return 1;
    }

    function ValkSessionIdleTimeout(){
        $Timeout = getenv('VALK_SESSION_IDLE_TIMEOUT');
        if ($Timeout === false || $Timeout === '') {
            return 1800;
        }

        return max(0, (int) $Timeout);
    }
    /**
     * Sesion: obtiene una variable de sesion
     * @param string $Nombre
     * @return string
     */
    function Sesion($Nombre){
        $Variable = constant('Gate') . '_' . $Nombre;
        return (isset($_SESSION[$Variable])) ? $_SESSION[$Variable] : '0';
    }
    /**
     * SetSesion: guarda una variable en sesion
     * @param string $Nombre
     * @param string $Valor
     * @return null
     */
    function SetSesion($Nombre, $Valor = null){
    	if($Valor != null){
		    $_SESSION[constant('Gate') . '_' . $Nombre] = $Valor;
	    }
    	else{
    		unset($_SESSION[constant('Gate') . '_' . $Nombre]);
	    }
        return null;
    }
    function SetSesionCache($Nombre, $Id, $Valor){
        $_SESSION[constant('Gate') . '_Cache'][$Nombre][$Id] = $Valor;
        return null;
    }
    function SesionCache($Nombre, $Id){
        return ((isset($_SESSION[constant('Gate') . '_Cache'][$Nombre][$Id]))? $_SESSION[constant('Gate') . '_Cache'][$Nombre][$Id] : null);
    }
    function CleanSesionCache(){
        unset($_SESSION[constant('Gate') . '_Cache']);
    }

    function ResetSesion(){
        $_SESSION = [];
        if (session_status() === PHP_SESSION_ACTIVE) {
            session_regenerate_id(true);
        }
        CsrfToken(true);
    }

    function RegenerarSesionAutenticada(){
        ResetSesion();
    }

    function CsrfToken($Rotar = false){
        $Variable = constant('Gate') . '_csrf_token';
        if ($Rotar || empty($_SESSION[$Variable]) || !is_string($_SESSION[$Variable])) {
            $_SESSION[$Variable] = bin2hex(random_bytes(32));
        }

        return $_SESSION[$Variable];
    }

    function ValidaCsrfToken($Token){
        if (!is_string($Token) || $Token === '') {
            return false;
        }

        return hash_equals(CsrfToken(), $Token);
    }
    /**
     * SetSesion: elimina sesion
     * @return null
     */
    function RemoveSesion(){
        ResetSesion();
        return '<script>clearTimeout(HeartBeat);$.LoadCore();</script>';
    }
}
