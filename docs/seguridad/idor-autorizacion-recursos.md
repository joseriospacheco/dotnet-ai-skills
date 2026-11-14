# Prevención de IDOR y autorización por recurso

[Índice](../README.md) · [Autenticación](autenticacion-autorizacion.md) · [Multiempresa](seguridad-y-multiempresa.md)

IDOR aparece cuando un identificador controlado por el cliente permite acceder
a un objeto sin comprobar los permisos sobre ese objeto. En APIs se relaciona
con BOLA (Broken Object Level Authorization). Autenticación, roles generales,
GUID y aislamiento por empresa no sustituyen la autorización por recurso.

<a id="tema-regla-idor"></a>

## Regla de acceso

Toda operación que utilice una referencia a un recurso DEBE verificar en el
servidor que la identidad actual puede realizar esa acción sobre ese recurso.
Se aplica a lecturas, creación de relaciones, cambios, bajas, archivos,
exportaciones y lotes, incluidos usuarios de la misma empresa.

La política puede basarse en titularidad, participación, asignación o permisos
específicos del recurso. No se asume que toda entidad deba pertenecer a un único
usuario. El ejemplo siguiente utiliza una política concreta y sencilla: solo
el propietario puede consultar o eliminar el recurso dentro de su empresa.

## Supuestos del ejemplo

`Recurso` representa una entidad genérica con Id, Nombre, EmpresaId y
PropietarioId. Los identificadores son Guid y los datos de propiedad no cambian
durante la operación del ejemplo. Si la base ya define campos equivalentes, se
reutilizan; no se duplican. Los fragmentos muestran las piezas de esta
funcionalidad y deben integrarse con los tipos, namespaces y registros reales
del proyecto. No reemplazan la entidad ilustrativa de otras guías.

Los contratos HTTP se mantienen en API, los mensajes y contratos de consulta en
Application, y las consultas EF Core en Infrastructure. Cada tipo se declara
en su archivo, salvo cada pareja Command/handler o Query/handler.

### Contexto validado en el servidor

Archivo `Application/Abstractions/Security/IUsuarioActual.cs`:

```csharp
namespace [NombreProyecto].Application.Abstractions.Security;

public interface IUsuarioActual
{
    Guid UsuarioId { get; }
    Guid EmpresaId { get; }
}
```

El adaptador de identidad usa cookie o JWT ya validados, y la pertenencia a la
empresa comprobada por el servidor. Sus valores no se obtienen del body, query
string ni de un header libre. Si no hay identidad o contexto válido, se rechaza
la solicitud según las reglas de autenticación antes de consultar datos;
no se utiliza Guid.Empty ni una empresa predeterminada como fallback.

### Result y contrato de consulta de Application

Archivo `Application/Features/Recursos/Results/RecursoPrivadoResult.cs`:

```csharp
namespace [NombreProyecto].Application.Features.Recursos.Results;

public sealed record RecursoPrivadoResult(Guid Id, string Nombre);
```

Archivo `Application/Abstractions/QueryServices/IRecursoQueryService.cs`.
Estos miembros se integran en el contrato existente de la funcionalidad:

```csharp
using [NombreProyecto].Application.Features.Recursos.Results;
using [NombreProyecto].Domain.Entities;

namespace [NombreProyecto].Application.Abstractions.QueryServices;

public interface IRecursoQueryService
{
    Task<RecursoPrivadoResult?> GetOwnedByIdAsync(
        Guid recursoId, CancellationToken cancellationToken);

    Task<Recurso?> GetOwnedForUpdateAsync(
        Guid recursoId, CancellationToken cancellationToken);
}
```

El llamador proporciona el recurso objetivo, no el propietario cuya identidad
deba asumir la consulta. El contrato no expone IQueryable ni DbContext.

### Consulta autorizada en Infrastructure

Archivo `Infrastructure/Persistence/QueryServices/Recursos/EfRecursoQueryService.cs`:

