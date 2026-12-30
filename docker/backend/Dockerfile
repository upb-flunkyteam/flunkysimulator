FROM eclipse-temurin:25-jdk-noble AS build

COPY backend /backend/src
COPY protocol /backend/protocol
WORKDIR /backend/src
RUN ./gradlew build


FROM eclipse-temurin:25-jre-noble
COPY --from=build /backend/src/build/libs/serverKotlin-all.jar /opt/backend.jar
WORKDIR /opt
ENTRYPOINT ["java", "-jar", "backend.jar"]
EXPOSE 11049

