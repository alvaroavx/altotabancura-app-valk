<?php
/**
 * xCore
 * Constructor de la estructura inicial del sitio
 * @AlvaxVargas Steins 2018
 **/

/**
 * EstructuraBase
 * Carga la estructura base dentro del midblock
 */
function EstructuraBase(){
    FiltrarSesion();
    echo '<script>'
        .'$.HeartBeat();'
        .'</script>';
}

/**
 * LoadMidBlock
 * Encargada de actualizar el contenido central del sitio
 * @param $data
 */
function LoadMidBlock($data){
    $Load = $data['load'];
    $IdLoad = $data['idload'];
    $Init = $data['init'];

    if($Init == 0) {
        if(ValidaSesion() == 0)
            $Init = 1;
        else
            $Init = 2;
    }
    echo '<script>'
        .'$.LoadHeader('.$Init.');'
        .'$.LoadFooter('.$Init.');'
        .'</script>';
    switch ($Init) {
        case 2:
            FiltrarSesion();
            /* Login a la App */
            $Perfil = Sesion('perfil');
            switch ($Perfil) {
                case 'alumno':
                    VistaAlumno($data);
                    break;
                case 'docente':
                    VistaDocente($data);
                    break;
                case 'admin':
                    VistaAdmin($data);
                    break;
                default:
                    echo '<script>$.LoadCore();</script>';
                    break;
            }
            //in_array($Load, ['admin'])
            break;
        case 1:
        default:
            /* Sin loguearse */
            LoadPortada($data);
            break;
    }
}

function AltoTabancuraLogo() {
    return '<img src="res/alto-tabancura/logo-vacunatorio.jpg" width="1600" height="474" alt="Vacunatorio Alto Tabancura">';
}

/**
 * LoadHeader
 * Encargada de actualizar la cabecera
 * @param $data
 */
function LoadHeader($data){
    $Init = $data['init'];
    $Perfil = Sesion('perfil');
    switch ($Init) {
        case 2:
            switch ($Perfil) {
                case 'alumno':
                case 'docente':
                case 'admin':
                    echo '<div id="header" class="at-header">'
                        .'<div class="at-header-inner">'
                            .'<div id="sidebarbtn" hidden></div>'
                            .'<button type="button" id="brand" class="clickable at-brand" onclick="$.LoadCore()">'
                                .AltoTabancuraLogo()
                            .'</button>'
                            .'<div id="message">'.(['docente' => 'Portal docente', 'alumno' => 'Portal de alumnos', 'admin' => 'Portal de administración'][$Perfil]).'</div>'
                            .'<div id="userpanel">'
                                .'<span id="greets" class="at-visually-hidden">Bienvenid@, '.htmlspecialchars(ucfirst(Sesion('usuario')), ENT_QUOTES, 'UTF-8').'</span>'
                                .'<button type="button" id="signout" class="button filter selectDisable" onclick="$.DeleteSesion();">Cerrar sesión</button>'
                            .'</div>'
                        .'</div>'
                    .'</div>';
                    return;
                default:
                    echo '<script>$.LoadCore();</script>';
                    break;
            }

            break;
        case 1:
        default:
            break;
    }
}

function LoadFooter($data){
    $Init = $data['init'];
    switch ($Init) {
        case 2:
            break;
        case 3:
            break;
        case 1:
        default:
        echo ''
            . '<div id="footer">Implementado por <a href="https://www.avx.cl/?utm_source=alto_tabancura&amp;utm_medium=referral&amp;utm_campaign=portal_vacunacion&amp;utm_content=footer" target="_blank" rel="noopener" referrerpolicy="strict-origin">AVX</a></div>'
            . '';
            break;
    }
}

function EsAdmin($data){
    return Sesion('perfil') == 'admin';
}

function LoadCoreRegistro($data){
	echo '<div id="fondo_portada">'
		.'<div id="logo_portada"></div>';
	LoadRegistro($data);
	echo '</div>';
}
function LoadCoreRecoverPass($data){
	echo '<div id="fondo_portada">'
		.'<div id="logo_portada"></div>';
	LoadRecoverPass($data);
	echo '</div>';
}
function LoadWaitRecover($data){
	echo '<div id="fondo_portada">'
		.'<div id="logo_portada"></div>';
	WaitRecover($data);
	echo '</div>';
}