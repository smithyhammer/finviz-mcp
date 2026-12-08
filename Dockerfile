# syntax=docker/dockerfile:1

# Chiseled ASP.NET Core runtime: minimal, non-root, includes CA certs and the `dotnet` host.
FROM mcr.microsoft.com/dotnet/aspnet:10.0-noble-chiseled AS base
WORKDIR /app
# Default is MCP over stdio: run with `docker run -i` so the client can talk on stdin/stdout.
# For HTTP, set MCP_TRANSPORT=http and publish the port, e.g. `-p 127.0.0.1:8000:8000`.
# MCP_HOST only applies in HTTP mode; inside a container the server must listen on all interfaces.
ENV MCP_HOST=0.0.0.0
EXPOSE 8000

# Build on the host's native platform and cross-publish for the target arch (amd64 / arm64).
FROM --platform=$BUILDPLATFORM mcr.microsoft.com/dotnet/sdk:10.0 AS build
ARG TARGETARCH
WORKDIR /src

COPY FinvizMcpServer.csproj ./
RUN dotnet restore -a $TARGETARCH -p:SelfContained=false -p:PublishSelfContained=false -p:PublishSingleFile=false

COPY . .
RUN dotnet publish -c Release -a $TARGETARCH --no-restore -p:SelfContained=false -p:PublishSelfContained=false -p:PublishSingleFile=false -o /app

FROM base AS final
WORKDIR /app
COPY --from=build /app ./
ENTRYPOINT ["dotnet", "FinvizMcpServer.dll"]
