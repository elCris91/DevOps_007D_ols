# Configuracion de Politicas de Seguridad y Aprobaciones en GitHub (IE13)

Para demostrar al docente las politicas de proteccion de ramas y aprobacion de despliegues en GitHub, configura estas 3 secciones en el repositorio (toma menos de 3 minutos):

## 1. Reglas de Proteccion de Ramas (`Settings -> Branches -> Add branch protection rule`)

### Rama `main`
- **Branch name pattern:** `main`
- Activar **Require a pull request before merging**:
  - Require approvals: `1`
  - Activar **Require review from Code Owners** (usa `.github/CODEOWNERS`)
- Activar **Require status checks to pass before merging**:
  - Seleccionar los checks del pipeline (`1. Pruebas en Contenedor`, `2. Seguridad`, `3. Build Imagen Docker`, `4. Pruebas de Aceptacion`)
- Activar **Do not allow bypassing the above settings** (opcional si trabajas solo: dejalo desactivado mientras haces el merge inicial y activalo antes de mostrarlo al docente, o usa `Require a pull request` + status checks).

### Rama `develop`
- **Branch name pattern:** `develop`
- Activar **Require a pull request before merging**
- Activar **Require status checks to pass before merging**

## 2. Entorno de Produccion con Aprobacion Obligatoria (`Settings -> Environments`)

1. Crear el entorno llamado **`production`** (coincide con `environment: production` en `.github/workflows/ci.yml`).
2. Activar **Required reviewers** y agregar a los mantenedores (`elCris91` y `808saintt`) como revisores obligatorios.
3. En **Deployment branches and tags**, elegir **Selected branches** y agregar solo `main`.
4. Resultado: cada vez que se hace merge a `main`, el job `5. Despliegue Continuo K8s + Istio + AWS CloudWatch` **se detiene esperando aprobacion manual** en GitHub Actions (evidencia directa de **IE13**).

## 3. Secrets opcionales para integraciones externas (`Settings -> Secrets and variables -> Actions`)

El pipeline ya ejecuta y bloquea automaticamente con **Gitleaks**, **Trivy (FS/Config/Image)**, **Auditoria de Cumplimiento**, **Kubernetes (kind) + Istio** y **AWS CloudWatch simulado (LocalStack)** sin requerir tokens de pago.  
Si ademas deseas conectar cuentas reales externas:

| Secret | Servicio | Uso en el pipeline |
|---|---|---|
| `DOCKERHUB_USERNAME` y `DOCKERHUB_TOKEN` | Docker Hub | Publica la imagen etiquetada con SHA, rama y `latest` (IE7) |
| `SONAR_TOKEN` | SonarCloud | Analisis estatico + Quality Gate bloqueante (IE8, IE9) |
| `SNYK_TOKEN` | Snyk | Escaneo de dependencias Maven con bloqueo (IE8, IE9) |
| `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` (+ `AWS_SESSION_TOKEN` si es AWS Academy) | AWS CloudWatch | Publica metricas, dashboard, alarmas y logs directamente en tu cuenta AWS real en vez de LocalStack (IE12) |
