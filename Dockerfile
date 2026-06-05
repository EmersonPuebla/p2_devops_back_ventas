# =========================================================
# ETAPA 1: Construcción (Compilar el JAR usando Maven Nativo)
# =========================================================
# Usamos una imagen que ya viene con Maven y JDK 17 preinstalados
FROM maven:3.9-eclipse-temurin-17-alpine AS builder

WORKDIR /app

# Copiar el archivo de configuración de dependencias
COPY pom.xml ./

# Descargar dependencias para aprovechar la caché de Docker
RUN mvn dependency:go-offline -B

# Copiar el código fuente de tu backend
COPY src ./src

# Compilar y empaquetar la aplicación saltándose los tests
RUN mvn clean package -DskipTests -B

# =========================================================
# ETAPA 2: Entorno de Ejecución Seguro (JRE de Producción)
# =========================================================
# En producción NO necesitamos el JDK completo, solo el JRE (Runtime), reduciendo el peso de gigabytes a megabytes
FROM eclipse-temurin:17-jre-alpine AS runner

WORKDIR /app

# --- Configuración de Seguridad: Usuario No-Root ---
# Crear un grupo y un usuario del sistema sin privilegios
RUN addgroup -g 1001 -S appgroup && \
    adduser -u 1001 -S springuser -G appgroup

# Crear una carpeta temporal que Spring Boot usa mucho para Tomcat y darle permisos
RUN mkdir /tmp/tomcat && chown -R springuser:appgroup /tmp/tomcat /app

# Copiar el archivo .jar compilado desde la etapa anterior
# Nota: Cambiamos el nombre a 'app.jar' para que sea genérico y te sirva en ambos backs
COPY --from=builder /app/target/*.jar app.jar

# Cambiar la propiedad del JAR al usuario seguro
RUN chown springuser:appgroup app.jar

# Cambiar al usuario sin privilegios
USER springuser

# El puerto estándar donde corre Spring Boot internamente
EXPOSE 8080

# Parámetros de optimización para Java en contenedores y asignación de la carpeta temporal limpia
ENTRYPOINT ["java", "-Djava.io.tmpdir=/tmp/tomcat", "-jar", "app.jar"]
