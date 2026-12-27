# 02 · Convenciones Valk

Valk ubica los archivos por su nombre. **Un archivo mal nombrado no se carga y no da ningún error.**

## Prefijos

| Prefijo | Carpeta | Contenido |
|:-:|---|---|
| `c` | `gate/class/` | Modelo de dominio |
| `x` | `gate/omega/` | Handler |
| `a` | `gate/alfa/` | Handler que exige `Sesion('admin')`. Hoy sin uso |
| `jx`, `sx` | `gate/js/`, `gate/css/` | Cliente y estilos de un módulo |
| `l` | `gate/lang/` | Textos |
| `r` | `valk/ro/` | Rutinas del framework |
| `t` | `valk/tools/` | Funciones globales |
| `w` | `valk/commands/` | Traits que componen `Wiss` |
| `d` | `valk/default/` | Configuración por defecto |

En las URL, `g` es el despacho, `k` es `cache/`, `o` son los documentos y `e` es el retorno de login social.

`gate/construct.php` lista los módulos. Para el módulo `Sede`, Valk carga `cSede.php`, `xSede.php`, `jxSede.js` y `sxSede.css` si existen.

## Nombres

| Elemento | Patrón | Ejemplo |
|---|---|---|
| Procedimiento | `sp<Sel\|Ins\|Del>_<Entidad>`; el framework usa `Rec` y `Mod` | `spSel_Usuario_Paginado` |
| Método de modelo | `Get`, `GetAll`, `GetBy<Campo>`, `CreateModify`, `Remove` | `Sede::GetByCarrera` |
| Vista de perfil | `Vista<Perfil>` | `VistaAlumno` |
| Fragmento | `Load<Algo>` | `LoadSedeAdmin` |
| Escritura | `CreateModify<Entidad>`, `Remove<Entidad>` | `RemoveSede` |
| Cliente | `$.<MismoNombre>` | `$.LoadSedeAdmin` |

`CreateModify` con Id `0` crea; con otro Id, actualiza. Las lecturas que empiezan con `Load`, `Vista`, `SedeGuia`, `UserMessage` o `AddVaccine` corren con la sesión cerrada: **no pueden escribir en ella**.

## Agregar una acción

1. Procedimiento en una [migración](../database/README.md).
2. Método en `gate/class/cX.php`:

   ```php
   public function GetByCampo($Campo) {
       $Datos['Campo'] = $Campo;            // la clave es el nombre del parámetro SQL
       return $this->Query('spSel_X_Campo', $Datos);
   }
   ```

3. Handler en `gate/omega/xX.php`: recibe `$data`, escribe con `echo` y no devuelve nada.

   ```php
   function LoadXPorCampo($data) {
       foreach ((new X())->GetByCampo($data['campo']) as $Fila) {
           echo '<li>'.htmlspecialchars($Fila['Nombre'], ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8').'</li>';
       }
   }
   ```

4. Registro en `gate/actions.php`: nombre, acceso (`public`, `authenticated` o `admin`), parámetros obligatorios, CSRF, perfiles y autorizador. Sin registro responde 404. **Toda escritura lleva CSRF.**
5. Cliente en `gate/js/jxX.js`. La URL y el método ya vienen configurados:

   ```javascript
   $.LoadXPorCampo = function (campo) {
       $.ajax({
           data: $.RawData("LoadXPorCampo", { "campo": campo }),
           success: function (html) { $("#destino").html(html); }
       });
   };
   ```

6. Regenerar los paquetes, agregar la acción al [catálogo](06-catalogo-acciones.md) y probar cada perfil, incluido el rechazo.

Un módulo nuevo se agrega además a `gate/construct.php`. Un trait nuevo va en dos lugares de `valk/Wiss.php`: el arreglo `$Commands` y la cláusula `use`.

## Reglas al escribir código

- Escapar todo dato que se escriba en HTML. Buena parte del código existente no lo hace; no lo copies como modelo.
- Convertir a `(int)` los identificadores que van dentro de `onclick`.
- Tomar la identidad y la universidad de `Sesion()`, nunca de `$data`.
- `Sesion('x')` devuelve el texto `'0'` si no existe. `SetSesion('x')` sin valor borra la clave.
- `FiltrarSesion()` solo escribe un script: no detiene la ejecución. El control real está en `gate/actions.php`.
- `LimpiaHtml()` convierte entidades en caracteres. No escapa ni protege.
- `SqlServer` devuelve el error como texto en vez de lanzar una excepción: comprobar `is_array()` cuando el resultado importe.
- `define()` no permite redefinir: la primera definición de una constante es la que vale.
- No escribir SQL en PHP.
- El código debe funcionar en PHP 8.5 con `E_ALL`.

## Utilidades

| Función | Uso |
|---|---|
| `ValkConfig($nombre, $defecto)` | Configuración privada |
| `ValidaSesion()`, `Sesion()`, `SetSesion()`, `CsrfToken()` | Sesión |
| `FormatearFecha($f, $formato)` | Fechas |
| `Latin1ToUtf8()`, `Utf8ToLatin1()` | Codificación; FPDF recibe Latin-1 |
| `ValkComprimir($texto)` | gzip si el navegador lo acepta |
| `LoadModulo()`, `LoadVendor()` | Carga de servicios y librerías |
