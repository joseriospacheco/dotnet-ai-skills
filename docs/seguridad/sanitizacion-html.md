# Sanitización de HTML con HtmlSanitizer

[Índice](../README.md) · [Seguridad](seguridad-y-multiempresa.md) · [Options](../operacion/configuracion.md)

## Alcance y reglas

Los campos que admiten HTML enriquecido DEBEN declararse explícitamente en el
contrato y sanitizarse en el servidor antes de persistirlos. Usar el paquete
[HtmlSanitizer](https://www.nuget.org/packages/HtmlSanitizer/), namespace `Ganss.Xss`.
No usar expresiones regulares ni reemplazos de cadenas para limpiar HTML.

- No aplicar sanitización HTML a todos los strings: contraseñas, tokens,
  identificadores y texto plano mantienen sus validaciones específicas.
- API valida el contrato y los límites de la solicitud; Application orquesta la
  sanitización mediante una abstracción; Infrastructure implementa el adaptador.
  Domain conserva sus invariantes y recibe el contenido saneado mediante una
  factory o un método de negocio. Domain no depende de HtmlSanitizer.
- Autenticar y autorizar el recurso antes de modificarlo. Sanitizar contenido
  no reemplaza autorización, prevención de IDOR ni consultas parametrizadas.
- Usar un perfil de formato básico con lista permitida explícita. No confiar
  en los valores predeterminados del paquete: son más amplios que este perfil.
- El perfil inicial permite párrafos, listas y énfasis; no permite atributos,
  CSS, enlaces, imágenes, formularios, scripts, SVG, MathML ni contenido embebido.
- La configuración puede reducir las etiquetas del perfil, pero no ampliar
  capacidades sin revisar código, pruebas y la decisión de seguridad.
- No ofrecer un interruptor que omita la sanitización ni devolver el original
  cuando falle. No registrar el HTML original ni el resultado en logs.

HtmlSanitizer analiza y serializa HTML; puede normalizar contenido válido.
Las etiquetas no permitidas se eliminan junto con sus descendientes en este
perfil (`KeepChildNodes=false`). Documentar esta transformación en el editor.
Sanitización y validación son pasos distintos: comprobar después de limpiar
si el campo obligatorio contiene contenido significativo y cumple el límite
de negocio. Un fragmento vacío o `<p><br></p>` no demuestra contenido útil.
Esta comprobación debe interpretar el contenido, no usar regex para seguridad.

## Dependencia y distribución

Agregar el paquete únicamente a Infrastructure. Fijar una versión aprobada y
revisar sus actualizaciones de seguridad. Ejemplo verificado con `11.0.26`;
no implica actualizar automáticamente otros proyectos.

Si se usan versiones centrales:

```xml
<!-- Directory.Packages.props -->
<PackageVersion Include="HtmlSanitizer" Version="11.0.26" />
<!-- Infrastructure.csproj -->
<PackageReference Include="HtmlSanitizer" />
```

Sin administración central, especificar `Version` en `PackageReference`.
Los nombres `[NombreProyecto]` son marcadores que deben sustituirse.

### Contrato de Application

Archivo `Application/Abstractions/Security/IHtmlContentSanitizer.cs`:

```csharp
namespace [NombreProyecto].Application.Abstractions.Security;

public interface IHtmlContentSanitizer
{
    string Sanitize(string html);
}
```

Archivo independiente `Application/Common/Exceptions/HtmlContentValidationException.cs`:

```csharp
namespace [NombreProyecto].Application.Common.Exceptions;

public sealed class HtmlContentValidationException : Exception
{
    public HtmlContentValidationException()
        : base("El contenido HTML no cumple los límites permitidos.") { }
}
```

Esta excepción representa únicamente entrada nula o límites de tamaño excedidos.
El manejador HTTP central debe mapearla a `400`, código `HTML_CONTENT_INVALID`
y mensaje fijo aprobado. No copiar `Exception.Message`. Los fallos inesperados
del parser conservan el tratamiento de error interno, sin guardar el original.
Aplicar el contrato de [errores HTTP](../arquitectura/errores-http.md).

### Options de Infrastructure

Archivo `Infrastructure/Security/Html/HtmlSanitizationOptions.cs`:

```csharp
using System.ComponentModel.DataAnnotations;

namespace [NombreProyecto].Infrastructure.Security.Html;

public sealed class HtmlSanitizationOptions
{
    private static readonly HashSet<string> ApprovedTags = new(
        ["p", "br", "strong", "em", "b", "i", "u", "s", "ul", "ol", "li",
         "blockquote", "pre", "code", "div", "span"],
        StringComparer.OrdinalIgnoreCase);

    public const string SectionName = "HtmlSanitization";

    [Range(1, 100_000)]
    public int MaxInputLength { get; init; } = 20_000;

    [Range(1, 200_000)]
    public int MaxOutputLength { get; init; } = 50_000;

    [Required, MinLength(1)]
    public string[] AllowedTags { get; init; } =
        ["p", "br", "strong", "em", "b", "i", "u", "s", "ul", "ol", "li",
         "blockquote", "pre", "code", "div", "span"];

    public bool UsesApprovedTags => AllowedTags is { Length: > 0 }
        && AllowedTags.All(tag => !string.IsNullOrWhiteSpace(tag)
            && ApprovedTags.Contains(tag));
}
```

Configuración de ejemplo, válida también en producción:

```json
{
  "HtmlSanitization": {
    "MaxInputLength": 20000,
    "MaxOutputLength": 50000,
    "AllowedTags": ["p", "br", "strong", "em", "ul", "ol", "li"]
  }
}
```

Los límites cuentan unidades UTF-16 (`string.Length`); no sustituyen el límite
en bytes del cuerpo HTTP. Definir ambos y limitar concurrencia según la carga.
El resultado puede crecer por normalización y codificación, por eso se controla
también su tamaño. Ajustar los límites al almacenamiento y al caso de uso.

### Adaptador de Infrastructure

Archivo `Infrastructure/Security/Html/HtmlContentSanitizer.cs`:

```csharp
using Ganss.Xss;
using Microsoft.Extensions.Options;
using [NombreProyecto].Application.Abstractions.Security;
using [NombreProyecto].Application.Common.Exceptions;

namespace [NombreProyecto].Infrastructure.Security.Html;

public sealed class HtmlContentSanitizer : IHtmlContentSanitizer
{
    private readonly HtmlSanitizer sanitizer;
    private readonly int maxInputLength;
    private readonly int maxOutputLength;

    public HtmlContentSanitizer(IOptions<HtmlSanitizationOptions> options)
    {
        var settings = options.Value;
        maxInputLength = settings.MaxInputLength;
        maxOutputLength = settings.MaxOutputLength;

        sanitizer = new HtmlSanitizer
        {
            KeepChildNodes = false,
            AllowDataAttributes = false,
            AllowCssCustomProperties = false
        };

        sanitizer.AllowedTags.Clear();
        sanitizer.AllowedTags.UnionWith(settings.AllowedTags);
        sanitizer.AllowedAttributes.Clear();
        sanitizer.AllowedCssProperties.Clear();
        sanitizer.AllowedAtRules.Clear();
        sanitizer.AllowedSchemes.Clear();
    }

    public string Sanitize(string html)
    {
        if (html is null || html.Length > maxInputLength)
            throw new HtmlContentValidationException();

        var sanitized = sanitizer.Sanitize(html);

        if (sanitized.Length > maxOutputLength)
            throw new HtmlContentValidationException();

        return sanitized;
    }
}
```

La operación es síncrona y consume CPU: no simular asincronía con `Task.Run`.
La orquestación y persistencia del caso de uso mantienen sus APIs asíncronas.
Para campos opcionales, tratar `null` explícitamente en Application conservando
su semántica; no convertirlo silenciosamente en un string vacío.

La instancia del paquete queda privada e inmutable después de construirla.
El paquete permite llamadas concurrentes a `Sanitize` si no se modifica su
configuración ni sus propiedades estáticas durante el procesamiento. No exponer
sus colecciones ni usar eventos que cancelen eliminaciones de seguridad.

### Registro en DI

En la composición del host, con los namespaces anteriores importados:

```csharp
builder.Services.AddOptions<HtmlSanitizationOptions>()
    .BindConfiguration(HtmlSanitizationOptions.SectionName)
    .ValidateDataAnnotations()
    .Validate(options => options.UsesApprovedTags,
        "HtmlSanitization contiene etiquetas fuera del perfil aprobado.")
    .ValidateOnStart();

builder.Services.AddSingleton<IHtmlContentSanitizer, HtmlContentSanitizer>();
```

Este registro explícito debe excluirse del escaneo automático si pudiera
registrarse dos veces. No agregar dependencias scoped al singleton. Usar
`IOptions<T>` para conservar la política durante la vida del proceso; un cambio
requiere reinicio. Si se necesita recarga, construir y validar una instancia
nueva y reemplazarla atómicamente; nunca mutar la instancia compartida.

### Uso desde un handler

Fragmento ilustrativo después de obtener y autorizar el recurso; los servicios
se reciben por constructor. El método de dominio es un ejemplo del proyecto:

```csharp
var htmlSeguro = htmlSanitizer.Sanitize(command.DescripcionHtml);
recurso.ActualizarDescripcionHtml(htmlSeguro);
await unitOfWork.SaveChangesAsync(cancellationToken);
```

La factory recibe igualmente `htmlSeguro` cuando se crea una entidad. No usar
Mapster para ocultar la limpieza o saltarse las factories. Si un behavior guarda
los cambios, respetar el único responsable de guardado definido en
[Unit of Work](../arquitectura/unit-of-work.md).

## Renderizado y evolución de la política

- El resultado es un fragmento para contenido HTML de un elemento; no habilita
  su uso en atributos, URLs, JavaScript, CSS, plantillas ejecutables o scripts.
- Mantener el saneamiento del framework cliente. En Angular, usar los bindings
  normales y no introducir `bypassSecurityTrustHtml` para contenido del usuario.
  En texto plano, conservar la codificación automática. No usar `Html.Raw` con
  contenido no confiable ni crear una excepción global de confianza.
- No decodificar entidades ni concatenar HTML no confiable después de limpiar.
  Cualquier transformación posterior que introduzca marcado exige reevaluación.
- Inventariar todos los caminos de escritura: API, importación, procesos y
  herramientas administrativas. Los datos históricos no se vuelven seguros por
  instalar el paquete: planificar reprocesamiento y proteger su visualización.
- Registrar versión del paquete y revisión de la política en cada despliegue;
  ejecutar el corpus de regresión al cambiar cualquiera de ellas. Si se guarda
  una revisión por contenido, no reutilizarla tras cambiar el perfil.
- CSP es una defensa adicional; no reemplaza sanitización ni codificación.

Para habilitar enlaces o imágenes, crear un perfil separado y revisado. Definir
etiquetas, atributos, esquemas, hosts y tratamiento de URLs relativas, URLs que
empiezan por `//`, redirecciones y privacidad. `AllowedSchemes` por sí sola no
prohíbe las URLs relativas. Conservar la clasificación de atributos URI del
paquete (`UriAttributes`/`UriListAttributes`); vaciarla no bloquea esos atributos,
sino que puede desactivar su inspección. El perfil de esta guía no permite
ningún atributo ni etiqueta que cargue recursos externos.

## Pruebas y aceptación

Ejecutar pruebas automatizadas del adaptador real, además de dobles en handlers.
Interpretar el DOM resultante para comprobar etiquetas y atributos; no depender
solo de comparaciones de strings ni de que desaparezca la palabra `script`.

| Caso | Resultado requerido |
| --- | --- |
| Párrafos, listas y énfasis permitidos | Conserva el contenido y formato autorizado. |
| Scripts, iframe, object, formularios, SVG y MathML | No quedan elementos activos ni descendientes de envoltorios prohibidos. |
| Eventos, style, class, id, name y data-* | No queda ningún atributo. |
| href/src con javascript:, data:, URL relativa o //host | No queda ningún enlace, imagen ni atributo de URL. |
| HTML mal formado, entidades y anidación adversaria | El DOM cumple el perfil después de parsear y serializar. |
| Sanitizar de nuevo el corpus aprobado | Mantiene el resultado esperado; detectar regresiones de normalización. |
| Entrada o salida excede el límite | Error público 400 aprobado y ningún guardado. |
| Options con etiqueta no aprobada o límite inválido | Falla el arranque. |
| Llamadas concurrentes con contenidos distintos | Sin mezcla de contenido ni cambios en la política. |
| Fallo inesperado de procesamiento | Error interno seguro, sin persistir ni devolver el original. |
| Campos de texto plano o credenciales | No pasan por este servicio. |

Las pruebas de API verifican el envelope de errores y ausencia de HTML sensible
en respuestas de error y logs. Las de Application comprueban que creación y
actualización persisten solo el resultado saneado y siguen autorizando el recurso.

## Fuentes

- [Paquete y versiones de HtmlSanitizer](https://www.nuget.org/packages/HtmlSanitizer/).
- [Documentación y seguridad de concurrencia del proyecto](https://github.com/mganss/HtmlSanitizer).
- [Implementación oficial de las opciones y del sanitizador](https://github.com/mganss/HtmlSanitizer/blob/master/src/HtmlSanitizer/HtmlSanitizer.cs).
- [OWASP: prevención de XSS y contextos de salida](https://cheatsheetseries.owasp.org/cheatsheets/Cross_Site_Scripting_Prevention_Cheat_Sheet.html).
