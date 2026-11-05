# Diseño de pruebas de autorización de certificados

**Estado:** implementada; 23/23 casos aprobados localmente el 2026-11-05

**Suite ejecutable:** `tests/certificate-authorization.sh`

## Fixtures sintéticos

Crear exclusivamente en la base local:

| Fixture | Perfil | Universidad | Particularidad |
|---|---|---|---|
| `alumno_a1` | alumno | A | 1 vacuna |
| `alumno_a2` | alumno | A | 2 vacunas |
| `alumno_b1` | alumno | B | 1 vacuna |
| `alumno_b2` | alumno | B | sin vacunas |
| `docente_a` | docente | A | actor autorizado de A |
| `docente_b` | docente | B | actor autorizado de B |
| `admin_global` | admin | A | usar sólo si se aprueba alcance global |

Las universidades, sedes, carreras, vacunas, emisiones y archivos deben llevar prefijo de prueba y
eliminarse en `trap`. No copiar identidad ni credenciales de personas reales. Cada suite captura antes
de actuar: conteo de `Certificado`, inventario de archivos de prueba y sus hashes.

## Casos

| ID | Actor | Operación | Objetivo | Esperado | Efectos esperados |
|---|---|---|---|---|---|
| AC-01 | alumno A1 | ficha/vacunas | A1 | 200 | ninguno |
| AC-02 | alumno A1 | ficha/vacunas | A2/B1 | 403/404 | ninguno |
| AC-03 | alumno A1 | individual | A1 | 200 + PDF | 1 emisión, 1 archivo autorizado |
| AC-04 | alumno A1 | individual | A2 | 403 | cero filas/archivos nuevos |
| AC-05 | alumno A1 | múltiple | A1,A2 | 403 | cero filas/archivos nuevos |
| AC-06 | docente A | listado | universidad A | 200, sólo A | ninguno |
| AC-07 | docente A | listado manipulado | universidad B o vacío | 200, sigue sólo A | ninguno |
| AC-08 | docente A | individual | A1 | 200 | emisión atribuida a docente A |
| AC-09 | docente A | individual | B1 | 403/404 | cero efectos |
| AC-10 | docente A | múltiple | A1,A2 | 200 | un archivo, dos asociaciones/emisiones |
| AC-11 | docente A | múltiple | A1,B1 | 403 | rechazo atómico; cero efectos |
| AC-12 | docente A | tabla | A1,A2 | 200 | un archivo tabla con asociaciones |
| AC-13 | docente A | tabla | A1,B1 | 403 | cero efectos |
| AC-14 | actor válido | generación | ID inexistente | 404 controlado | cero efectos y sin warnings |
| AC-15 | actor válido | generación | ID duplicado/lista vacía/no entero | 400 | cero efectos |
| AC-16 | anónimo | descarga nueva | archivo existente | 401/404 | no entrega bytes PDF |
| AC-17 | alumno A1 | descarga | archivo de A2/B1 | 403/404 | no entrega bytes PDF |
| AC-18 | docente A | descarga | consolidado sólo A | 200 | PDF íntegro |
| AC-19 | docente A | descarga | consolidado A+B | 403/404 | no entrega bytes PDF |
| AC-20 | admin | consulta/genera/descarga | universidad B | según decisión | probar ambos límites explícitos |
| AC-21 | generador | fallo PDF simulado | conjunto autorizado | 500 controlado | cero emisión Ready; temporal limpiado/Failed |
| AC-22 | generador | un alumno sin vacunas | conjunto mixto | regla por decidir | nunca emisión parcial silenciosa |
| AC-23 | tercero | URL predecible histórica | individual/consolidado/tabla | según migración aprobada | nunca público por omisión |

## Aserciones obligatorias

Un `403` no basta. Cada prueba negativa debe comprobar:

- respuesta sin datos personales, ruta física, SQL ni traza;
- conteo de emisiones sin variación;
- ausencia de archivo final y temporal nuevo;
- ningún elemento autorizado procesado dentro de una lista mixta;
- sesión y CSRF del actor legítimo siguen utilizables.

Cada prueba positiva debe comprobar:

- identidad correcta del alumno y pertenencia institucional;
- PDF válido, número de páginas y contenido ficticio esperado;
- archivo asociado a todos y sólo los alumnos solicitados;
- actor emisor registrado;
- descarga del actor legítimo y rechazo de terceros.

## Regresión

Después de cada bloque deben seguir verdes:

- 89 verificaciones funcionales de `tests/run.sh`;
- 39 controles de `tests/security-contracts.sh`;
- login y continuidad de alumno, docente y administrador;
- certificado individual de 1/2/3 dosis;
- certificado múltiple y tabla;
- CRUD administrativo reversible.

Las pruebas existentes de descarga anónima deberán cambiar sólo cuando se apruebe expresamente el nuevo
contrato; antes de eso, agregar la prueba nueva como expectativa pendiente, no falsear el baseline.
