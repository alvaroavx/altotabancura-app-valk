# Publicar la mejora de rendimiento en producción

Preparado el 2026-12-24. **Pendiente de ejecutar y de autorización.** El detalle de la mejora está en [`reporte-rendimiento-2026-12-24.md`](reporte-rendimiento-2026-12-24.md).

Hay dos partes independientes. La base puede publicarse sola, con el PHP actual: así corrige la búsqueda y acelera las consultas. La demora al entrar como administrador se resuelve con la segunda parte.

## 1. Base de datos

- [ ] Respaldo completo de la base, descargado y verificado.
- [ ] Confirmar que los procedimientos de producción siguen iguales a `database/baseline`. Coincidían en el respaldo del 1 de diciembre; si alguien los cambió después, este script los reemplazaría.
- [ ] Confirmar unos 40 MB libres en la base (los índices ocupan unos 30 MB).
- [ ] En horario de poco uso, conectado como `db_owner`, ejecutar en orden:
  1. `database/migrations/002_rendimiento_consultas.sql` → `Rendimiento 002 instalado`
  2. `database/migrations/003_correccion_busqueda.sql` → `Búsqueda 003 instalada`
- [ ] Probar: "Ver alumnos" muestra 10 filas por página y buscar un nombre con apellido no repite alumnos.

En la base local ambas tardaron 1,4 s. Los scripts no modifican filas y se pueden volver a ejecutar en ese orden.

## 2. Aplicación

El último despliegue registrado en `backup/` es `0b8f0e2` (8 de diciembre). Si producción sigue en esa versión, subir estos archivos publica también **el rediseño de la interfaz** hecho desde entonces. Antes de subir, comparar con lo que hay en el servidor.

- [ ] La rama `perf/consultas-sql` ya está integrada en `main` (local, 2026-12-24). Ejecutar `php scripts/build-bundles.php` y repetir `./tests/all.sh --browser`.
- [ ] Copia de los archivos del servidor que se van a reemplazar, en `backup/deploy-<fecha>-<commit>/`.
- [ ] Subir los archivos, dejando `src/index.php` para el final. Regenerar la lista si `main` avanzó: `git diff --name-only 0b8f0e2 -- src`.

```text
src/cache/jv1.0.js
src/cache/jv1.0.php
src/cache/jx1.0.js
src/gate/actions.php
src/gate/class/cUniversidad.php
src/gate/class/cVacuna.php
src/gate/css/alto-tabancura-admin.css
src/gate/css/alto-tabancura-docente.css
src/gate/css/alto-tabancura.css
src/gate/css/sxCore.css
src/gate/js/alto-tabancura-admin.js
src/gate/js/alto-tabancura-docente.js
src/gate/js/alto-tabancura.js
src/gate/js/jxAdmin.js
src/gate/js/jxCertificado.js
src/gate/js/jxUsuario.js
src/gate/js/jxVacuna.js
src/gate/omega/xAdmin.php
src/gate/omega/xCertificado.php
src/gate/omega/xCore.php
src/gate/omega/xDashboard.php
src/gate/omega/xSede.php
src/gate/omega/xUniversidad.php
src/gate/omega/xUsuario.php
src/gate/omega/xVacuna.php
src/index.php
src/res/alto-tabancura/heebo-OFL.txt
src/res/alto-tabancura/heebo.woff2
src/res/alto-tabancura/inter-OFL.txt
src/res/alto-tabancura/inter.woff2
src/res/alto-tabancura/logo-vacunatorio.jpg
src/valk/alphonse.php
src/valk/gatekeeper.php
src/valk/js/v1.0/valk.core.js
src/valk/mu/v1.0/Scripts.php
src/valk/mu/v1.0/SqlServer.php
src/valk/ro/rLogin.php
src/valk/scripts.php
src/valk/tools/tValk.php
```

- [ ] Seguir [`valk-1.1/smoke-produccion.md`](valk-1.1/smoke-produccion.md) y medir la entrada al panel y "Ver alumnos".

## Volver atrás

| Para deshacer | Ejecutar |
|---|---|
| Solo la corrección de búsqueda (003) | `002_rendimiento_consultas.sql` otra vez |
| Toda la parte de base de datos | `002_rendimiento_consultas_reversa.sql` |
| La aplicación | Reponer los archivos respaldados |

La reversa se ensayó y recupera los procedimientos e índices originales sin tocar datos.

## Estado de la base local

Migraciones 002 y 003 instaladas el 2026-12-24 en `alto_tabancura_local`. El respaldo anterior está en `data/alto_tabancura_local_antes_rendimiento_20261224.bak` (no se versiona, contiene datos clínicos). Se restauró en una copia y coincidió.

SHA-256: `3a1e1d3bd883f41d5f185389efbe1257804bde033310c34b374210aafc5baf41`

## Sin comprobar

IIS, SQL Server 2016 y los tiempos reales del servidor. El laboratorio usa Apache y SQL Server 2019 con compatibilidad 130.
