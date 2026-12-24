# AGENTS.md

## Propósito

Aplicación de certificados de vacunación de Clínica Alto Tabancura. Documentación reconstruida desde el repositorio: 2026-09-10.

## Antes de trabajar

Lee `README.md`, `docs/README.md`, `docs/01-arquitectura.md`, `docs/10-convenciones-valk.md`, `docs/08-seguridad.md` y `docs/11-guia-para-agentes.md`. La documentación orienta; verifica cualquier comportamiento que vayas a modificar. El código fuente está contenido en `src/`.

## Arquitectura y rutas

- `src/index.php` / `src/valk/alphonse.php`: entrada y router.
- `src/valk/gatekeeper.php`: gate dinámico `/g`.
- `src/gate/omega/`, `src/valk/ro/`: handlers/presentación.
- `src/gate/class/`: modelos de dominio.
- `src/valk/`: framework y acceso a SQL Server mediante procedimientos.

## Restricciones críticas

- No supongas que ocultar UI autoriza una operación: revisa el recorrido completo hasta SQL Server.
- El esquema y procedures no están versionados; `data/` contiene respaldos locales no versionados. Para cambios de datos pide evidencia externa, respaldo y estrategia de despliegue.
- No expongas secretos ni datos clínicos. Los riesgos prioritarios están en `docs/08-seguridad.md`.
- Mantén las convenciones Valk y actualiza documentos afectados.

## Rediseño Valk

- Antes de iniciar una fase de rediseño o cambiar la dirección visual acordada, presenta el diagnóstico de la pantalla real y la propuesta de cambios para revisión. Una vez aprobada la fase, aplica y valida los ajustes dentro de ese alcance.
- Limita cada revisión a los perfiles solicitados y conserva sus funcionalidades. Reutiliza los estilos y componentes de la aplicación. Revisa jerarquía visual, espacio útil, navegación con teclado y comportamiento móvil y de escritorio según el cambio.
- Verifica los recorridos afectados en el laboratorio con datos ficticios. Informa qué se comprobó y qué quedó pendiente. En una continuación, recupera el último acuerdo y contrástalo con Git y el estado local antes de repetir trabajo.
- Mantén las mejoras de rendimiento SQL como un alcance acotado para el final. Retoma el backlog de seguridad u operación cuando el usuario lo solicite y comunica los riesgos nuevos que afecten al trabajo en curso.

## Entrega

- Crea commits cuando el usuario lo pida, con Conventional Commits de una línea y sin coautoría. El push y el despliegue requieren autorización explícita.
