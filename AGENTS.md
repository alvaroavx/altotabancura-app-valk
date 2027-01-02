# AGENTS.md

> Reglas comunes de la torre de control: `~/Code/AVX/AGENTS.md` (se aplican además de este archivo; ante conflicto manda la regla específica de este repo).

## Propósito

Portal de certificados de vacunación de Clínica Alto Tabancura. El código fuente está en `src/`.

## Antes de trabajar

Lee `docs/README.md`, `docs/01-arquitectura.md`, `docs/02-convenciones-valk.md`, `docs/04-seguridad-y-permisos.md` y `docs/08-forma-de-trabajo.md`. La documentación orienta; verifica en el código cualquier comportamiento que vayas a modificar.

## Rutas

- `src/index.php` / `src/valk/alphonse.php`: entrada y router.
- `src/valk/gatekeeper.php` / `src/gate/actions.php`: despacho de `/g` y registro de acciones permitidas.
- `src/gate/omega/`, `src/valk/ro/`: handlers y presentación.
- `src/gate/class/`: modelos de dominio.
- `src/gate/js/`, `src/gate/css/`: interfaz.
- `database/`: esquema original, procedimientos y migraciones.

## Restricciones críticas

- No supongas que ocultar UI autoriza una operación: revisa el recorrido completo hasta SQL Server.
- Los cambios de datos o de esquema se hacen con una migración versionada, con respaldo, reversa y estrategia de despliegue. No modifiques datos de producción sin autorización.
- No expongas secretos ni datos clínicos. Los riesgos abiertos están en `docs/04-seguridad-y-permisos.md`.
- Mantén las convenciones Valk y actualiza los documentos afectados en el mismo cambio.

## Interfaz

- Limita cada cambio a los perfiles solicitados y conserva sus funcionalidades. Reutiliza los estilos y componentes de la aplicación. Revisa jerarquía visual, espacio útil, navegación con teclado y comportamiento móvil y de escritorio según el cambio.
- Verifica los recorridos afectados en el laboratorio con datos ficticios. Informa qué se comprobó y qué quedó pendiente. En una continuación, recupera el último acuerdo y contrástalo con Git y el estado local antes de repetir trabajo.
- Si un cambio de interfaz necesita modificar servidor o SQL, infórmalo antes de hacerlo.
- Retoma los pendientes de seguridad u operación cuando el usuario lo solicite y comunica los riesgos nuevos que afecten al trabajo en curso.

## Documentación

- Describe el estado actual, sin historia ni informes fechados: el historial está en Git.
- Los archivos de entrada de cada carpeta se llaman `README.md`.

## Entrega

- Crea commits cuando el usuario lo pida, con Conventional Commits de una línea y sin coautoría. El push y el despliegue requieren autorización explícita.
