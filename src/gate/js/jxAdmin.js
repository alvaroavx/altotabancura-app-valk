/**
 * JS Admin
 * **/

/** OPCIONES BARRA LATERAL **/
$.IsAdminUp = function() {
    // El panel está cargado si sus columnas existen en el DOM.
    return $('#resultsrow #docentesrow').length > 0;
};
$.SidebarFocus = function(seccion) {
    if(!$.IsAdminUp()) {
        $.LoadAdmin("focus", seccion);
    }
    else {
        $('.admincol').removeClass("active");
        if(seccion==="universidad")
            $('#universidadesrow').addClass("active");
        else if (seccion==="sede")
            $('#sedesrow').addClass("active");
        else if(seccion==="carrera")
            $('#carrerasrow').addClass("active");
        else if(seccion==="vacuna")
            $('#vacunasrow').addClass("active");
        else if(seccion==="docente")
            $('#docentesrow').addClass("active");
    }
};
$.SidebarNew = function (seccion) {
    if(!$.IsAdminUp()) {
        $.LoadAdmin("new", seccion);
    }
    else {
        if(seccion==="universidad")
            $.LoadUniversidadForm();
        else if(seccion==="sede")
            $.LoadSedeForm();
        else if(seccion==="carrera")
            $.LoadCarreraForm();
        else if(seccion==="vacuna")
            $.LoadVacunaForm();
    }
};
$.AddAlumno = function () {
    if(!$.IsAdminUp()) {
        $.LoadAdmin("focus", "alumno");
    }
    else {
        $.LoadAlumnoForm();
    }
};
$.EditAlumno = function () {
    $.LoadResultados();
    $('#adminbutton').click();
};
$.AddDocente = function () {
    if(!$.IsAdminUp()) {
        $.LoadAdmin("new", "docente");
    }
    else {
        $.LoadDocenteForm();
    }
};
$.EditDocente = function () {
    /*$.LoadResultados();
    $('#adminbutton').click();*/
    console.log('MOSTRAR DOCENTES');
};
$.ShowSidebar = function () {
    var sidebar = $("#sidebar");
    if(sidebar.css("display")==="block") {
        sidebar.css("display","none")
    }
    else {
        sidebar.css("display","block")
    }
};

/**
 * Carga la vista COMPLETA para los administradores
 * @constructor
 */
$.VistaAdmin = function(){
    $.FootPrint('administracion');
    $.ajax({
        data: $.RawData("VistaAdmin"),
        success: function (response) {
            $("#midblock").html(response);
        },
        complete: function(){
        }
    });
};

/**
 * Carga contenido del Admin
 * @constructor
 */
$.LoadAdmin = function(action=null, seccion=null){
    $.FootPrint('administracion');
    $.ajax({
        data: $.RawData("LoadAdmin"),
        success: function (response) {
            $("#resultsrow").html(response);
        },
        complete: function(){
            if(action==="new") {
                if (seccion === "universidad")
                    $.LoadUniversidadForm();
                else if (seccion === "sede")
                    $.LoadSedeForm();
                else if (seccion === "carrera")
                    $.LoadCarreraForm();
                else if (seccion === "vacuna")
                    $.LoadVacunaForm();
                else if (seccion === "docente")
                    $.LoadDocenteForm();
            }
            else if (action==="focus") {
                if(seccion==="universidad")
                    $('#universidadesrow').addClass("active");
                else if (seccion==="sede")
                    $('#sedesrow').addClass("active");
                else if(seccion==="carrera")
                    $('#carrerasrow').addClass("active");
                else if(seccion==="vacuna")
                    $('#vacunasrow').addClass("active");
                else if(seccion==="alumno")
                    $.LoadAlumnoForm();
                else if(seccion==="docente")
                    $('#docentesrow').addClass("active");
            }
        }
    });
};

/**
 * Muestra u oculta el formulario de edición del elemento enviado
 * @param elem
 * @constructor
 */
$.EditThis = function(elem) {
    var tr = $(elem).closest("tr");
    if(tr.find(".view").hasClass("hidden")) {
        tr.find(".view").removeClass("hidden");
        tr.find(".rework").addClass("hidden");
    }
    else {
        /* Las listas largas llegan una vez por tabla y se copian al editar */
        tr.find("select[data-opciones]").each(function(){
            var actual = $(this).val();
            $(this).html($("#" + $(this).attr("data-opciones")).html()).removeAttr("data-opciones");
            if(actual) $(this).val(actual);
        });
        tr.find(".view").addClass("hidden");
        tr.find(".rework").removeClass("hidden");
        tr.find('input').focus();
    }
};

