# Lucee LSP Server Dockerfile
# This builds Lucee with LSP support enabled

FROM maven:3.9-eclipse-temurin-11 AS builder

# Copy source code
WORKDIR /build
COPY . .

# Build Lucee
RUN mvn clean install -DskipTests -P '!run-its'

# Runtime image
FROM eclipse-temurin:11-jre

# Install Tomcat
ENV CATALINA_HOME /usr/local/tomcat
ENV PATH $CATALINA_HOME/bin:$PATH
RUN mkdir -p "$CATALINA_HOME"
WORKDIR $CATALINA_HOME

# Install Tomcat 9
ENV TOMCAT_VERSION 9.0.80
RUN apt-get update && apt-get install -y curl && \
    curl -O https://archive.apache.org/dist/tomcat/tomcat-9/v${TOMCAT_VERSION}/bin/apache-tomcat-${TOMCAT_VERSION}.tar.gz && \
    tar -xf apache-tomcat-${TOMCAT_VERSION}.tar.gz --strip-components=1 && \
    rm apache-tomcat-${TOMCAT_VERSION}.tar.gz && \
    rm -rf webapps/* && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# Copy Lucee WAR file from builder
COPY --from=builder /build/loader/build/dist/lucee.war $CATALINA_HOME/webapps/ROOT.war

# LSP Configuration via Environment Variables
ENV LUCEE_LSP_ENABLED=true
ENV LUCEE_LSP_PORT=2089
ENV LUCEE_LSP_COMPONENT=org.lucee.cfml.lsp.LSPEndpoint
ENV LUCEE_LSP_STATELESS=false

# Expose Tomcat port and LSP port
EXPOSE 8080 2089

# Start Tomcat
CMD ["catalina.sh", "run"]
