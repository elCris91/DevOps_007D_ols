## Descripcion del cambio
<!-- Explica brevemente que problema resuelve o que funcionalidad agrega este Pull Request -->

## Tipo de cambio (GitFlow / Conventional Commits)
- [ ] `feat:` Nueva funcionalidad (rama `feature/*` -> `develop`)
- [ ] `fix:` Correccion urgente en produccion (rama `hotfix/*` -> `main` y `develop`)
- [ ] `ci:` Cambios en pipeline CI/CD, Docker, Kubernetes o Istio
- [ ] `docs:` Actualizacion de documentacion tecnica
- [ ] `chore:` Mantenimiento, dependencias o configuracion

## Checklist de calidad, seguridad y trazabilidad (DOY0101)
- [ ] Los commits siguen **Conventional Commits** y documentan las decisiones tecnicas.
- [ ] Las pruebas unitarias e integracion pasan dentro del contenedor (`docker build --target test .`).
- [ ] No se incluyen credenciales, tokens ni archivos `.env` en el cambio.
- [ ] Los escaneos de seguridad (Gitleaks, Trivy, Snyk/SonarCloud) y la auditoria de cumplimiento pasan en verde.
- [ ] La documentacion (`README.md` / `k8s/` / `monitoring/`) fue actualizada si corresponde.

## Evidencia de verificacion
<!-- Adjunta captura o salida relevante del pipeline / pruebas -->
