# Certificados de vacunación · Clínica Alto Tabancura

Portal web donde los estudiantes vacunados en la clínica descargan su certificado en PDF, los docentes consultan a los alumnos de su universidad y el personal de la clínica administra los datos.

- **Producción:** http://vacunatorioaltotabancura.cl
- **Tecnología:** PHP 8.5, framework propio Valk, jQuery y SQL Server con procedimientos almacenados. No usa Composer ni requiere compilar, salvo los paquetes de JavaScript.

## Empezar

```bash
git clone git@github.com:alvaroavx/altotabancura-app-valk.git
cd altotabancura-app-valk
```

1. Levanta el laboratorio con [docs/09-entorno-local.md](docs/09-entorno-local.md).
2. Ejecuta las pruebas en una copia desechable con [tests/README.md](tests/README.md).
3. Antes de cambiar código, lee [docs/08-forma-de-trabajo.md](docs/08-forma-de-trabajo.md).

## Qué hay en el repositorio

| Ruta | Contenido |
|---|---|
| `src/` | La aplicación. Es la raíz web que se publica |
| `database/` | Esquema, procedimientos, datos ficticios y migraciones |
| `tests/` | Pruebas HTTP, SQL y de navegador |
| `scripts/` | Laboratorio, copias de prueba y paquetes de JavaScript |
| `docker/`, `compose.yaml` | Laboratorio local |
| `docs/` | Documentación. Empieza por [docs/README.md](docs/README.md) |
| `data/`, `backup/` | Respaldos locales. No se versionan; `data/` se crea al preparar el laboratorio |

El sistema trata datos de salud: ningún dato real, credencial ni respaldo va a Git, a tickets o a informes.
