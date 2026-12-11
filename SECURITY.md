# Politica de Seguridad (DOY0101)

## Principios aplicados en el repositorio y pipeline

1. **Cero secretos en el codigo fuente:**
   - Ningun archivo `.env`, token o secreto productivo se sube a Git.
   - Los secretos de Kubernetes se documentan solo como plantilla en `k8s/01-secrets.example.yaml` y se inyectan en tiempo de despliegue desde GitHub Secrets.
   - Cada ejecucion del pipeline ejecuta escaneo de secretos con **Gitleaks**.
2. **Analisis automatizado de vulnerabilidades y bloqueo de despliegues (IE8 / IE9):**
   - **Dependabot** monitorea semanalmente Maven, Docker y GitHub Actions.
   - **Trivy** escanea dependencias Maven, configuraciones IaC/Kubernetes y la imagen Docker final, interrumpiendo el despliegue si detecta vulnerabilidades `CRITICAL` reparables.
   - **Snyk** audita dependencias Maven (`--severity-threshold=high --fail-on=upgradable`).
   - **SonarCloud** bloquea el merge si no se aprueba el Quality Gate.
3. **Endurecimiento de contenedores y Kubernetes:**
   - Imagen multi-stage basada en JRE Alpine con usuario numerico sin privilegios (`UID 1001`).
   - Pods con `runAsNonRoot: true`, `allowPrivilegeEscalation: false`, `capabilities.drop: ["ALL"]` y `seccompProfile: RuntimeDefault`.
   - Trafico de malla controlado con **Istio** (`PeerAuthentication` mTLS y circuit breaker en `DestinationRule`).
4. **Gobernanza y aprobaciones en GitHub (IE13):**
   - Ramas protegidas `main` y `develop` (sin push directo a `main`, Pull Request obligatorio con revision de `CODEOWNERS` y checks del pipeline en verde).
   - Entorno `production` en GitHub Actions configurado con revisores obligatorios antes de desplegar a produccion.

## Reporte de vulnerabilidades

Si detectas una vulnerabilidad de seguridad, abre un Issue etiquetado como `security` o contacta directamente al mantenedor definido en `.github/CODEOWNERS` evitando exponer credenciales o payloads sensibles en publico.
