# 08 · Forma de trabajo

## Antes de cambiar

1. Partir de `main` actualizado y revisar `git status`.
2. Seguir el recorrido completo: cliente → `gate/actions.php` → handler → modelo → procedimiento. Lo que muestra la pantalla no prueba lo que permite el servidor.
3. Leer el procedimiento en `database/`. Si una migración lo redefine, vale la última.
4. Si el pedido es de interfaz y requiere tocar servidor o SQL, avisar antes de hacerlo.

## Al cambiar

- Cambios acotados al perfil y a la función pedidos, con las [convenciones Valk](02-convenciones-valk.md) y las [reglas de interfaz](07-interfaz.md).
- Un cambio de base es siempre una migración nueva, que se puede volver a ejecutar, con reversa y sin alterar datos salvo que ese sea su propósito.
- Un cambio de JavaScript o CSS sube su versión o regenera su paquete. Ver [caché](01-arquitectura.md#caché-de-javascript-y-css).
- Una pantalla que cambia puede afectar el recorrido guiado.
- La documentación afectada se actualiza en el mismo cambio.

## Verificar

- Probar en una [copia desechable](../tests/README.md), nunca contra producción ni contra la base de referencia.
- Una corrección o función nueva lleva su prueba. Los cambios de interfaz se revisan en móvil y escritorio, y con teclado.
- Informar qué se comprobó, con qué resultado, y qué quedó sin comprobar.

## Entregar

| Paso | Regla |
|---|---|
| Commit | Cuando se pide. Conventional Commits, una línea en español, sin coautoría |
| Push | Con autorización explícita |
| Producción | Con autorización explícita y según [Publicación](10-publicacion.md) |

Ejemplos: `feat(admin): ordena alumnos por columna`, `fix(admin): conserva la contraseña del docente`.

Se trabaja en un solo checkout, sobre `main` o una rama corta.

## Documentar

- Los documentos describen lo que existe hoy. Sin bitácoras, informes fechados ni capturas de evidencia.
- Una decisión nueva se agrega a [Decisiones](11-decisiones.md); si reemplaza a otra, la anterior se borra.
- Un pendiente resuelto se quita de [Pendientes](12-pendientes.md).
