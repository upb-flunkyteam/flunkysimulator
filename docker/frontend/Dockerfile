FROM node:lts-alpine3.25 AS build

# gcompat: the protoc-gen-js release binary is linked against glibc
RUN apk add --no-cache protoc protobuf-dev gcompat libstdc++ curl
RUN curl -fsSLo /usr/local/bin/protoc-gen-grpc-web https://github.com/grpc/grpc-web/releases/download/2.1.1/protoc-gen-grpc-web-2.1.1-linux-x86_64 && \
    chmod +x /usr/local/bin/protoc-gen-grpc-web
# protoc no longer bundles the JavaScript generator; keep in sync with google-protobuf in package.json
RUN curl -fsSLo /tmp/protobuf-js.zip https://github.com/protocolbuffers/protobuf-javascript/releases/download/v4.0.3/protobuf-javascript-4.0.3-linux-x86_64.zip && \
    unzip -j /tmp/protobuf-js.zip bin/protoc-gen-js -d /usr/local/bin

WORKDIR /frontend
COPY frontend/nodejs/package*.json ./
RUN npm ci
COPY frontend/nodejs ./
COPY protocol /proto
RUN mkdir -p public/js/generated && protoc -I=/proto \
    --js_out=import_style=commonjs:public/js/generated \
    --grpc-web_out=mode=grpcwebtext,import_style=commonjs:public/js/generated \
    /proto/*.proto
RUN npm run build && npm prune --omit=dev


FROM node:lts-alpine3.25
WORKDIR /frontend
COPY --from=build /frontend ./
ENV BACKEND_URL=none
USER node
ENTRYPOINT ["node", "webserver.js"]
EXPOSE 5000
