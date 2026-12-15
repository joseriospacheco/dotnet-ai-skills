# Guía de uso de .NET AI Skills

Esta guía muestra cómo instalar la skill y pedirle al agente que cree o revise
una solución .NET. La instrucción se carga como skill; después escribes la tarea
en el chat del agente. El flujo de creación está descrito en
[crear-proyecto-dotnet](../commands/crear-proyecto-dotnet.md).

## 1. Instalar la skill

Elige el agente y ejecuta su comando en una terminal:

| Agente | Instalación personal |
| --- | --- |
| Codex | `git clone https://github.com/joseriospacheco/dotnet-ai-skills.git "$HOME/.agents/skills/dotnet-ai-skills"` |
| Claude Code | `git clone https://github.com/joseriospacheco/dotnet-ai-skills.git "$HOME/.claude/skills/dotnet-ai-skills"` |
| OpenCode | `git clone https://github.com/joseriospacheco/dotnet-ai-skills.git "$HOME/.config/opencode/skills/dotnet-ai-skills"` |

Abre una sesión nueva en el proyecto. Codex y OpenCode también descubren rutas
compartidas compatibles; consulta las rutas de proyecto y precedencia en la
[guía de instalación](../README.md#instalación-en-codex-claude-code-y-opencode).
Para Claude web, usa el ZIP y la opción de carga documentada allí; no es la misma
instalación que Claude Code.

## 2. Crear un proyecto nuevo

Abre Codex, Claude Code u OpenCode en la carpeta donde quieres trabajar. En una
sola solicitud puedes especificar nombre, ruta, motor de base de datos y versión
mayor del motor. Si omites datos, el agente te presentará un menú conversacional
para completar solo los faltantes y esperará tu respuesta antes de crear archivos.

Motores que puedes indicar, junto con su versión:

- SQL Server;
- PostgreSQL;
- MySQL o MariaDB;
- SQLite;
- otro proveedor (indica cuál).

El agente presenta una selección numerada del motor y te pide la versión mayor
correspondiente. Por ejemplo:

```text
Nombre y ruta del proyecto: Catalogo, ./src/Catalogo

Selecciona el motor de base de datos:
1. SQL Server
2. PostgreSQL
3. MySQL
4. MariaDB
5. SQLite
6. Otro (escribe el nombre)

Versión mayor: escribe la versión deseada, por ejemplo PostgreSQL 16.
```

La versión que escribas corresponde a la versión del motor (servidor), no a la
versión del proveedor NuGet. Según el motor, los paquetes candidatos son:

| Motor | ID de paquete candidato |
| --- | --- |
| SQL Server | `Microsoft.EntityFrameworkCore.SqlServer` |
| PostgreSQL | `Npgsql.EntityFrameworkCore.PostgreSQL` |
| MySQL | `MySql.EntityFrameworkCore` u `Pomelo.EntityFrameworkCore.MySql` |
| MariaDB | `Pomelo.EntityFrameworkCore.MySql` |
| SQLite | `Microsoft.EntityFrameworkCore.Sqlite` |

El agente debe comprobar en NuGet y en la documentación del proveedor qué
versión estable es compatible con el target .NET, EF Core y el motor elegidos.
Si hay más de un proveedor, te muestra las opciones y sus diferencias. Antes
de crear la solución, te presenta el motor, versión, EF Core, ID y versión del
paquete NuGet y fuente de compatibilidad para que confirmes. Centraliza luego
la versión seleccionada en `Directory.Packages.props`. Si eliges "otro", confirma
el proveedor. Las credenciales se configuran después mediante Options y variables
de entorno; nunca se solicitan en el prompt.

```text
Usa dotnet-ai-skills para crear el proyecto Catalogo en ./src/Catalogo con
PostgreSQL 16. Sigue crear-proyecto-dotnet, verifica el ID y versión del
proveedor EF Core, muéstrame el resumen de compatibilidad y espera mi confirmación
antes de generar la solución. Después ejecuta build y tests.
```

Ejemplo especificando SQL Server:

```text
Usa dotnet-ai-skills para crear la API Facturacion en ./Facturacion con SQL Server 2022.
No agregues credenciales; configura la conexión mediante Options y variables de entorno.
```

El agente confirma nombre, ruta, motor y versión. Si falta algún dato, lo pregunta
en el menú antes de continuar. Antes de escribir archivos presenta para
confirmación el ID y versión NuGet del proveedor, además de las versiones de
EF Core, .NET y motor con las que comprobó compatibilidad.

Invocación explícita según el cliente:

| Cliente | Cómo cargarla |
| --- | --- |
| Codex CLI o extensión IDE | Menciona `$dotnet-ai-skills` en la solicitud. |
| Codex en la aplicación | Selecciona `dotnet-ai-skills` desde las skills disponibles y describe la tarea. |
| Claude Code | Escribe `/dotnet-ai-skills` y agrega los detalles de la tarea. |
| OpenCode V2 | Menciona `@dotnet-ai-skills` y agrega los detalles de la tarea. |

El agente consulta el procedimiento de creación incluido en la skill. Si faltan
decisiones que cambian dependencias, seguridad o configuración, te pedirá los
valores necesarios. La guía de
[adopción del proyecto](adopcion-del-proyecto.md) enumera esas decisiones.
No incluyas contraseñas ni secretos en el prompt.

## 3. Implementar una funcionalidad

Indica el resultado, los archivos o módulos implicados y restricciones concretas.
La skill selecciona las guías temáticas relevantes. Por ejemplo:

```text
Usa $dotnet-ai-skills para agregar la consulta paginada de reservas.
Conserva los contratos existentes, aplica filtros de autorización y ejecuta
las pruebas relevantes. Resume los archivos modificados y el resultado.
```

En Claude Code y OpenCode, sustituye `$dotnet-ai-skills` por la invocación del
cliente indicada arriba.

## 4. Revisar código sin modificarlo

Pide explícitamente una revisión y que no edite archivos:

```text
Usa dotnet-ai-skills para revisar el manejo de errores de esta funcionalidad.
No modifiques archivos. Informa hallazgos con archivo, efecto y corrección sugerida.
```

## 5. Actualizar la instalación

Si instalaste con Git, entra a la carpeta de la skill y ejecuta:

```sh
git pull --ff-only
```

Si hiciste cambios locales en esa copia, revisa `git status` antes de actualizar.
Tras actualizar, inicia una nueva sesión si el agente no detecta el contenido.

## 6. Comprobar una copia local

En la carpeta del repositorio, con PowerShell 7:

```powershell
pwsh ./scripts/validate-repository.ps1
pwsh ./scripts/test-package.ps1
```

Estas comprobaciones revisan los enlaces y el ZIP en rutas temporales; no prueban
la detección de la skill dentro de los clientes. Para verificarla, abre el agente
y pídele que liste o utilice `dotnet-ai-skills`.
