FROM eclipse-temurin:25-jdk-noble AS build
COPY backend /backend/src
COPY protocol /backend/protocol
WORKDIR /backend/src
RUN --mount=type=cache,target=/root/.gradle ./gradlew --no-daemon build


FROM eclipse-temurin:25-jre-noble
COPY --from=build /backend/src/build/libs/serverKotlin-all.jar /opt/backend.jar
USER nobody
ENTRYPOINT ["java", "-jar", "/opt/backend.jar"]
EXPOSE 11049
