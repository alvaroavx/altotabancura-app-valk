# Auditoría técnica de autenticación

## Resultado

La contraseña inicial de un alumno se deriva de los primeros cuatro caracteres del RUT sin formato y se almacena como SHA-1 sin sal. Es un defecto confirmado y materializado, no un riesgo hipotético. Esta entrega no modifica el comportamiento.

## Hechos verificados

- `spIns_Usuario` reemplaza, para alumnos, el usuario y clave recibidos por `Fn_RutToUsername(@Rut)` y `Fn_RutToPass(@Rut)`.
- `Fn_RutToUsername` elimina puntos y guion y usa el RUT sin dígito verificador.
- `Fn_RutToPass` elimina formato, toma `LEFT(@Rut,4)` y devuelve `HASHBYTES('SHA1', ...)`.
- `spRec_Usuario_Autentificar` compara `LOWER(Username)` y `Password = HASHBYTES('SHA1', @Clave)` para usuarios publicados.
- `Usuario.Password` es `varbinary(8000)`; no existen sal, versión de algoritmo, expiración, cambio obligatorio, contador de fallos ni bloqueo.
- La tabla `Usuario` no contiene correo o teléfono separados. `Username` puede ser correo para docentes/administradores, pero para alumnos se materializa desde el RUT; no es un contacto verificado.
- El baseline no contiene `spMod_Usuario_Clave` ni `spRec_Usuario_Recuperar`, aunque el Valk genérico conserva llamadas a esos nombres. Por tanto no hay un flujo SQL recuperable demostrado para cambio o recuperación.
- No se encontró limitación de intentos en PHP, esquema o procedimiento de login.

## Inferencias pendientes de validación institucional

- No existe evidencia versionada del canal real con que se entregan credenciales.
- Que un docente o administrador use correo como `Username` no demuestra que ese correo esté verificado ni disponible para recuperar la cuenta.
- No se verificó producción ni se probaron credenciales reales.

## Propuesta mínima, sin correo obligatorio

1. Generar una contraseña inicial aleatoria por cuenta, de un solo uso, y entregarla por un canal institucional o presencial con identidad comprobada.
2. Exigir cambio en el primer acceso.
3. Permitir recuperación asistida por personal autorizado, registrando actor, cuenta, fecha y motivo; nunca revelar la clave anterior.
4. Aplicar límite progresivo de intentos por cuenta y origen, con desbloqueo controlado.
5. Migrar hashes a `password_hash`/`password_verify`, rehash oportunista y algoritmo versionado; no seguir generando SHA-1.

El esquema actual no basta: `spIns_Usuario` impide una clave aleatoria para alumnos y faltan estado de activación/cambio obligatorio y control de intentos. Se requiere al menos modificar ese procedimiento y acordar un estado persistente mínimo. La trazabilidad de recuperación debe diseñarse antes de añadirla a la migración única; no se recomienda una auditoría genérica especulativa.

## Prioridad

Crítica: abandonar la clave derivable. Alta: hash moderno y limitación de intentos. Alta: recuperación asistida verificable. Media: evaluar correo sólo cuando la institución confirme calidad y verificación de los datos.