```csharp
using Mapster;
using Microsoft.EntityFrameworkCore;
using [NombreProyecto].Application.Abstractions.QueryServices;
using [NombreProyecto].Application.Abstractions.Security;
using [NombreProyecto].Application.Features.Recursos.Results;
using [NombreProyecto].Domain.Entities;

namespace [NombreProyecto].Infrastructure.Persistence.QueryServices.Recursos;

public sealed class EfRecursoQueryService(
    AppDbContext dbContext,
    IUsuarioActual usuarioActual,
    TypeAdapterConfig mapsterConfig) : IRecursoQueryService
{
    public async Task<RecursoPrivadoResult?> GetOwnedByIdAsync(
        Guid recursoId,
        CancellationToken cancellationToken) =>
        await RecursosPropios(recursoId)
            .AsNoTracking()
            .ProjectToType<RecursoPrivadoResult>(mapsterConfig)
            .SingleOrDefaultAsync(cancellationToken);

    public async Task<Recurso?> GetOwnedForUpdateAsync(
        Guid recursoId,
        CancellationToken cancellationToken) =>
        await RecursosPropios(recursoId)
            .AsTracking()
            .SingleOrDefaultAsync(cancellationToken);

    private IQueryable<Recurso> RecursosPropios(Guid recursoId)
    {
        var usuarioId = usuarioActual.UsuarioId;
        var empresaId = usuarioActual.EmpresaId;

        return dbContext.Recursos.Where(recurso =>
            recurso.Id == recursoId &&
            recurso.EmpresaId == empresaId &&
            recurso.PropietarioId == usuarioId);
    }
}
```

El IQueryable es privado de Infrastructure. Los filtros se aplican antes de
materializar y la lectura proyecta únicamente los datos necesarios. La consulta
para modificar devuelve una entidad rastreada del mismo contexto que utiliza
IUnitOfWork. Los filtros globales de tenant son defensa adicional; no eliminan
la comprobación del permiso de usuario sobre cada recurso.

La configuración de proyección reside en
`Infrastructure/Persistence/QueryServices/Recursos/Mapping/RecursoPrivadoProjectionConfig.cs`:

```csharp
public sealed class RecursoPrivadoProjectionConfig : IRegister
{
    public void Register(TypeAdapterConfig config) =>
        config.NewConfig<Recurso, RecursoPrivadoResult>();
}
```

Los imports de Mapster y de los tipos siguen las rutas anteriores. El registro
de QueryService y del adaptador de identidad es scoped; la configuración Mapster
se incorpora a la instancia del host, según [mapeo](../arquitectura/contratos-y-mapeo.md).

### Query y handler en el mismo archivo

Archivo `Application/Features/Recursos/Queries/ObtenerRecursoPropio/ObtenerRecursoPropioQuery.cs`:

```csharp
using Mediator;
using [NombreProyecto].Application.Abstractions.QueryServices;
using [NombreProyecto].Application.Common.Exceptions;
using [NombreProyecto].Application.Features.Recursos.Results;

namespace [NombreProyecto].Application.Features.Recursos.Queries.ObtenerRecursoPropio;

public sealed record ObtenerRecursoPropioQuery(Guid RecursoId)
    : IQuery<RecursoPrivadoResult>;

public sealed class ObtenerRecursoPropioQueryHandler(
    IRecursoQueryService queryService)
    : IQueryHandler<ObtenerRecursoPropioQuery, RecursoPrivadoResult>
{
    public async ValueTask<RecursoPrivadoResult> Handle(
        ObtenerRecursoPropioQuery query,
        CancellationToken cancellationToken) =>
        await queryService.GetOwnedByIdAsync(query.RecursoId, cancellationToken)
        ?? throw new NotFoundException("Recurso no disponible.");
}
```

El error público es el mismo si no existe el recurso o si queda fuera del ámbito
permitido. No se ejecuta una segunda consulta sin filtros para informar si el
recurso pertenece a otra persona o empresa.

### Command y handler para una baja autorizada

Archivo `Application/Features/Recursos/Commands/EliminarRecursoPropio/EliminarRecursoPropioCommand.cs`:

```csharp
using Mediator;
using [NombreProyecto].Application.Abstractions.Persistence;
using [NombreProyecto].Application.Abstractions.QueryServices;
using [NombreProyecto].Application.Abstractions.Repositories;
using [NombreProyecto].Application.Common.Exceptions;
using [NombreProyecto].Domain.Entities;

namespace [NombreProyecto].Application.Features.Recursos.Commands.EliminarRecursoPropio;

public sealed record EliminarRecursoPropioCommand(Guid RecursoId) : ICommand<Guid>;

public sealed class EliminarRecursoPropioCommandHandler(
    IRecursoQueryService queryService,
    IRepository<Recurso> repository,
    IUnitOfWork unitOfWork)
    : ICommandHandler<EliminarRecursoPropioCommand, Guid>
{
    public async ValueTask<Guid> Handle(
        EliminarRecursoPropioCommand command,
        CancellationToken cancellationToken)
    {
        var recurso = await queryService.GetOwnedForUpdateAsync(
            command.RecursoId, cancellationToken)
            ?? throw new NotFoundException("Recurso no disponible.");

        repository.Remove(recurso);
        await unitOfWork.SaveChangesAsync(cancellationToken);
        return recurso.Id;
    }
}
```

