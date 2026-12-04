# Etapa 1: compila el WAR con Maven (el estudiante no necesita tener Maven instalado)
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /app
COPY pom.xml .
COPY src ./src
# - Sin "dependency:go-offline": bajaba muchas librerías que el proyecto no usa.
# - "--mount=type=cache": lo descargado se guarda entre builds; si internet se corta,
#   el siguiente intento continúa en vez de empezar de cero.
# - Si la descarga falla, se reintenta hasta 3 veces antes de rendirse.
RUN --mount=type=cache,target=/root/.m2 \
    for intento in 1 2 3; do \
        mvn -B clean package -DskipTests && exit 0; \
        echo "Fallo la descarga (intento $intento), reintentando..."; sleep 5; \
    done; exit 1

# Etapa 2: Tomcat 10.1 (requerido por jakarta.* / Servlet 6.0 declarado en web.xml)
FROM tomcat:10.1-jdk21-temurin
RUN rm -rf /usr/local/tomcat/webapps/ROOT
COPY --from=build /app/target/*.war /usr/local/tomcat/webapps/ROOT.war
EXPOSE 8080
