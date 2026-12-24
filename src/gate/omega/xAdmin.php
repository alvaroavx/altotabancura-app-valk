<?php

function VistaAdmin($data) {

    FiltrarSesion();

    echo '<main id="docentes" class="at-admin" data-menu-open="true" data-admin-view="alumnos" aria-labelledby="at-admin-title">'
        .'<button type="button" id="at-admin-menu-toggle" aria-controls="at-admin-menu" aria-expanded="true" aria-label="Ocultar menú" title="Ocultar menú"></button>'
        .'<div class="at-admin-workspace">'
        .'<aside id="at-admin-menu" class="at-admin-sidebar" aria-label="Menú administrativo">'
            .'<nav class="at-admin-nav" aria-label="Secciones de administración">'
                .'<p>Personas</p>'
                .'<button type="button" data-admin-view="alumnos" title="Alumnos" aria-current="page">Alumnos</button>'
                .'<button type="button" data-admin-view="docentes" title="Docentes">Docentes</button>'
                .'<p>Catálogos</p>'
                .'<button type="button" data-admin-view="universidades" title="Universidades">Universidades</button>'
                .'<button type="button" data-admin-view="sedes" title="Sedes">Sedes</button>'
                .'<button type="button" data-admin-view="carreras" title="Carreras">Carreras</button>'
                .'<button type="button" data-admin-view="vacunas" title="Vacunas">Vacunas</button>'
            .'</nav>'
        .'</aside>'
        .'<div class="at-admin-content">'
            .'<div class="at-admin-heading"><h1 id="at-admin-title" tabindex="-1">Administración</h1></div>'
            .'<p id="at-admin-status" role="status" tabindex="-1"></p>'
            .'<div id="sidebar"></div>'
            .'<div class="cargando"></div>'
            .'<div id="resultsrow"></div></div>'
        .'</div>'
        .'<dialog id="at-admin-delete" aria-labelledby="at-admin-delete-title" aria-describedby="at-admin-delete-description">'
            .'<form method="dialog">'
                .'<h2 id="at-admin-delete-title">Confirmar eliminación</h2>'
                .'<p id="at-admin-delete-description"></p>'
                .'<div class="at-admin-dialog-actions">'
                    .'<button type="submit" value="cancelar" autofocus>Cancelar</button>'
                    .'<button type="submit" value="eliminar" class="at-admin-danger">Eliminar</button>'
                .'</div>'
            .'</form>'
        .'</dialog>'
        .'</main>'
        .'<script>$.AltoTabancuraAdmin();</script>'
        .'<script>$.LoadSidebar()</script>'
        .'<script>$.LoadAdmin()</script>';
}

function LoadAdmin($data) {

    echo '<div id="usergrid">'
             .'<button type="button" class="adminbtn selectDisable" onclick="$.LoadAlumnoForm()">Nuevo Alumno</button>'

            .'<p>Busca un alumno para consultar su ficha, editar sus datos o gestionar vacunas y certificados.</p>'

        .'</div>';

    echo ''
        .'<div id="usuarioform" class="adminform"></div>'
        .'<div id="docenteform" class="adminform"></div>';

    echo '<div id="admingrid">';

    /* ADMIN DOCENTES */
    echo '<div class="adminrow">'
            .'<div id="docentesrow" class="admincol">'
                .'<h2 class="titulo">Docentes</h2>'
                .'<div class="botonesadmin">'
                    .'<button type="button" class="adminbtn selectDisable" onclick="$.LoadDocenteForm()">Nuevo Docente</button>'
                .'</div>'
            .'<div id="doce_admin" class="results_admin"></div>'
        .'</div>';

    /* ADMIN UNIVERSIDADES CARRERAS SEDES */
    echo ''
        .'<div class="adminrow">'
            .'<div id="universidadesrow" class="admincol">'
                .'<h2 class="titulo">Universidades</h2>'
                .'<div class="botonesadmin">'
                    .'<button type="button" class="adminbtn selectDisable" onclick="$.LoadUniversidadForm()">Nueva Universidad</button>'
                .'</div>'
                .'<div id="universidadform"></div>'
                .'<div id="univ_admin" class="results_admin"></div>'
            .'</div>'
            .'<div id="carrerasrow" class="admincol">'
                .'<h2 class="titulo">Carreras</h2>'
                    .'<div class="botonesadmin">'
                    .'<button type="button" class="adminbtn selectDisable" onclick="$.LoadCarreraForm()">Nueva Carrera</button>'
            .'</div>'
            .'<div id="carreraform"></div>'
            .'<div id="carr_admin" class="results_admin"></div>'
            .'</div>'
        .'</div>'
        .'<div class="adminrow">'
            .'<div id="sedesrow" class="admincol">'
                .'<h2 class="titulo">Sedes</h2>'
                    .'<div class="botonesadmin">'
                    .'<button type="button" class="adminbtn selectDisable" onclick="$.LoadSedeForm()">Nueva Sede</button>'
            .'</div>'
            .'<div id="sedeform"></div>'
            .'<div id="sede_admin" class="results_admin"></div>'
            .'</div>'
            .'<div id="vacunasrow" class="admincol">'
                .'<h2 class="titulo">Vacunas</h2>'
                .'<div class="botonesadmin">'
                    .'<button type="button" class="adminbtn selectDisable" onclick="$.LoadVacunaForm()">Nueva Vacuna</button>'
                .'</div>'
                .'<div id="vacunaform"></div>'
                .'<div id="vacu_admin" class="results_admin"></div>'
            .'</div>'
        .'</div>'
        .'</div>'
        .'';

    echo ''
        .'<script>$.LoadDocenteAdmin()</script>'
        .'<script>$.LoadUniversidadAdmin()</script>'
        .'<script>$.LoadSedeAdmin()</script>'
        .'<script>$.LoadCarreraAdmin()</script>'
        .'<script>$.LoadVacunaAdmin()</script>'
        .'';
}