Este ejemplo asume que la política permite baja física y que la integridad
relacional la respalda. Si el dominio requiere restricciones adicionales o
baja lógica, se ejecutan sus métodos antes de guardar, según
[la regla de baja](../arquitectura/api-http.md#tema-baja-de-entidades-inmutables).
La autorización se realiza antes de marcar la entidad para borrar. Un rechazo
no ejecuta Remove, SaveChanges ni efectos de negocio.

El endpoint DELETE espera el Command y devuelve 204 sin cuerpo. El endpoint GET
adapta RecursoPrivadoResult a un Response propio de API y devuelve el envelope
de éxito definido en [respuestas](../arquitectura/respuestas-api.md). Ambos
declaran RequireAuthorization: esto autentica/protege la operación general,
pero no sustituye el filtro por recurso de las consultas anteriores.

## Límites que deben conservarse

- No se permite acceso sin validar solo porque el ID sea un GUID, esté oculto
  en la interfaz o proceda de un enlace previamente mostrado.
- No se usa el GetById genérico como fallback cuando la consulta autorizada no
  devuelve resultados. Tampoco se adjunta una entidad fabricada desde un ID
  del Request para actualizarla o eliminarla sin verificar acceso.
- En altas y cambios, los identificadores de objetos relacionados también se
  validan contra la acción y ámbito autorizados. Una ruta padre/hijo comprueba
  la relación real entre ambos, no solo que cada identificador exista.
- Una operación por lotes verifica todos los objetos solicitados antes de
  modificar; la política base es rechazar el lote si alguno no está autorizado,
  sin commits parciales ni revelar cuáles existen fuera del ámbito del usuario.
- Las excepciones de administrador, profesional o soporte requieren políticas
  explícitas por acción y ámbito; no desactivan los filtros de forma general.
- Si propietario, membresía o permisos relevantes pueden cambiar entre lectura
  y escritura, se define una estrategia de consistencia: por ejemplo, un token
  de concurrencia actualizado al cambiar la titularidad, o una mutación
  condicionada por el mismo ámbito autorizado. La consulta previa por sí sola
  no impide cambios concurrentes de autorización.

## Comprobaciones de aceptación

Las pruebas de integración utilizan el motor real y comprueban tanto la respuesta
como los datos persistidos y los efectos de negocio:

| Escenario | Resultado esperado |
| --- | --- |
| Propietario accede a su recurso en su empresa | Lectura o acción permitida según la política. |
| Otro usuario de la misma empresa cambia el ID | 404 genérico, sin datos ni modificaciones. |
| Usuario de otra empresa utiliza un ID válido | 404 genérico, sin datos ni modificaciones. |
| Usuario no autenticado | 401 antes de acceder al recurso. |
| Cliente manipula propietario, tenant o relación padre/hijo | No obtiene permisos adicionales. |
| Lote mezcla objetos permitidos y ajenos | Se rechaza sin aplicar cambios parciales. |
| Política de administrador con ámbito limitado | Solo permite los recursos y acciones definidos. |
| Titularidad cambia concurrentemente, si se admite | La operación no usa permisos obsoletos para completar la mutación. |

Además de GET y DELETE, se cubren PUT/PATCH, creación de relaciones y descargas
cuando existan. Los rechazos usan [ApiErrorResponse](../arquitectura/respuestas-api.md)
y la política de mensajes públicos, sin revelar recursos fuera del ámbito.

Referencias: [OWASP IDOR Prevention](https://cheatsheetseries.owasp.org/cheatsheets/Insecure_Direct_Object_Reference_Prevention_Cheat_Sheet.html)
y [OWASP API1:2023 BOLA](https://api-security.owasp.org/editions/2023/en/0xa1-broken-object-level-authorization/).
