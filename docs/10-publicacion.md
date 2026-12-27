# 10 · Publicación

El sitio está en SmarterASP (IIS, PHP 8.5 y SQL Server 2016). Se publica por FTP con TLS; no hay despliegue automático. Las credenciales están en `data/credenciales.txt`, que es local. **Publicar requiere autorización explícita.**

## Antes

- [ ] Cambios en `main`, con las pruebas aprobadas.
- [ ] `php scripts/build-bundles.php` sin diferencias pendientes en Git.
- [ ] Versiones `?v=` subidas para lo que cambió.
- [ ] Lista de archivos: `git diff --name-only <commit publicado> HEAD -- src`.
- [ ] Copia de los archivos del servidor que se van a reemplazar, en `backup/`. Si el servidor tiene algo distinto de lo publicado, aclararlo antes de seguir.
- [ ] Si hay migración, respaldo de la base y ensayo en una copia.

No se suben `out/`, `log/` ni la configuración privada, y no se recrean esas carpetas: pierden el permiso de escritura.

## Base de datos

Va primero, conectado como `db_owner` y en horario de poco uso. Ejecutar la migración, comprobar la [versión instalada](03-modelo-datos.md#versión-instalada) y confirmar que los datos no cambiaron, comparando conteos o huellas por tabla.

## Aplicación

1. Subir los archivos uno a uno y comparar cada uno con el local. **`src/index.php` va al final.**
2. Volver a subir `web.config` sin cambios para reiniciar la aplicación, o reiniciar el pool en el panel.
3. Esperar uno o dos minutos. IIS puede responder 500 o mezclar versiones mientras renueva su caché; no es motivo para volver atrás.

## Comprobar

Con cuentas de prueba, sin tocar registros reales:

- [ ] La portada responde y su código muestra las versiones nuevas.
- [ ] Sin sesión, `/o/00000000000000000000000000000000.pdf` responde 401.
- [ ] Alumno: ve su ficha y descarga el certificado.
- [ ] Docente: busca, filtra y descarga dos certificados juntos.
- [ ] Administrador: las seis secciones cargan; abrir una ficha y cerrarla sin guardar.
- [ ] El cambio publicado funciona.
- [ ] `log/php_errors.log` no tiene errores nuevos.

## Volver atrás

Si algo falla, informar y decidir con el responsable. **No se restaura automáticamente.**

| Qué | Cómo |
|---|---|
| Aplicación | Reponer los archivos respaldados, `index.php` al final, y reiniciar |
| Búsqueda (003) | Ejecutar otra vez `002_rendimiento_consultas.sql` |
| Rendimiento y búsqueda (002 y 003) | Ejecutar `002_rendimiento_consultas_reversa.sql` |
| Autorización de certificados (001) | No tiene reversa: se corrige con una migración nueva, para conservar las emisiones |

Las reversas reponen procedimientos e índices sin tocar datos.
