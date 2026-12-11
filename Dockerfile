# ==============================================================================
# Dockerfile Multi-Stage - Microservicio de Clientes (DOY0101)
# Etapas: builder -> test (pruebas en contenedor IE7) -> package -> runtime
# ==============================================================================

# Etapa 1: Descarga de dependencias y codigo fuente (cache de capas)
FROM maven:3.10.0-eclipse-temurin-27-alpine AS builder
WORKDIR /app
COPY pom.xml .
RUN mvn -B dependency:go-offline
COPY src ./src

# Etapa 2: Ejecucion de pruebas unitarias, integracion y cobertura JaCoCo dentro del contenedor (IE7)
FROM builder AS test
RUN mvn -B clean verify

# Etapa 3: Empaquetado del artefacto JAR
FROM builder AS package
RUN mvn -B clean package -DskipTests

# Etapa 4: Imagen productiva liviana, segura (no-root) y trazable (OCI labels)
FROM eclipse-temurin:21-jre-alpine AS runtime

ARG GIT_SHA=local
ARG APP_VERSION=0.0.1-SNAPSHOT

LABEL org.opencontainers.image.title="microservicio-clientes" \
      org.opencontainers.image.description="Microservicio REST de Clientes - Evaluacion Final Transversal DOY0101" \
      org.opencontainers.image.version="${APP_VERSION}" \
      org.opencontainers.image.revision="${GIT_SHA}" \
      org.opencontainers.image.source="https://github.com/elCris91/DevOps_007D_ols"

WORKDIR /app

# Usuario sin privilegios con UID numerico explicito (compatible con Kubernetes runAsNonRoot: true)
RUN addgroup -S -g 1001 spring \
    && adduser -S -u 1001 -G spring spring \
    && chown -R spring:spring /app

COPY --from=package --chown=1001:1001 /app/target/*.jar /app/app.jar

USER 1001

# La JVM ajusta automaticamente el heap al limite de RAM del contenedor
ENV JAVA_OPTS="-XX:MaxRAMPercentage=75.0 -XX:+UseContainerSupport -Djava.security.egd=file:/dev/./urandom"

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=40s --retries=3 \
  CMD wget -qO- http://localhost:8080/actuator/health | grep -q UP || exit 1

ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -jar /app/app.jar"]
