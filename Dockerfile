# --- Stage 1: download vals (builder image) ---
FROM debian:bookworm-slim AS vals-builder

RUN apt-get update \
 && apt-get install -y --no-install-recommends curl ca-certificates \
 && rm -rf /var/lib/apt/lists/*

ENV VALS_VERSION=0.42.6

RUN curl -L "https://github.com/helmfile/vals/releases/download/v${VALS_VERSION}/vals_${VALS_VERSION}_linux_amd64.tar.gz" \
  -o /tmp/vals.tar.gz \
 && tar -xzf /tmp/vals.tar.gz -C /tmp \
 && mv /tmp/vals /usr/local/bin/vals \
 && chmod +x /usr/local/bin/vals \
 && rm -f /tmp/vals.tar.gz

FROM kcllang/kcl:v0.11.4

COPY --from=vals-builder /usr/local/bin/vals /usr/local/bin/vals

# Плагин ArgoCD зашит в образ: сторона argocd-cmp-server читает
# /home/argocd/cmp-server/config/plugin.yaml по умолчанию, и тогда
# volumeMount с ConfigMap (kcl-plugin-config) можно не монтировать.
RUN mkdir -p /home/argocd/cmp-server/config
COPY plugin.yaml /home/argocd/cmp-server/config/plugin.yaml

WORKDIR /workdir
