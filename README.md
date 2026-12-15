# .NET AI Skills

Skill reutilizable para orientar a agentes de IA al implementar y revisar APIs
empresariales .NET. Incluye una entrada principal, `dotnet-ai-skills`, y
referencias temáticas de arquitectura, desarrollo, seguridad, operación,
calidad e interfaz. Se puede instalar en **Codex, Claude Code y OpenCode**; también
se puede empaquetar para cargarla en Claude. La base para proyectos nuevos es .NET 10.

## Qué incluye

- [Guía de uso](docs/guia-de-uso.md): instalación, invocación y ejemplos para
  crear proyectos, implementar funcionalidades y revisar código.
- [SKILL.md](SKILL.md): cuándo aplicar la skill, cómo abordar una tarea y qué
  referencias cargar según el trabajo solicitado.
- [docs/](docs/README.md): reglas y ejemplos mantenidos como una única fuente.
- [Adopción del proyecto](docs/adopcion-del-proyecto.md): decisiones que deben
  completarse al aplicar la base técnica.
- [Lista de aceptación](docs/calidad/lista-aceptacion.md): criterios para revisar
  el resultado sin cargar todos los detalles en cada tarea.
- [Comando crear proyecto](commands/crear-proyecto-dotnet.md): flujo invocable
  para generar una solución API .NET nueva en el workspace.

El repositorio se instala como una skill principal con referencias por tema:

```text
dotnet-ai-skills/
├── SKILL.md
├── agents/openai.yaml
└── docs/
    ├── arquitectura/
    ├── desarrollo/
    ├── seguridad/
    ├── operacion/
    ├── calidad/
    └── interfaz/
```

## Instalación en Codex, Claude Code y OpenCode

El paquete comparte el formato `SKILL.md` con frontmatter YAML `name` y
`description`. Mantén la carpeta con nombre **dotnet-ai-skills** y sus recursos
juntos. `agents/openai.yaml` contiene metadata de Codex; las instrucciones
comunes están en `SKILL.md` y `docs/`.

| Agente | Carpeta personal | Carpeta dentro de un proyecto |
| --- | --- | --- |
| Codex | `~/.agents/skills/dotnet-ai-skills/` | `.agents/skills/dotnet-ai-skills/` |
| Claude Code | `~/.claude/skills/dotnet-ai-skills/` | `.claude/skills/dotnet-ai-skills/` |
| OpenCode | `~/.config/opencode/skills/dotnet-ai-skills/` | `.opencode/skills/dotnet-ai-skills/` |

