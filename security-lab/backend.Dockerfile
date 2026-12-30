# Like docker/backend/Dockerfile, but on a base image that still exists.
FROM eclipse-temurin:11-jdk AS build
COPY backend /backend/src
COPY protocol /backend/protocol
COPY security-lab/ca /ca
COPY security-lab/EventShim.kt /EventShim.kt
WORKDIR /backend/src
ARG HTTPS_PROXY=
ARG EVENTS_SHIM=0
# EVENTS_SHIM=1: replace the JitPack-only kotlin-events library with a stand-in.
RUN if [ "$EVENTS_SHIM" = 1 ]; then \
      mkdir -p src/main/kotlin/kotlinx/event && cp /EventShim.kt src/main/kotlin/kotlinx/event/ && \
      sed -i '/kotlin-events/d;/google()/d;/jcenter()/d;/jitpack/d;/mavenLocal/d' build.gradle; \
    fi
RUN set -e; opts=""; \
    if [ -n "$HTTPS_PROXY" ]; then hp="${HTTPS_PROXY#*://}"; hp="${hp%/}"; \
      opts="-Dhttps.proxyHost=${hp%:*} -Dhttps.proxyPort=${hp##*:}"; fi; \
    if [ -f /ca/cacerts ]; then opts="$opts -Djavax.net.ssl.trustStore=/ca/cacerts"; fi; \
    export JAVA_TOOL_OPTIONS="$opts"; \
    for i in 1 2 3; do ./gradlew --no-daemon --max-workers=1 shadowJar -x test && exit 0; sleep 10; done; exit 1

FROM eclipse-temurin:11-jre
COPY --from=build /backend/src/build/libs/serverKotlin-all.jar /opt/backend.jar
USER nobody
ENTRYPOINT ["java", "-jar", "/opt/backend.jar"]
EXPOSE 11049
