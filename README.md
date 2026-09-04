# kcl-vals

Образ-сайдкар для ArgoCD: [KCL](https://kcl-lang.io/) + [vals](https://github.com/helmfile/vals).

Используется в `argocd-repo-server` как sidecar (ConfigManagementPlugin `kcl-v1.0`):

1. `kcl run` рендерит KCL-манифесты (`gitops/*/main.k`);
2. `vals eval` резолвит `vault://...` / `ref+vault://...` ссылки.

## Сборка и публикация

`ghcr.io/metacoma/kcl-vals` собирается CI по пушу в `main`
(`.github/workflows/build-and-push.yml`), теги: `latest` + SHA коммита.

## Почему в образе plugin.yaml

`plugin.yaml` — конфиг плагина (команда `generate`). Он зашит в образ по
пути `/home/argocd/cmp-server/config/plugin.yaml` — тогда в поде
`argocd-repo-server` не нужен `volumeMount` ConfigMap `kcl-plugin-config`.

### Важный фикс (2026-09)

Старый скрипт возвращал код выхода **только `kcl run`** и игнорировал
код выхода `vals eval`:

```sh
kcl run -q -o $tempfile  > /dev/null 2>&1
error=$?
if [ $error -eq 0 ]; then
  cat $tempfile | vals eval -f -
  ...
fi
exit $error
```

При недоступном Vault (истёкший токен, sealed) `vals` падал с 403 и **пустым
stdout**, но скрипт завершался с кодом 0. ArgoCD видел «успешный» плагин с
пустым манифестом, а при `allowEmpty: true` + `prune: true` — синкал пустоту
и сносил все ресурсы приложения (так 31.08.2026 был удалён
`vault-unseal` и всё остальное в приложении `infra`).

Теперь скрипт завершается с кодом выхода `vals` (и выводит stderr KCL при
его падении) — пустой манифест больше не выглядит как успех.