Rutas documentadas por [Codex](https://developers.openai.com/codex/skills/),
[Claude Code](https://code.claude.com/docs/en/skills) y
[OpenCode](https://opencode.ai/docs/skills/). `~` representa la carpeta del usuario.
Si tu cliente tiene una ruta personalizada, utiliza la configurada en ese entorno.

### Instalación personal con Git

Ejecuta solo el comando del agente elegido. Estos comandos funcionan en Bash y
PowerShell; `$HOME` se usa como ruta del usuario, sin modificar esa variable.

Codex:

```sh
git clone https://github.com/joseriospacheco/dotnet-ai-skills.git "$HOME/.agents/skills/dotnet-ai-skills"
```

Claude Code:

```sh
git clone https://github.com/joseriospacheco/dotnet-ai-skills.git "$HOME/.claude/skills/dotnet-ai-skills"
```

OpenCode:

```sh
git clone https://github.com/joseriospacheco/dotnet-ai-skills.git "$HOME/.config/opencode/skills/dotnet-ai-skills"
```

OpenCode también descubre las rutas compatibles `.agents/skills` y
`.claude/skills`. Si ya instalaste allí esta skill, normalmente no necesitas
otra copia para OpenCode. Evita versiones divergentes con el mismo nombre;
comprueba la ruta cargada cuando uses varios agentes.
[Descubrimiento y prioridad de OpenCode](https://opencode.ai/docs/skills/).

### Instalación por proyecto o sin Git

Para compartirla con un equipo, extrae el ZIP descrito abajo dentro de la carpeta
de skills de la tabla, en la raíz del proyecto. Por ejemplo, para Claude Code
debe quedar `.claude/skills/dotnet-ai-skills/SKILL.md`, junto a `docs/`. Añade los
archivos extraídos al control de versiones del proyecto si quieres distribuirlos.

También puedes copiar el paquete a una ruta personal. Conserva `SKILL.md`,
`README.md`, `ESPECIFICACION_BASE_ARQUITECTURA_DOTNET.md`, `agents/`, `docs/`
y `scripts/`. Evita una carpeta extra como `dotnet-ai-skills/dotnet-ai-skills`.

### Activación

Abre una sesión en el proyecto que quieres desarrollar y usa el mecanismo del
cliente:

| Cliente | Ejemplo de petición |
| --- | --- |
| Codex CLI o extensión IDE | `$dotnet-ai-skills` y pide crear un proyecto en `./src/Catalogo`. |
| Codex en la aplicación | Selecciona `dotnet-ai-skills` y pide crear un proyecto en `./src/Catalogo`. |
| Claude Code | `/dotnet-ai-skills` y pide crear un proyecto en `./src/Catalogo`. |
| OpenCode V2 | `@dotnet-ai-skills` y pide crear un proyecto en `./src/Catalogo`. |

En cualquier cliente también puedes cargar `dotnet-ai-skills` y pedir, por
ejemplo: `Usa la skill para revisar los handlers de este proyecto.`

En otros clientes o versiones, pide explícitamente que carguen la skill
`dotnet-ai-skills` usando su mecanismo nativo. Si no aparece, revisa la ruta,
permisos de skills y nombre de carpeta, y abre una sesión nueva. Las referencias
se resuelven desde la carpeta instalada, no desde el proyecto que se revisa.

## ZIP portable y carga en Claude

Desde una copia local del repositorio, con PowerShell 7 (`pwsh`), ejecuta:

```powershell
pwsh ./scripts/package-skill.ps1
```

Genera `dist/dotnet-ai-skills.zip`, con una carpeta raíz `dotnet-ai-skills/` y
todas sus referencias. Excluye historial Git, configuración local y salidas de
compilación. Para regenerarlo, añade `-Force`; para cambiar su ubicación, usa
`-OutputPath /ruta/dotnet-ai-skills.zip`. No necesitas PowerShell para usar las
instrucciones de la skill una vez instalada.

En Claude, carga ese ZIP desde la opción de subir skills/plugins. La interfaz
actual ofrece Plugins → Add → Upload plugin; algunas versiones conservan
Customize → Skills → Upload a skill. Requiere las capacidades de ejecución de
código y skills habilitadas. La carga en Claude es independiente de la copia
local de Claude Code. [Instrucciones oficiales de carga](https://support.claude.com/en/articles/12512180-use-skills-in-claude).

La carga del paquete no da acceso automático a tu repositorio local; el entorno
debe disponer de los archivos y las herramientas necesarios para la tarea.

### Verificación y actualización

Desde la raíz de la skill instalada:

```powershell
pwsh ./scripts/validate-repository.ps1
pwsh ./scripts/test-package.ps1
```

La primera comprobación valida estructura y enlaces. La segunda empaqueta,
extrae en las tres rutas de proyecto simuladas y verifica integridad y referencias;
no abre los clientes ni modifica instalaciones personales. CI ejecuta ambas en
Windows y Linux. La detección efectiva se comprueba invocando la skill en el cliente.

Si instalaste con Git, actualiza desde esa carpeta con `git pull --ff-only`.
Revisa primero `git status` si hiciste cambios locales. Para instalaciones por
ZIP, sustituye el paquete anterior por la nueva versión conservando tus cambios
por separado; en Claude vuelve a cargar la versión actualizada.

## Alcance

En proyectos nuevos, completa la adopción antes de implementar decisiones que
dependan del motor de datos, autenticación o despliegue. En proyectos existentes,
las instrucciones locales y las decisiones explícitas del usuario delimitan qué
convenciones se adoptan; una tarea pequeña no implica migrar todo el stack.

Los agentes pueden implementar funcionalidades, revisar cumplimiento y preparar
cambios usando estas referencias. Aplicar una skill no concede autorización
para desplegar, modificar datos de producción o publicar código.

## Compatibilidad

La base normativa está escrita para .NET 10. Antes de aplicar reglas dependientes
de plataforma, comprueba `TargetFramework`, el SDK, `Directory.Packages.props` y
los paquetes relevantes del proyecto.

| Proyecto | Tratamiento |
| --- | --- |
| .NET 10 | Aplicar la base directamente y fijar versiones en la adopción. |
| .NET 8 o .NET 9 | Aplicar principios y contratos; adaptar APIs incompatibles y documentar la desviación. |
| Otra versión o framework | No asumir compatibilidad: presentar el impacto y pedir confirmación antes de migrar. |

Una diferencia de versión no autoriza actualizar el framework como parte de una
tarea funcional. Registra una ADR cuando la adaptación cambie una convención,
un contrato público o una garantía operativa.

## Áreas

| Área | Guía de entrada |
| --- | --- |
| Arquitectura | [Capas, dependencias y estructura](docs/arquitectura/fundamentos.md) |
| Desarrollo | [Convenciones de código y tipos](docs/desarrollo/convenciones-codigo.md) |
| Seguridad | [Autenticación y autorización](docs/seguridad/autenticacion-autorizacion.md) |
| Operación | [Configuración](docs/operacion/configuracion.md), [observabilidad](docs/operacion/observabilidad.md) y [migraciones](docs/operacion/migraciones-inicializacion.md) |
| Calidad | [Pruebas](docs/calidad/pruebas.md) e [integración continua](docs/calidad/integracion-continua.md) |
| Interfaz | [Localización de calendarios](docs/interfaz/localizacion-calendarios.md) |

El [documento de entrada original](ESPECIFICACION_BASE_ARQUITECTURA_DOTNET.md)
conserva su ruta. El [mapa de documentación](docs/mapa-documentacion.md) permite
ubicar las secciones anteriores a la reorganización.

## Mantener las guías

Mantén los criterios de selección y el flujo de trabajo en `SKILL.md`. Actualiza
cada regla detallada en su guía propietaria dentro de `docs/`, sin duplicarla
en otra skill. Documenta excepciones mediante ADR y revisa enlaces y ejemplos
al cambiar contratos.

Los fragmentos de código de las referencias son ejemplos; los resultados de
compilación y pruebas deben verificarse en el proyecto donde se apliquen.
