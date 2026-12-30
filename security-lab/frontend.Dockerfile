# Like docker/frontend/Dockerfile, plus optional proxy/CA support; skips npm install scripts.
FROM node:lts-alpine3.11
COPY security-lab/ca /ca
RUN if [ -f /ca/ca.crt ]; then \
      cat /ca/ca.crt >> /etc/ssl/cert.pem; \
      mkdir -p /etc/ssl/certs; cat /ca/ca.crt >> /etc/ssl/certs/ca-certificates.crt; \
    fi; \
    sed -i 's#http://#https://#' /etc/apk/repositories
ARG HTTPS_PROXY=
RUN export https_proxy="$HTTPS_PROXY"; apk add --no-cache python3 protoc protobuf-dev curl
RUN if [ -f /ca/ca.crt ]; then export CURL_CA_BUNDLE=/ca/ca.crt; fi; \
    export https_proxy="$HTTPS_PROXY"; \
    curl -fL -o /usr/local/bin/protoc-gen-grpc-web https://github.com/grpc/grpc-web/releases/download/1.0.3/protoc-gen-grpc-web-1.0.3-linux-x86_64 && \
    chmod +x /usr/local/bin/protoc-gen-grpc-web
COPY frontend/nodejs /frontend
COPY protocol /proto
WORKDIR /frontend
RUN mkdir -p public/js/generated && protoc -I=/proto \
    --js_out=import_style=commonjs:public/js/generated \
    --grpc-web_out=mode=grpcwebtext,import_style=commonjs:public/js/generated \
    /proto/*.proto
RUN if [ -f /ca/ca.crt ]; then export NODE_EXTRA_CA_CERTS=/ca/ca.crt; fi; \
    export https_proxy="$HTTPS_PROXY"; npm install --ignore-scripts && npm run build
USER node
ENTRYPOINT ["node", "webserver.js"]
EXPOSE 5000
