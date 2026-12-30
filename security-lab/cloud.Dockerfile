# Base images with the cloud session's proxy settings and CA. See docker-compose.cloud.yml.
FROM eclipse-temurin:25-jdk-noble AS jdk
COPY cacerts /ca/cacerts
ARG PROXY_HOST PROXY_PORT
ENV JAVA_TOOL_OPTIONS="-Dhttps.proxyHost=$PROXY_HOST -Dhttps.proxyPort=$PROXY_PORT -Djavax.net.ssl.trustStore=/ca/cacerts"

FROM node:lts-alpine3.25 AS node
COPY ca.crt /ca/ca.crt
RUN cat /ca/ca.crt >> /etc/ssl/cert.pem && mkdir -p /etc/ssl/certs && \
    cat /ca/ca.crt >> /etc/ssl/certs/ca-certificates.crt && \
    sed -i -E 's#https?://(dl-)?cdn\.alpinelinux#https://dl-cdn.alpinelinux#' /etc/apk/repositories
ENV NODE_EXTRA_CA_CERTS=/ca/ca.crt CURL_CA_BUNDLE=/ca/ca.crt
