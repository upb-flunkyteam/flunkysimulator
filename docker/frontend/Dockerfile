FROM node:lts-alpine3.25 AS build

COPY frontend/nodejs /frontend
COPY protocol /proto

# gcompat: the protoc-gen-js release binary is linked against glibc
RUN apk add --no-cache protoc protobuf-dev gcompat libstdc++ curl
# protoc no longer bundles the JavaScript generator; keep in sync with google-protobuf in package.json
RUN curl -fsSLo /tmp/protobuf-js.zip https://github.com/protocolbuffers/protobuf-javascript/releases/download/v4.0.3/protobuf-javascript-4.0.3-linux-x86_64.zip && \
    unzip -j /tmp/protobuf-js.zip bin/protoc-gen-js -d /usr/local/bin
RUN curl -fsSLo /usr/local/bin/protoc-gen-grpc-web https://github.com/grpc/grpc-web/releases/download/2.1.1/protoc-gen-grpc-web-2.1.1-linux-x86_64 && \
    chmod +x /usr/local/bin/protoc-gen-grpc-web
RUN mkdir /frontend/public/js/generated
RUN protoc -I=/proto \
  --js_out=import_style=commonjs:/frontend/public/js/generated\
  --grpc-web_out=mode=grpcwebtext,import_style=commonjs:/frontend/public/js/generated\
  /proto/*.proto

WORKDIR /frontend
RUN npm ci && npm run build

ENV BACKEND_URL=none
ENTRYPOINT ["npm", "run", "start"]
EXPOSE 5000
