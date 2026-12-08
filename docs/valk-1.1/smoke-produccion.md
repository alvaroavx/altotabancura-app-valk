# Verificación en producción después de desplegar

Checklist manual tras subir una versión por FTP. No usa datos clínicos reales: solo cuentas y entidades de prueba autorizadas. Crear esas entidades en producción es un cambio de datos y requiere la autorización de la clínica.

## Antes de subir

- [ ] Respaldo reciente de la base confirmado.
- [ ] Lista de archivos de la versión. Si cambió JS, incluir `src/cache/jx1.0.js`, `src/cache/jv1.0.js` y **`src/cache/jv1.0.php`** (sin este último los navegadores siguen usando el `jv` anterior).
- [ ] Copia de los archivos del servidor que se van a reemplazar, en `backup/deploy-<fecha>-<commit>/` (fuera de git).
- [ ] SHA-256 de cada archivo local; después de subir, comparar contra lo descargado del servidor.

## Después de subir

1. **Portada:** responde 200. En el código fuente aparecen `k/jx1.0.js?v=<n>` y `k/jv1.0.js?v=<MinorVersion>`, y el SHA-256 de esos bundles descargados coincide con el repositorio.
2. **Sin sesión:** `/o/<32 hex>.pdf` responde 401.
3. **Alumno de prueba:**
   - [ ] La ficha muestra el encabezado Observación y las etiquetas de dosis correctas.
   - [ ] "Descargar certificado" entrega un PDF con nombre y RUT de prueba; un segundo clic también descarga.
   - [ ] Tras cerrar sesión, el enlace del PDF responde 401.
4. **Docente de prueba:** buscar y filtrar; "Eliminar filtros" vuelve a buscar; seleccionar 2 alumnos de prueba y descargar el PDF múltiple.
5. **Administrador, solo sobre entidades de prueba:**
   - [ ] "Modificar un Docente" resalta la tabla de docentes; "Agregar un Docente" abre el alta (cancelar).
   - [ ] En la ficha del alumno de prueba: agregar una dosis, cambiar solo su fecha, guardar, recargar, ver que persiste y eliminarla.
   - [ ] Con la ficha abierta, "Eliminar filtros" no la cierra.
   - [ ] En el catálogo de vacunas, la edición de una vacuna sin lote muestra el campo vacío (cancelar sin guardar).
6. **Aviso de error:** en la consola del navegador, `$.ajax({data:$.RawData('AccionInexistente')})` muestra el aviso rojo.
7. **Log:** revisar `log/php_errors.log` por FTP. No debe haber entradas nuevas atribuibles a la versión.

Si un paso falla, restaurar los archivos del respaldo de esa versión y volver a verificar.
