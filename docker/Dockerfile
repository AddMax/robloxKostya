# Образ с инструментами разработки: rojo, lune, stylua, selene, wally, luau-lsp.
# Версии берутся из rokit.toml. Сборка: ./dev image
FROM debian:bookworm-slim

ARG ROKIT_VERSION=1.2.0

RUN apt-get -o Acquire::Retries=3 update \
    && apt-get -o Acquire::Retries=3 install -y --no-install-recommends curl ca-certificates unzip git \
    && rm -rf /var/lib/apt/lists/*

# Домашняя папка доступна любому пользователю: контейнер запускается с uid хоста,
# чтобы созданные файлы не принадлежали root.
ENV HOME=/home/dev
RUN mkdir -p "$HOME"

RUN curl -fsSL -o /tmp/rokit.zip \
        "https://github.com/rojo-rbx/rokit/releases/download/v${ROKIT_VERSION}/rokit-${ROKIT_VERSION}-linux-x86_64.zip" \
    && unzip -q /tmp/rokit.zip -d /tmp/rokit \
    && /tmp/rokit/rokit self-install \
    && rm -rf /tmp/rokit /tmp/rokit.zip
ENV PATH="${HOME}/.rokit/bin:${PATH}"

WORKDIR /tools
COPY rokit.toml .
RUN rokit install --no-trust-check && chmod -R a+rwX "$HOME"

WORKDIR /app
