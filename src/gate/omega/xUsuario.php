<?php
/***
 * Constructor Usuarios
 *  Alumno|Docente|Administrador
**/

function CheckFecha($Fecha) {
    if($Fecha == '') {
        return '-';
    }/*
    elseif($pos !== false) {
        return '-2';
    }*/
    return FormatearFecha($Fecha, 2);
}

function VistaAlumno($data) {

    FiltrarSesion();

    $U = new Usuario();
    $IdUsuario = Sesion('idusuario');

    $Usuario = $U->GetById($IdUsuario)[0];
    $FechaNac = CheckFecha($Usuario['FechaNacimiento']);
    $Nombre = explode(' ', $Usuario['Nombres'])[0];
    $Texto = static function ($Valor) {
        return htmlspecialchars((string) $Valor, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    };
    $Datos = [
        'Nombre completo' => $Usuario['Nombres'].' '.$Usuario['Apellidos'],
        'RUT' => $Usuario['Rut'],
        'Fecha de nacimiento' => $FechaNac,
        'Universidad' => $Usuario['Universidad'],
        'Sede' => $Usuario['Sede'],
        'Carrera' => $Usuario['Carrera'],
    ];

    echo '<main class="contenedor at-student">'
        .'<section id="introduccion" aria-labelledby="at-certificate-title">'
            .'<div><h1 id="at-certificate-title" tabindex="-1">Mi certificado</h1>'
                .'<p>Hola, '.$Texto($Nombre).'. Revisa tus datos y descarga tu certificado de vacunas.</p></div>'
            .'<div id="descarga">'
                .'<button type="button" id="certificado_button" class="button file" onclick="$.AltoTabancuraDescargar(this, '.(int) $IdUsuario.')">Descargar certificado</button>'
            .'</div>'
            .'<p id="at-download-status" class="at-status" role="status"></p>'
        .'</section>'
        .'<div class="at-student-grid">'
            .'<section id="informacion" class="at-panel" aria-labelledby="at-personal-title">'
                .'<h2 id="at-personal-title" class="titulo">Información personal</h2><dl class="at-facts">';
    foreach ($Datos as $Etiqueta => $Valor) {
        echo '<div><dt>'.$Etiqueta.'</dt><dd>'.$Texto($Valor).'</dd></div>';
    }
    echo '</dl></section>'
        .'<section id="vacunas" class="at-panel" aria-labelledby="at-vaccines-title">'
            .'<h2 id="at-vaccines-title" class="titulo">Registro de vacunas</h2>'
            .'<div id="listadovacunas">';

    /** VACUNAS **/
    $Vacunas = $U->GetVaccines($IdUsuario);
    if (!$Vacunas) {
        echo '<p>No hay vacunas registradas para mostrar.</p>';
    } else {
        echo '<table class="tablealumno" role="table" aria-labelledby="at-vaccines-title">'
            .'<thead role="rowgroup"><tr role="row">'
                .'<th scope="col" role="columnheader">Vacuna</th><th scope="col" role="columnheader">Dosis</th>'
                .'<th scope="col" role="columnheader">Fecha</th><th scope="col" role="columnheader">Lote</th>'
                .'<th scope="col" role="columnheader">Observación</th>'
            .'</tr></thead><tbody role="rowgroup">';
        foreach ($Vacunas as $V) {
            $Dosis = ((int) $V['Dosis'] > 0) ? (int) $V['Dosis'].'ª dosis' : '';
            switch ($V['Dosis']) {
                case 1:
                    $Dosis = '1ra dosis';
                    break;
                case 2:
                    $Dosis = '2da dosis';
                    break;
                case 3:
                    $Dosis = '3ra dosis';
                    break;
            }
            $FechaVac = CheckFecha($V['Fecha']);
            $Campos = [
                'Vacuna' => $V['Vacuna'],
                'Dosis' => $Dosis,
                'Fecha' => $FechaVac,
                'Lote' => trim($V['Lote']),
                'Observación' => $V['Observacion'],
            ];
            echo '<tr role="row">';
            foreach ($Campos as $Etiqueta => $Valor) {
                echo '<td role="cell">'
                    .'<span class="at-cell-label" aria-hidden="true">'.$Etiqueta.'</span>'
                    .'<span>'.$Texto($Valor).'</span></td>';
            }
            echo '</tr>';
        }
        echo '</tbody></table>';
    }
    echo '</div></section></div>'
        .PieAyudaPortal()
        .'</main>'
        .'<script>document.getElementById("at-certificate-title").focus({preventScroll: true});</script>';
}

function PieAyudaPortal() {
    return '<p class="at-support">¿Necesitas ayuda? <a href="mailto:vacu.altotabancura@gmail.com">vacu.altotabancura@gmail.com</a></p>';
}

function VistaDocente($data) {
    FiltrarSesion();
    echo '<main id="docentes" class="at-teacher" aria-labelledby="at-teacher-title">'
        .'<h1 id="at-teacher-title">Te damos la bienvenida al portal docente</h1>'
        .'<div class="at-teacher-welcome"><p class="at-teacher-intro">Aquí puedes consultar los registros de vacunación de los alumnos de tu universidad y descargar sus certificados.</p>'
        .'<button type="button" class="at-teacher-secondary" data-at-dialog-open="at-teacher-guide" aria-haspopup="dialog" disabled>¿Cómo busco y descargo certificados?</button></div>'
        .'<dialog id="at-teacher-guide" class="at-dialog" aria-labelledby="at-teacher-guide-title">'
            .'<button type="button" class="at-dialog-close" data-at-dialog-close aria-label="Cerrar ayuda" autofocus>×</button>'
            .'<h2 id="at-teacher-guide-title">¿Cómo busco y descargo certificados?</h2>'
            .'<ol><li>Busca por nombre, apellido o RUT, o aplica un filtro de sede, carrera o fecha.</li>'
            .'<li>Selecciona un alumno para descargar su certificado o varios para obtener un PDF consolidado.</li>'
            .'<li>Con seis o más alumnos seleccionados puedes elegir <strong>Formato tabla</strong>.</li></ol>'
            .'<p role="status" data-guide-status></p><div class="at-dialog-actions">'
            .'<button type="button" class="at-teacher-primary" data-guide-search hidden></button>'
            .'<a class="at-teacher-primary" href="mailto:vacu.altotabancura@gmail.com" data-guide-contact hidden>Contactar a Alto Tabancura</a></div>'
        .'</dialog>'
        .'<div id="sidebar"></div>'
        .'<p id="at-teacher-status" role="status" tabindex="-1"></p>'
        .'<div id="resultsrow"><div class="inicio"><span>Los resultados aparecerán aquí cuando pulses Buscar.</span></div></div>'
        .PieAyudaPortal()
        .'</main><script>$.AltoTabancuraDocente();</script>';
}

/** Sugerencia para la guía: solo una sede con alumnos visibles al docente actual. */
function SedeGuiaDocente($data) {
    $universidad = (int) Sesion('universidad');
    if ($universidad < 1) {
        throw new RuntimeException('No se pudo identificar la universidad.');
    }
    $filas = (new Usuario())->GetPaginado('', $universidad, 0, 0, '', '', 1, 2, 1);
    if (!is_array($filas)) {
        throw new RuntimeException('No se pudo consultar la sede.');
    }
    header('Content-Type: application/json; charset=UTF-8');
    echo json_encode(['sede' => $filas ? (int) $filas[0]['IdSede'] : null]);
}

function LoadTopbar($data) {
    if (Sesion('perfil') === 'docente') {
        echo '<div class="leftrow"><label class="selectall">'
            .'<input type="checkbox" id="todos" name="todos"> Seleccionar esta página</label>'
            .'<span id="at-teacher-count" role="status">0 seleccionados</span></div>'
            .'<div class="rightrow" hidden>'
                .'<button type="button" id="certificado_button" class="button file at-teacher-primary">Descargar certificados</button>'
                .'<button type="button" id="certificado_masivo_button" class="button file" hidden>Formato tabla</button>'
                .'<span id="at-teacher-min">Formato tabla desde 6 alumnos seleccionados.</span>'
            .'</div><p id="at-teacher-download" role="status"></p>';
        return;
    }
    echo ''
        .'<div class="leftrow">'
            .'<div class="selectall">'
                .'<input onclick="$.SelectAll(this)" type="checkbox" id="todos" name="todos">'
                .'<span>Seleccionar todos</span>'
            .'</div>';
    if(EsAdmin($data)) {
        echo '<div class="adminbtn selectDisable" onclick="$.LoadAlumnoForm()" title="Nuevo Alumno">'
                    .'<span>Nuevo Alumno</span>'
                    .'<div class="icon"><div class="new"></div></div>'
                .'</div>'
            .'</div>';
    }
    echo '<div class="rightrow">'
            .'<div id="certificado_button" class="button file hidden" onclick="$.GenerarMultiplesCertificados()">'
                .'<div class="icon"><div class="file"></div></div>'
                .'<span>Descargar certificados</span>'
            .'</div>'
            .'<div id="certificado_masivo_button" class="button file hidden" onclick="$.GenerarCertificadoTabla()">'
                .'<div class="icon"><div class="file"></div></div>'
                .'<span>Formato tabla</span>'
            .'</div>'
        .'</div>'
        .'';
}

function LoadResultados($data) {

    $Usuario = new Usuario();
    $Filtros = json_decode($data['filtros'],1);

    echo '<div id="topbar"></div>';

    if(EsAdmin($data)) {
        echo '<div id="usuarioform"></div>';
        echo '<table id="resultstable" class="display">
            <thead>
                <tr>
                    <th></th>
                    <th>Nombre</th>
                    <th>Rut</th>
                    <th>Fecha Nacimiento</th>
                    <th>Carrera</th>
                    <th>Sede</th>
                    <th>Universidad</th>
                    <th>Vacunas</th>
                    <th></th>
                </tr>
            </thead>
            <tbody>';
        $Busqueda = $Usuario->Get(Latin1ToUtf8($data['busqueda']), ArrayToXml($Filtros));
        foreach ($Busqueda as $usuario) {
            echo '<tr data-idusuario="'.$usuario['IdUsuario'].'">
                    <td><input class="check_usuario" type="checkbox" name="usuario" data-idusuario="'.$usuario['IdUsuario'].'" onclick="$.CheckClick()"></td>
                    <td>' . $usuario['Nombres'] . ' ' . $usuario['Apellidos'] . '</td>
                    <td>' . $usuario['Rut'] . '</td>
                    <td>' . ($usuario['FechaNacimiento'] == '1900-01-00' ? '' : $usuario['FechaNacimiento']) . '</td>
                    <td>' . $usuario['Carrera'] . '</td>
                    <td>' . $usuario['Sede'] . '</td>
                    <td>' . $usuario['Universidad'] . '</td>
                    <td>' . $usuario['Vacunas'] . '</td>
                    <td>
                        <div class="usuariobotones">
                            <div class="icon small" onclick="$.LoadUsuario('.$usuario['IdUsuario'].')" title="Editar este Usuario"><div class="edit right"></div></div>
                            <div class="icon small" onclick="$.ShowVaccines('.$usuario['IdUsuario'].')" title="Modificar Vacunas"><div class="syringe2 right"></div></div>                            
                        </div>
                    </td>
                </tr>';
        }
        echo '</tbody>
            <tfoot>
                <tr>
                    <th></th>
                    <th>Nombre</th>
                    <th>Rut</th>
                    <th>Fecha Nacimiento</th>
                    <th>Carrera</th>
                    <th>Sede</th>
                    <th>Universidad</th>
                    <th>Vacunas</th>
                    <th></th>
                </tr>
            </tfoot>
        </table>';
    }
    else {
        /* SI ES DOCENTE */
        echo '<table id="resultstable" class="display">
            <thead>
                <tr>
                    <th></th>
                    <th>Nombre</th>
                    <th>Rut</th>
                    <th>Fecha Nacimiento</th>
                    <th>Carrera</th>
                    <th>Sede</th>
                </tr>
            </thead>
            <tbody>';
            $Busqueda = $Usuario->Get($data['busqueda'], ArrayToXml($Filtros));
            foreach ($Busqueda as $usuario) {
                echo '<tr data-idusuario="'.$usuario['IdUsuario'].'">
                    <td><input class="check_usuario" type="checkbox" name="usuario" data-idusuario="'.$usuario['IdUsuario'].'" onclick="$.CheckClick()"></td>
                    <td>'.$usuario['Nombres'].' '.$usuario['Apellidos'].'</td>
                    <td>'.$usuario['Rut'].'</td>
                    <td>'.($usuario['FechaNacimiento'] == '1900-01-00' ? '' : $usuario['FechaNacimiento']).'</td>
                    <td>'.$usuario['Carrera'].'</td>
                    <td>'.$usuario['Sede'].'</td>
                </tr>';
            }
            echo '</tbody>
            <tfoot>
                <tr>
                    <th></th>
                    <th>Nombre</th>
                    <th>Rut</th>
                    <th>Fecha Nacimiento</th>
                    <th>Carrera</th>
                    <th>Sede</th>
                </tr>
            </tfoot>
        </table>';
    }
}

/**
 * Tamaños de página que ofrece la interfaz. Cualquier otro valor vuelve a 10,
 * para no generar tablas o paginaciones desmedidas ni dividir por cero.
 */
function TamanoPaginaValido($Tamano) {
    $Tamano = (int) $Tamano;
    return in_array($Tamano, [10, 20, 50, 100, 200, 500], true) ? $Tamano : 10;
}

function LoadResultadosPaginado($data) {

    $data['tamanopagina'] = TamanoPaginaValido($data['tamanopagina']);
    $Usuario = new Usuario();

    $Docente = Sesion('perfil') === 'docente';
    echo '<div id="topbar">';
    if ($Docente) {
        LoadTopbar($data);
    }
    echo '</div>';

    echo '<div id="usuarioform"></div>';
    $ControlPagina = $Docente ? 'data-teacher-size' : 'onchange="$.ActualizaFiltros(\'tamanopagina\',this.value)"';
    echo '<div id="pagesizer">'
        .'<span>Mostrar '
            .'<select class="pagesize" name="select" aria-label="Registros por página" '.$ControlPagina.'>'
                .'<option value="10">10</option>'
                .'<option value="20">20</option>'
                .'<option value="50">50</option>'
                .'<option value="100">100</option>'
                .'<option value="200">200</option>'
                .'<option value="500">500</option>'
            .'</select>'
        .' registros</span>'
        .'</div>';
    echo '<script>$(".pagesize").val($("#filtros_data div[data-tipo=\'tamanopagina\']").attr("data-valor"));</script>';

    if(EsAdmin($data)) {
        echo '<table id="resultstable" class="display">
            <thead>
                <tr>
                    <th></th>
                    <th>Nombre</th>
                    <th>Rut</th>
                    <th>Fecha Nacimiento</th>
                    <th>Carrera</th>
                    <th>Sede</th>
                    <th>Universidad</th>
                    <th>Vacunas</th>
                    <th></th>
                </tr>
            </thead>
            <tbody>';
        $Busqueda = $Usuario->GetPaginado(
                Latin1ToUtf8($data['busqueda']),
                $data['iduniversidad'],
                $data['idsede'],
                $data['idcarrera'],
                $data['fechavacunadesde'],
                $data['fechavacunahasta'],
                $data['numeropagina'],
                $data['tamanopagina'],
                $data['orderby']
        );
        foreach ($Busqueda as $usuario) {
            echo '<tr data-idusuario="'.$usuario['IdUsuario'].'">
                    <td><input class="check_usuario" type="checkbox" name="usuario" data-idusuario="'.$usuario['IdUsuario'].'" onclick="$.CheckClick()"></td>
                    <td>' . $usuario['Nombres'] . ' ' . $usuario['Apellidos'] . '</td>
                    <td>' . $usuario['Rut'] . '</td>
                    <td>' . ($usuario['FechaNacimiento'] == '1900-01-00' ? '' : $usuario['FechaNacimiento']) . '</td>
                    <td>' . $usuario['Carrera'] . '</td>
                    <td>' . $usuario['Sede'] . '</td>
                    <td>' . $usuario['Universidad'] . '</td>
                    <td>' . $usuario['Vacunas'] . '</td>
                    <td>
                        <div class="usuariobotones">
                            <div class="icon small" onclick="$.LoadUsuario('.$usuario['IdUsuario'].')" title="Editar este Usuario"><div class="edit right"></div></div>
                            <div class="icon small" onclick="$.ShowVaccines('.$usuario['IdUsuario'].')" title="Modificar Vacunas"><div class="syringe2 right"></div></div>                            
                        </div>
                    </td>
                </tr>';
        }
        echo '</tbody>
            <tfoot>
                <tr>
                    <th></th>
                    <th>Nombre</th>
                    <th>Rut</th>
                    <th>Fecha Nacimiento</th>
                    <th>Carrera</th>
                    <th>Sede</th>
                    <th>Universidad</th>
                    <th>Vacunas</th>
                    <th></th>
                </tr>
            </tfoot>
        </table>';
    }
    else {
        /* SI ES DOCENTE */
        echo '<table id="resultstable" class="display" role="table" aria-label="Alumnos encontrados">
            <thead role="rowgroup">
                <tr role="row">
                    <th scope="col" role="columnheader">Selección</th>
                    <th scope="col" role="columnheader">Nombre</th>
                    <th scope="col" role="columnheader">RUT</th>
                    <th scope="col" role="columnheader">Fecha de nacimiento</th>
                    <th scope="col" role="columnheader">Carrera</th>
                    <th scope="col" role="columnheader">Sede</th>
                </tr>
            </thead>
            <tbody role="rowgroup">';
        $Busqueda = $Usuario->GetPaginado(
            Latin1ToUtf8($data['busqueda']),
            $data['iduniversidad'],
            $data['idsede'],
            $data['idcarrera'],
            $data['fechavacunadesde'],
            $data['fechavacunahasta'],
            $data['numeropagina'],
            $data['tamanopagina'],
            $data['orderby']
        );
        foreach ($Busqueda as $usuario) {
            $Id = (int) $usuario['IdUsuario'];
            $Nombre = $usuario['Nombres'].' '.$usuario['Apellidos'];
            echo '<tr role="row" data-idusuario="'.$Id.'">'
                .'<td role="cell" class="at-teacher-select"><label class="at-teacher-choice"><input class="check_usuario" type="checkbox" name="usuario" data-idusuario="'.$Id.'" aria-label="Seleccionar a '
                .htmlspecialchars($Nombre, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8').'"></label></td>';
            $Datos = [
                'Nombre' => $Nombre,
                'RUT' => $usuario['Rut'],
                'Nacimiento' => $usuario['FechaNacimiento'] == '1900-01-00' ? '' : $usuario['FechaNacimiento'],
                'Carrera' => $usuario['Carrera'],
                'Sede' => $usuario['Sede'],
            ];
            foreach ($Datos as $Etiqueta => $Valor) {
                echo '<td role="cell"><span class="at-teacher-cell-label" aria-hidden="true">'.$Etiqueta.'</span><span>'
                    .htmlspecialchars((string) $Valor, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8').'</span></td>';
            }
            echo '</tr>';
        }
        echo '</tbody></table>';
    }

    echo '<div id="paginacion"></div>';
}

function LoadPaginacion($data) {

    $data['tamanopagina'] = TamanoPaginaValido($data['tamanopagina']);
    $Usuario = new Usuario();
    $Busqueda = $Usuario->GetPaginadoTotal(
        Latin1ToUtf8($data['busqueda']),
        $data['iduniversidad'],
        $data['idsede'],
        $data['idcarrera'],
        $data['fechavacunadesde'],
        $data['fechavacunahasta'],
        $data['numeropagina'],
        $data['tamanopagina'],
        $data['orderby']
    );
    $Total = 0;
    foreach ($Busqueda as $T) {
        $Total = $T;
    }
    $PaginaActual = $data['numeropagina'];
    $CantidadPaginas = ceil($Total / $data['tamanopagina']);

    if (Sesion('perfil') === 'docente') {
        $Pagina = (int) $PaginaActual;
        $Ultima = (int) $CantidadPaginas;
        echo '<span class="info">'.(int) $Total.' resultados</span>';
        if ($Ultima > 1) {
            echo '<nav class="paginas" aria-label="Páginas de resultados">'
                .'<button type="button" data-teacher-page="'.($Pagina - 1).'"'.($Pagina <= 1 ? ' disabled' : '').'>Anterior</button>'
                .'<span aria-current="page">Página '.$Pagina.' de '.$Ultima.'</span>'
                .'<button type="button" data-teacher-page="'.($Pagina + 1).'"'.($Pagina >= $Ultima ? ' disabled' : '').'>Siguiente</button>'
                .'</nav>';
        }
        return;
    }

    if($data['tamanopagina'] < $Total)
        echo "<div class='info'>Mostrando ".$data['tamanopagina']." de un total de ".$Total." registros </div>";
    else
        echo "<div class='info'>Mostrando ".$Total." registros</div>";
    /*echo "Cantidad de resultados: ".$Total;
    echo "Tamaño pagina: ".$data['tamanopagina'];
    echo "Cantidad de paginas: ".;*/

    $Pagina = max(1, (int) $PaginaActual);
    $Ultima = (int) $CantidadPaginas;
    // Primera, última y las cercanas a la actual; el resto se alcanza con "Ir a".
    $Visibles = array_filter(
        array_unique(array_merge([1], range($Pagina - 2, $Pagina + 2), [$Ultima])),
        fn($i) => $i >= 1 && $i <= $Ultima
    );
    sort($Visibles);

    echo '<nav class="paginas" aria-label="Páginas de resultados">';
    $Anterior = 0;
    foreach ($Visibles as $i) {
        if ($i > $Anterior + 1) {
            echo '<span aria-hidden="true">…</span>';
        }
        echo '<button type="button" class="pagina'.($i === $Pagina ? ' activa' : '').'"'
            .($i === $Pagina ? ' aria-current="page"' : '').' aria-label="Página '.$i.'"'
            .' onclick="$.ActualizaFiltros(\'numeropagina\','.$i.')">'.$i.'</button>';
        $Anterior = $i;
    }
    if (count($Visibles) < $Ultima) {
        echo '<label>Ir a <input type="number" class="irpagina" min="1" max="'.$Ultima.'" value="'.$Pagina.'"'
            .' aria-label="Ir a la página, de 1 a '.$Ultima.'" onchange="$.IrPagina(this)"></label>';
    }
    echo '</nav>';

}

function LoadAlumnoForm($data) {
    $IdUsuario = 0;
    $Form = "formAlumno";
    echo ''
        .'<div class="formulario">'
            .'<div class="titulo"><div class="icon small" onclick="" title="Datos Alumno">Datos Alumno <div class="usercard right"></div></div></div>'
            .'<form id="'.$Form.'">'
                .'<input type="hidden" name="idusuario" value="0">'
                .'<input class="adminput required" type="text" name="nombres" placeholder="Ingrese Nombres del Alumno">'
                .'<input class="adminput required" type="text" name="apellidos" placeholder="Ingrese Apellidos del Alumno">'
                .'<input class="adminput required" type="text" name="rut" placeholder="Ingrese Rut del Alumno">'
                .'<input class="adminput" type="text" name="fechanacimiento" placeholder="Ingrese Fecha de Nacimiento del Alumno" onfocus="(this.type=\'date\')">';
    CarreraSelect($data);
    SedeSelect($data);
    echo '</form>'
        .'<div class="botonesformulario">'
            .'<button class="clickable adminbtn cancel" onclick="$.CloseAlumnoForm()">Cancelar <div class="icon small" title="Cancelar"><div class="cancel right"></div></div></button>'
            .'<button class="clickable adminbtn success" onclick="$.SaveUsuario();return false;">Crear <div class="icon small" title="Grabar"><div class="okey2 right"></div></div></button>'
            .'<div id="usermessage"></div>'
        .'</div>'
        .'</div>'
        .'';
}

function LoadDocenteForm($data) {
    $IdUsuario = 0;
    $Form = "formDocente";
    echo ''
        .'<div class="formulario">'
            .'<div class="titulo"><div class="icon small" onclick="" title="Datos Alumno">Datos Docente <div class="usercard right"></div></div></div>'
                .'<form id="'.$Form.'">'
                    .'<input type="hidden" name="idusuario" value="0">'
                    .'<input class="adminput required" type="text" name="nombres" placeholder="Ingrese Nombre del Docente">'
                    .'<input class="adminput required" type="text" name="apellidos" placeholder="Ingrese Apellido del Docente">'
                    .'<input class="adminput required" type="text" name="username" placeholder="Ingrese Nombre de Usuario">';
    LoadSelectSedeByUniversidad($data);
    echo '<input class="adminput required" type="text" name="password" placeholder="Ingrese Contraseña">'
        .'</form>'
        .'<div class="botonesformulario">'
            .'<button class="clickable adminbtn cancel" onclick="$.CloseDocenteForm()">Cancelar <div class="icon small" title="Cancelar"><div class="cancel right"></div></div></button>'
            .'<button class="clickable adminbtn success" onclick="$.SaveDocente();return false;">Guardar <div class="icon small" title="Guardar"><div class="okey2 right"></div></div></button>'
            .'<div id="usermessage"></div>'
        .'</div>'
        .'</div>'
        .'';
}

function LoadDocenteAdmin($data) {
    $Docente = new Usuario();
    $Docentes = $Docente->GetDocentes();

    echo '<table id="docentetable" class="display compact">
        <thead>
            <tr>
                <th>Nombre</th>
                <th>Apellidos</th>
                <th>Username</th>
                <th>Institución</th>
                <th></th>
            </tr>
        </thead>
        <tbody>';
    foreach ($Docentes as $D) {
        $formId = "formDocente".$D['IdUsuario'];
        echo '<tr class="formulario" data-idusuario="'.$D['IdUsuario'].'">
                <td>
                    <span class="view">'.$D['Nombres'].'</span>
                </td>
                <td>
                    <span class="view">'.$D['Apellidos'].'</span>
                </td>
                <td>
                    <span class="view">'.$D['Username'].'</span>
                </td>
                <td>
                    <span class="view">'.$D['Nombre'].'</span>
                </td>
                <td>
                    <div class="formbotones view">
                        <div class="icon small" onclick="$.LoadDocente('.$D['IdUsuario'].')" title="Editar este Docente"><div class="edit right"></div></div>
                        <div class="icon small" onclick="$.DeleteDocente('.$D['IdUsuario'].')" title="Eliminar este Docente"><div class="trash right"></div></div>
                    </div>
                </td>
            </tr>';
    }
    echo '</tbody>
    </table>';
}

function LoadUsuario($data) {

    $Usuario = new Usuario();

    if(is_numeric($data['usuario'])) {
        if($PorId = $Usuario->GetById($data['usuario'])) {
            $U = $PorId[0];
        }
        else {
            $U = $Usuario->GetByRut($data['usuario'])[0];
        }
    }
    else {
        $U = $Usuario->GetByRut($data['usuario'])[0];
    }
    $IdUsuario = $U['IdUsuario'];
    $data['idusuario'] = $U['IdUsuario'];
    $Form = "formAlumno";
    echo ''
        .'<div class="formulario" data-idusuario="'.$IdUsuario.'">'
        .'<div class="titulo"><div class="icon small" onclick="" title="Datos Alumno">Datos Alumno <div class="usercard right"></div></div></div>'
        .'<form id="'.$Form.'">'
        .'<input type="hidden" name="idusuario" value="'.$U['IdUsuario'].'">'
        .'<input class="adminput required" type="text" name="nombres" placeholder="Ingrese Nombres del Alumno" value="'.$U['Nombres'].'">'
        .'<input class="adminput required" type="text" name="apellidos" placeholder="Ingrese Apellidos del Alumno" value="'.$U['Apellidos'].'">'
        .'<input class="adminput required" type="text" name="rut" placeholder="Ingrese Rut del Alumno" value="'.$U['Rut'].'">'
        .'<input class="adminput" type="text" name="fechanacimiento" placeholder="Ingrese Fecha de Nacimiento del Alumno" onfocus="(this.type=\'date\')" value="'.$U['FechaNacimiento'].'">';
    CarreraSelect($data, $U['Carrera']);
    SedeSelect($data, $U['Sede'], $U['Universidad']);
    echo '</form>'
        .'<div id="vacunasformulario">';
    VacunasFormularioUsuario($data);
    echo '</div>'
        .'<div class="botonesformulario">'
        .'<button class="clickable adminbtn cancel" onclick="$.CloseAlumnoForm()">Cancelar <div class="icon small" title="Cancelar"><div class="cancel right"></div></div></button>'
        .'<button class="clickable adminbtn cancel" onclick="$.DeleteUsuario('.$U['IdUsuario'].')">Eliminar <div class="icon small" title="Eliminar este Usuario"><div class="trashwhite right"></div></div></button>';
    if($IdUsuario > 0) {
        echo '<button id="editvaccines" class="clickable adminbtn" onclick="$.EditVaccines(this)">Editar Vacunas <div class="icon small" onclick="" title="Vacunas"><div class="syringe3 right"></div></div></button>';
    }
    echo '<button class="clickable adminbtn success" onclick="$.SaveUsuario();return false;">Guardar <div class="icon small" title="Grabar"><div class="okey2 right"></div></div></button>'
        .'<button class="clickable adminbtn cancel" onclick="$.GenerarCertificado('.$U['IdUsuario'].')">PDF <div class="icon small" title="Ver Certificado"><div class="file2 right"></div></div></button>'

        .'<div id="usermessage"></div>'
        .'</div>'
        .'</div>'
        .'';
}

function LoadDocente($data) {
    $Usuario = new Usuario();
    if(is_numeric($data['usuario'])) {
        if($PorId = $Usuario->GetById($data['usuario'])) {
            $U = $PorId[0];
        }
        else {
            $U = $Usuario->GetByRut($data['usuario'])[0];
        }
    }
    /*else {
        $U = $Usuario->GetByRut($data['usuario'])[0];
    }*/
    $IdUsuario = $U['IdUsuario'];
    $data['idusuario'] = $U['IdUsuario'];
    $Form = "formDocente";
    echo ''
        .'<div class="formulario" data-idusuario="'.$IdUsuario.'">'
        .'<div class="titulo"><div class="icon small" onclick="" title="Datos Alumno">Datos Docente <div class="usercard right"></div></div></div>'
        .'<form id="'.$Form.'">'
        .'<input type="hidden" name="idusuario" value="'.$U['IdUsuario'].'">'
        .'<input class="adminput required" type="text" name="nombres" placeholder="Ingrese Nombre del Docente" value="'.$U['Nombres'].'">'
        .'<input class="adminput required" type="text" name="apellidos" placeholder="Ingrese Apellido del Docente" value="'.$U['Apellidos'].'">'
        .'<input class="adminput required" type="text" name="username" placeholder="Ingrese Nombre de Usuario" value="'.$U['Username'].'">';
    LoadSelectSedeByUniversidad($data, $U['IdUniversidad']);
    echo '<input class="adminput required" type="text" name="password" placeholder="Ingrese Contraseña" value="******">'
        .'</form>'
        .'<div class="botonesformulario">'
        .'<button class="clickable adminbtn cancel" onclick="$.CloseDocenteForm()">Cancelar <div class="icon small" title="Cancelar"><div class="cancel right"></div></div></button>'
        .'<button class="clickable adminbtn success" onclick="$.SaveDocente();return false;">Guardar <div class="icon small" title="Guardar"><div class="okey2 right"></div></div></button>'
        .'<div id="usermessage"></div>'
        .'</div>'
        .'</div>'
        .'';
}

function CreateModifyUsuario($data) {
    $Usuario = new Usuario();
    $U = $Usuario->CreateModify(
            $data['IdUsuario'],
            $data['Nombres'],
            $data['Apellidos'],
            $data['Username'],
            $data['Rut'],
            $data['FechaNacimiento'],
            $data['IdCarrera'],
            $data['IdSede'],
            $data['Password'],
            $data['IdTipoUsuario']
    );
}

function RemoveUsuario($data) {
    $Usuario = new Usuario();
    $Usuario->Remove($data['IdUsuario']);
}

function UserMessage($data) {
    $Action = $data['action'];
    $message = $color = "";
    switch ($Action) {
        case "new":
            $color = "green";
            $message = "Usuario creado exitosamente";
            break;
        case "edit":
            $color = "green";
            $message = "Usuario actualizado exitosamente";
            break;
        case "newvac":
            $color = "green";
            $message = "Vacuna creada exitosamente";
            break;
        case "editvac":
            $color = "green";
            $message = "Vacuna actualizada exitosamente";
            break;
        case "delvac":
            $color = "red";
            $message = "Vacuna eliminada exitosamente";
            break;
        case "save":
            $color = "green";
            $message = "Usuario y vacunas actualizadas exitosamente";
            break;
        case "required":
            $color = "blue";
            $message = "Por favor ingrese los valores requeridos";
            break;
    }
    echo '<div class="usermessage '.$color.'">'
            .$message
        .'</div>';
}
