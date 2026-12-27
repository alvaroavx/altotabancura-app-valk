# 00 · Contexto de negocio

Procedimientos Clínicos Alto Tabancura (Vitacura, Santiago) vacuna a estudiantes universitarios, sobre todo de carreras de la salud que deben acreditar su inmunización. El portal entrega ese certificado y mantiene los registros que lo respaldan.

## Quién lo usa

| Perfil | Qué hace |
|---|---|
| **Alumno** | Revisa sus datos y vacunas y descarga su propio certificado |
| **Docente** | Busca alumnos de su universidad y descarga certificados individuales, en conjunto o en formato tabla |
| **Administrador** | Mantiene alumnos, docentes, universidades, sedes, carreras y vacunas, y descarga cualquier certificado |

## Reglas

| Regla | Dónde se cumple |
|---|---|
| El usuario de un alumno es su RUT sin puntos ni dígito verificador. Su contraseña son los primeros cuatro dígitos | `Fn_RutToUsername`, `Fn_RutToPass`, `spIns_Usuario` |
| Guardar la ficha de un alumno vuelve a calcular su usuario y contraseña | `spIns_Usuario` |
| Un alumno solo ve y descarga lo suyo; un docente, lo de su universidad; un administrador, todo | `gate/class/cUsuario.php`, `spValk11_*`. Hay una [excepción por corregir](04-seguridad-y-permisos.md#riesgos-abiertos) |
| Sin vacunas registradas no se emite el certificado individual ni el conjunto | `CertificateAuthorization::authorizeGeneration` |
| El formato tabla se ofrece desde seis alumnos marcados y muestra hasta cinco dosis por alumno | `$.CheckClick`, `spSel_Usuario_CertificadoTabla` |
| El código de validación del certificado es el MD5 del RUT y no cambia entre emisiones | `gate/omega/xCertificado.php` |
| Cada emisión queda registrada con su autor y sus alumnos | `ValkCertificateDocument`, `Certificado` |
| Eliminar marca el registro como «Removido». Quitar una dosis sí borra la fila | `spDel_*` |
| Una universidad, sede, carrera o vacuna en uso no se puede eliminar | Solo en la interfaz. Ver [pendientes](12-pendientes.md) |
| Los docentes se guardan con la carrera 37, «Sin Carrera» | `$.SaveDocente` |
| Una fecha de nacimiento del año 1900 significa «sin dato» y no se muestra | `spSel_Usuario_Certificado` |

## Vocabulario

| Término | Significado |
|---|---|
| **Valk** | Framework PHP propio, en `valk/` |
| **Gate** | La aplicación montada sobre Valk, en `gate/` |
| **Omega** | Handlers de la aplicación, `gate/omega/x*.php` |
| **Alphonse** | Router y servidor de archivos |
| **Gatekeeper** | Despacho de `POST /g` |
| **Wiss** | Clase base de los modelos: da acceso a los servicios de Valk |
| **Steins** | Conexión a la base de datos |
| **Lote o folio** | Lote de la vacuna. En la base es `Vacuna.Folio` |
| **Dosis** | Número de dosis. En la base es `UsuarioVacuna.Numero` |
