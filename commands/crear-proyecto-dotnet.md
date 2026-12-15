---
description: Crear una solución API .NET nueva en el espacio de trabajo actual siguiendo la skill dotnet-ai-skills. Usar cuando el usuario pida iniciar o generar un proyecto .NET desde cero; no usar para modificar una solución existente.
argument-hint: "[ruta] [nombre de solución]"
---

# Crear una solución .NET

Este comando crea una API nueva siguiendo la skill `dotnet-ai-skills`. El agente
realiza los cambios directamente en el workspace usando las herramientas
disponibles en el cliente. No es un script de consola ni cambia de forma
permanente la instalación de Codex, Claude Code u OpenCode.

## Entrada

Acepta una ruta destino y un nombre de solución como texto libre. Si falta uno,
dedúcelo del workspace o solicítalo antes de escribir archivos. Interpreta una
ruta relativa desde la carpeta de trabajo del usuario, resuélvela y verifica
que el destino no contenga una solución existente. Si existe contenido, detente
y propón un subdirectorio vacío; no sobrescribas ni borres archivos.

El nombre debe ser un identificador .NET válido y seguro para formar nombres de
directorios, proyectos y namespaces. Si no lo es, propone la forma normalizada
antes de usarla.

## Decisiones y referencias

Lee [adopción del proyecto](../docs/adopcion-del-proyecto.md) y
[fundamentos y estructura](../docs/arquitectura/fundamentos.md). Completa las
decisiones que pueden inferirse con evidencia local. Para proveedor relacional,
autenticación, despliegue, zona horaria y otros puntos aún abiertos, pide los
valores que determinen dependencias, seguridad o configuración. No agregues
proveedores, credenciales, migraciones, seeds con datos del negocio ni servicios
externos por inferencia. No escribas secretos.

Aplica la versión de .NET 10 fijada por la guía salvo que el SDK instalado o el
usuario indiquen una versión distinta. Inspecciona `dotnet --list-sdks` y las
plantillas disponibles. No instales SDKs ni herramientas sin autorización.
Si el entorno no puede ejecutar `dotnet`, crea los archivos que pueda y declara
la verificación pendiente.

## Estructura inicial

Genera una solución con `src/` y `tests/`:

```text
[NombreSolucion]/
├── [NombreSolucion].slnx
├── Directory.Build.props
├── Directory.Packages.props
├── .editorconfig
├── src/
│   ├── [NombreSolucion].Domain/
│   ├── [NombreSolucion].Application/
│   ├── [NombreSolucion].Infrastructure/
│   └── [NombreSolucion].Api/
└── tests/
    ├── [NombreSolucion].Domain.Tests/
    ├── [NombreSolucion].Application.Tests/
    ├── [NombreSolucion].Infrastructure.Tests/
    └── [NombreSolucion].Api.IntegrationTests/
```

Usa `dotnet new` con los templates del SDK comprobados y `dotnet sln add` para
agregar proyectos. Si `slnx` no está soportado por el SDK, usa `.sln` y anota
la diferencia. Crea los cuatro proyectos productivos como bibliotecas salvo
`Api` como web, y los cuatro tests como proyectos de pruebas reconocidos por el
SDK. Agrega únicamente las referencias del diagrama de fundamentos:
Application -> Domain; Infrastructure -> Application y Domain; Api ->
Application e Infrastructure; cada test referencia el proyecto bajo prueba.

Define `TargetFramework`, nullable, implicit usings, `AnalysisLevel` y políticas
de build en `Directory.Build.props`. Centraliza las versiones de los paquetes
que realmente instalas en `Directory.Packages.props`. Mantén los archivos
válidos para el SDK y las herramientas instalados; no dejes placeholders `TODO`,
paquetes sin uso, opciones de paquetes inventadas ni credenciales.

La selección de dependencias debe respetar las guías y las decisiones de
adopción. Registra referencias de NuGet con versiones vigentes compatibles y
centralizadas. Si no puedes verificar las versiones, detente antes de agregar
los paquetes y deja el proyecto base con las dependencias estrictamente
necesarias para compilar. No asumas proveedor de base de datos ni agregues
infraestructura opcional solo por seguir un listado de ejemplos.

## Composición y archivos mínimos

- `Api/Program.cs`: host, composición y middleware existentes; endpoint mínimo
  de salud solo si la guía lo define y su registro está completo.
- Domain y Application: bibliotecas sin dependencias de ASP.NET Core o EF Core.
- Infrastructure: biblioteca preparada para implementaciones, sin conexión ni
  DbContext específico hasta decidir proveedor.
- Cada proyecto de pruebas debe compilar. Añade pruebas iniciales solo cuando
  verifiquen comportamiento real; no crees tests vacíos para completar carpetas.
- Añade `.gitignore` .NET si no existe y un README del proyecto con pasos reales
  para compilar y probar. No reemplaces archivos compartidos preexistentes.

El resultado inicial debe tener una aplicación ejecutable y referencias válidas,
pero no pretender implementar autenticación, persistencia, observabilidad,
correo u Outbox antes de definir y construir esos componentes. Añade al README
una lista concisa de decisiones pendientes, según adopción.

## Validación y entrega

Después de crear el proyecto, restaura y ejecuta `dotnet build` sobre la
solución. Ejecuta `dotnet test` si los proyectos de pruebas están configurados.
Corrige los errores causados por el scaffold y repite las validaciones afectadas.
Si el fallo depende de una decisión aún no tomada o de una limitación externa,
identifícalo con claridad. Comprueba las referencias permitidas y que no haya
secretos ni archivos generados añadidos al repositorio.

Entrega al usuario la ruta de la solución, su estructura, las decisiones
pendientes y los comandos de build/test ejecutados con su resultado. No afirmes
que compiló si no ejecutaste la compilación.
