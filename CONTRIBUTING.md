# Guia de Contribucion, Convenciones y Buenas Practicas (IE5)

Este documento define las normas colaborativas del proyecto **Microservicio de Clientes (DOY0101)** en un marco de desarrollo agil (Scrum/Kanban con integracion y entrega continua).

## 1. Estrategia de Ramificacion (GitFlow adaptado a Cloud)

| Rama | Tipo | Proposito | Politica de proteccion |
|---|---|---|---|
| `main` | Permanente | Codigo productivo estable, desplegable y etiquetado con tags semanticos (`vX.Y.Z`). | Protegida: sin push directo, requiere PR aprobado + pipeline en verde + aprobacion de entorno `production`. |
| `develop` | Permanente | Rama de integracion continua donde convergen las funcionalidades del sprint. | Protegida: integracion via PR, dispara pipeline CI/CD completo en cada push. |
| `feature/<descripcion>` | Temporal | Desarrollo de una nueva funcionalidad o historia de usuario a partir de `develop`. | Se fusiona hacia `develop` via PR y se elimina tras el merge. |
| `hotfix/<descripcion>` | Temporal | Correccion urgente de un incidente en produccion creada desde `main`. | Se fusiona mediante PR hacia `main` y se sincroniza con `develop`. |

## 2. Convencion de Commits (Conventional Commits)

Todos los commits deben seguir el formato `<tipo>(<alcance>): <descripcion breve>` e incluir en el cuerpo el detalle de la decision tecnica y configuracion aplicada:

- `feat`: nueva funcionalidad de negocio o tecnica (ej. `feat(observabilidad): agregar filtro X-Correlation-Id y logs JSON`).
- `fix`: correccion de error o vulnerabilidad (ej. `fix(k8s): eliminar secretos hardcodeados y parametrizar imagen`).
- `ci`: cambios en GitHub Actions, Docker, Kubernetes, Istio o CloudWatch.
- `test`: incorporacion o mejora de pruebas unitarias, integracion o aceptacion.
- `docs`: documentacion tecnica, diagramas y guias operativas.
- `chore`: actualizacion de dependencias o tareas de mantenimiento.

## 3. Flujo Colaborativo de Pull Requests y Code Review

1. Crear rama desde `develop` (para `feature/*`) o desde `main` (para `hotfix/*`).
2. Desarrollar en commits atomicos y descriptivos siguiendo Conventional Commits.
3. Validar localmente antes de subir:
   - `docker build --target test .`
   - `bash scripts/compliance-audit.sh`
4. Abrir Pull Request usando la plantilla `.github/PULL_REQUEST_TEMPLATE.md`.
5. Verificar que todos los status checks del pipeline CI/CD esten en verde.
6. Obtener aprobacion de al menos un revisor definido en `.github/CODEOWNERS` antes de hacer merge.

## 4. Definition of Done (DoD) Agil

Una tarea o historia se considera terminada solo cuando cumple:
- Codigo revisado por pares mediante Pull Request.
- Pruebas unitarias e integracion exitosas dentro del contenedor con reporte JaCoCo.
- Cero secretos filtrados y cero vulnerabilidades criticas reparables.
- Auditoria de cumplimiento aprobada y documentacion actualizada.
