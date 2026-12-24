<?php

$defineAction = static function (
    $name,
    $access,
    array $required = [],
    $csrf = false,
    array $profiles = [],
    $authorizer = null
) {
    return [
        'name' => $name,
        'callable' => $name,
        'access' => $access,
        'method' => 'POST',
        'required' => $required,
        'csrf' => (bool) $csrf,
        'profiles' => $profiles,
        'authorizer' => $authorizer,
    ];
};

return [
    // Acciones públicas reales.
    'LoadMidBlock' => $defineAction('LoadMidBlock', 'public', ['init']),
    'LoadHeader' => $defineAction('LoadHeader', 'public', ['init']),
    'LoadFooter' => $defineAction('LoadFooter', 'public', ['init']),
    'Autentificar' => $defineAction('Autentificar', 'public', ['usuario', 'pass', 'redsocial'], true),
    'Registrar' => $defineAction('Registrar', 'public', ['usuario', 'nombre', 'apellido', 'pass'], true),
    'RecoverPass' => $defineAction('RecoverPass', 'public', ['usuario'], true),
    'RecoverPassPush' => $defineAction('RecoverPassPush', 'public', ['pass'], true),
    'LoadCoreRecoverPass' => $defineAction('LoadCoreRecoverPass', 'public'),
    'LoadCoreRegistro' => $defineAction('LoadCoreRegistro', 'public'),
    'LoadWaitRecover' => $defineAction('LoadWaitRecover', 'public'),
    'TerminosCondiciones' => $defineAction('TerminosCondiciones', 'public'),

    // Sesión y navegación autenticada.
    'DeleteSesion' => $defineAction('DeleteSesion', 'authenticated', [], true),
    'HeartBeat' => $defineAction('HeartBeat', 'authenticated'),
    'VistaAlumno' => $defineAction('VistaAlumno', 'authenticated', [], false, ['alumno']),
    'VistaDocente' => $defineAction('VistaDocente', 'authenticated', [], false, ['docente']),
    'LoadTopbar' => $defineAction('LoadTopbar', 'authenticated', [], false, ['docente', 'admin']),
    'SedeGuiaDocente' => $defineAction('SedeGuiaDocente', 'authenticated', [], false, ['docente']),
    'LoadSidebar' => $defineAction('LoadSidebar', 'authenticated', [], false, ['docente', 'admin']),
    'LoadFilterData' => $defineAction('LoadFilterData', 'authenticated', [], false, ['docente', 'admin']),
    'LoadResultados' => $defineAction('LoadResultados', 'authenticated', ['busqueda', 'filtros'], false, ['docente', 'admin']),
    'LoadResultadosPaginado' => $defineAction('LoadResultadosPaginado', 'authenticated', [
        'busqueda', 'iduniversidad', 'idsede', 'idcarrera', 'fechavacunadesde',
        'fechavacunahasta', 'numeropagina', 'tamanopagina', 'orderby',
    ], false, ['docente', 'admin']),
    'LoadPaginacion' => $defineAction('LoadPaginacion', 'authenticated', [
        'busqueda', 'iduniversidad', 'idsede', 'idcarrera', 'fechavacunadesde',
        'fechavacunahasta', 'numeropagina', 'tamanopagina', 'orderby',
    ], false, ['docente', 'admin']),
    'LoadSelectCarrera' => $defineAction('LoadSelectCarrera', 'authenticated', [], false, ['docente', 'admin']),
    'LoadSelectCarreraBySede' => $defineAction('LoadSelectCarreraBySede', 'authenticated', ['idSede'], false, ['docente', 'admin']),
    'LoadSelectSede' => $defineAction('LoadSelectSede', 'authenticated', [], false, ['docente', 'admin']),
    'LoadSelectSedeByCarrera' => $defineAction('LoadSelectSedeByCarrera', 'authenticated', ['idCarrera'], false, ['docente', 'admin']),
    'LoadSelectUniversidad' => $defineAction('LoadSelectUniversidad', 'authenticated', [], false, ['docente', 'admin']),

    // Certificados: perfil y pertenencia del recurso se validan antes del handler.
    'GenerarCertificado' => $defineAction('GenerarCertificado', 'authenticated', ['multiple'], true, ['alumno', 'docente', 'admin'], ['CertificateAuthorization', 'authorizeGeneration']),
    'GenerarCertificadoTabla' => $defineAction('GenerarCertificadoTabla', 'authenticated', ['usuarios'], true, ['docente', 'admin'], ['CertificateAuthorization', 'authorizeTable']),

    // Acciones administrativas.
    'VistaAdmin' => $defineAction('VistaAdmin', 'admin'),
    'LoadAdmin' => $defineAction('LoadAdmin', 'admin'),
    'LoadAlumnoForm' => $defineAction('LoadAlumnoForm', 'admin'),
    'LoadDocenteForm' => $defineAction('LoadDocenteForm', 'admin'),
    'LoadDocenteAdmin' => $defineAction('LoadDocenteAdmin', 'admin'),
    'LoadUsuario' => $defineAction('LoadUsuario', 'admin', ['usuario']),
    'LoadDocente' => $defineAction('LoadDocente', 'admin', ['usuario']),
    'CreateModifyUsuario' => $defineAction('CreateModifyUsuario', 'admin', [
        'IdUsuario', 'Nombres', 'Apellidos', 'Username', 'Rut', 'FechaNacimiento',
        'IdCarrera', 'IdSede', 'Password', 'IdTipoUsuario',
    ], true),
    'RemoveUsuario' => $defineAction('RemoveUsuario', 'admin', ['IdUsuario'], true),
    'UserMessage' => $defineAction('UserMessage', 'admin', ['action']),
    'LoadCarreraAdmin' => $defineAction('LoadCarreraAdmin', 'admin'),
    'LoadCarreraForm' => $defineAction('LoadCarreraForm', 'admin'),
    'CreateModifyCarrera' => $defineAction('CreateModifyCarrera', 'admin', ['IdCarrera', 'Nombre'], true),
    'RemoveCarrera' => $defineAction('RemoveCarrera', 'admin', ['IdCarrera'], true),
    'LoadSedeAdmin' => $defineAction('LoadSedeAdmin', 'admin'),
    'LoadSedeForm' => $defineAction('LoadSedeForm', 'admin'),
    'CreateModifySede' => $defineAction('CreateModifySede', 'admin', ['IdSede', 'IdUniversidad', 'Nombre'], true),
    'RemoveSede' => $defineAction('RemoveSede', 'admin', ['IdSede'], true),
    'LoadUniversidadAdmin' => $defineAction('LoadUniversidadAdmin', 'admin'),
    'LoadUniversidadForm' => $defineAction('LoadUniversidadForm', 'admin'),
    'CreateModifyUniversidad' => $defineAction('CreateModifyUniversidad', 'admin', ['IdUniversidad', 'Nombre'], true),
    'RemoveUniversidad' => $defineAction('RemoveUniversidad', 'admin', ['IdUniversidad'], true),
    'LoadVacunaAdmin' => $defineAction('LoadVacunaAdmin', 'admin'),
    'LoadVacunaForm' => $defineAction('LoadVacunaForm', 'admin'),
    'CreateModifyVacuna' => $defineAction('CreateModifyVacuna', 'admin', ['IdVacuna', 'Vacuna', 'Lote'], true),
    'RemoveVacuna' => $defineAction('RemoveVacuna', 'admin', ['IdVacuna'], true),
    'AddVaccine' => $defineAction('AddVaccine', 'admin', ['IdUsuario']),
    'UserVaccine' => $defineAction('UserVaccine', 'admin', [
        'IdUsuarioVacuna', 'IdVacuna', 'IdUsuario', 'Numero', 'Fecha',
    ], true),
    'DetachVaccine' => $defineAction('DetachVaccine', 'admin', ['IdUsuarioVacuna'], true),
];
