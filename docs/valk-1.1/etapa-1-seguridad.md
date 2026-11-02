# Valk 1.1 · Etapa 1: seguridad del núcleo

**Estado:** bloques 1 a 4 implementados; bloque 5 investigado sin cambio funcional  
**Rama local:** `codex/valk-1.1-stage1`  
**Runtime validado:** PHP 8.5.12 en el laboratorio Docker local

## Resultado ejecutivo

La Etapa 1 reemplazó el despacho implícito de funciones por un registro explícito, normalizó los
rechazos HTTP, endureció sesiones y CSRF, y cerró rutas internas. Se conservaron `/g`, `rawdata`, los
nombres públicos y las respuestas exitosas. La autorización horizontal de certificados no se cambió:
la evidencia confirma que necesita una decisión funcional adicional.

La línea base creció de 76 a 89 verificaciones funcionales. La suite de seguridad contiene 39
controles. Ambas aprobaron en el laboratorio local al cierre de la etapa.

## Cambios por bloque

| Bloque | Cambio | Comportamiento verificable | Commit |
|---|---|---|---|
| 1 · Dispatcher | Registro de 57 acciones, política por rol y denegación por defecto | acción desconocida, helpers y admin indebido se rechazan | `a02d282` |
| 2 · Sesiones/errores | cookies `HttpOnly`/`SameSite=Lax`, expiración, regeneración y respuestas 400/401/403/404 | login/logout rotan sesión; AJAX trata rechazos centralmente | `ea32641` |
| 3 · CSRF | token ligado a sesión y encabezado AJAX central | token ausente o inválido devuelve 403 sin destruir sesión | `e84647f` |
| 4 · Rutas | rutas explícitas, contención por `realpath`, estáticos por `readfile`, retiro de pruebas/log web | traversal, PHP interno y depuración quedan inaccesibles | `e9e7c7f` |
| Cobertura | CRUD administrativo reversible y certificados múltiples/tabla | casos legítimos conservados | `4b4dd68` |
| 5 · Certificados | análisis PHP/SQL y matriz de autorización | brechas y pruebas pendientes documentadas | documentación de cierre |

Las decisiones D-03 a D-06 están registradas en `docs/decisiones/README.md`.

## Contratos preservados

- `POST /g` y el campo `rawdata`.
- Nombres públicos de acciones y parámetros heredados.
- HTML, scripts y URLs devueltos por acciones exitosas.
- Login de alumno, docente y administrador.
- Consulta docente y panel administrativo.
- Generación individual, múltiple y tabla; descarga PDF.
- PHP 8.5.12 y SQL Server del laboratorio existente.

## Cambios de comportamiento intencionales

- Una acción no registrada devuelve `404` en vez de poder invocar cualquier función global.
- Una petición mal formada devuelve `400`; falta de sesión, `401`; rol o CSRF inválido, `403`.
- `DatosSesion`, `CleanCache`, `WDTest` y helpers internos no son despachables.
- `test.php`, `valk/test.php`, `log.txt` y archivos PHP internos no son rutas públicas.
- Recursos estáticos se leen como archivos y ya no se ejecutan mediante `include`.
- El registro por defecto se escribe fuera del document root, configurable con `APP_LOG_FILE`.

## Evidencia automática

| Suite | Resultado | Cobertura destacada |
|---|---:|---|
| `tests/security-contracts.sh` | 39/39 | roles, dispatcher, sesión, CSRF, rutas, helpers y CRUD denegado |
| `tests/run.sh` | 89/89 | PHP 8.5, login, 1/2/3 vacunas, PDF, docente, admin, CRUD y múltiples |

La prueba CRUD crea, modifica y remueve lógicamente una universidad ficticia; el `trap` elimina el
fixture local aun si la suite falla. Los certificados sólo usan las cuentas ficticias `99999991` a
`99999993`, y los registros creados después de la línea base se limpian al finalizar.

## Riesgos y límites restantes

1. **Autorización horizontal de certificados — crítica y pendiente.** Un identificador recibido del
   navegador llega a procedures que no reciben al actor. La descarga tampoco exige sesión. Véase
   `autorizacion-certificados.md`.
2. **Recuperación y registro público heredados.** Están inventariados para conservar el contrato, pero
   la Etapa 0 los caracterizó como deshabilitados o incompletos; no se declara soporte funcional.
3. **Alcance de validación.** Las suites prueban el laboratorio local, no SmarterASP ni producción.
4. **Cookies seguras.** `Secure` depende de HTTPS o de `VALK_SESSION_COOKIE_SECURE`; despliegue debe
   configurarlo y comprobarlo sobre TLS real.
5. **Logs.** El destino externo evita exposición web, pero rotación, permisos y retención corresponden
   a una etapa operativa posterior.

## Commits de la Etapa 1

- `0d1225d` — decisiones D-03 a D-06.
- `a02d282` — registro y dispatcher.
- `ea32641` — sesiones y errores HTTP.
- `e84647f` — CSRF.
- `e9e7c7f` — rutas y herramientas internas.
- `4b4dd68` — cobertura administrativa y certificados múltiples.

No se realizó push, merge, despliegue ni cambio en producción.
