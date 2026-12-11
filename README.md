# Главная страница и nginx-шлюз

Статичная главная страница со ссылками на три проекта. Тот же nginx работает как reverse proxy:
единственная точка входа на сервер, которая раздаёт запросы контейнерам проектов по путям.

| Путь         | Куда                                                  |
|--------------|-------------------------------------------------------|
| `/`          | `site/index.html`                                     |
| `/project1/` | контейнер `project1:80` *(заглушка, поменять)*        |
| `/project2/` | контейнер `project2:80` *(заглушка, поменять)*        |
| `/photos/`   | контейнер `photos-app:8000` (Nimbus Photos)          |

Все проекты подключаются к общей внешней docker-сети `web`, и nginx находит их по имени через
встроенный DNS Docker (`resolver 127.0.0.11`). Если проект не запущен, отдаётся страница `50x.html`,
а сам шлюз продолжает работать.

## Как подключить новый проект

1. В `docker-compose.yml` проекта подключить сервис к сети `web` с алиасом, например `project2`:
   ```yaml
   services:
     app:
       image: some/image
       networks:
         web:
           aliases: [project2]
   networks:
     web:
       name: web
       external: true
   ```
2. В `nginx/default.conf` поправить имя и порт в `location /project2/`.
3. В `site/index.html` поправить название, описание и ссылку в карточке.
4. Закоммитить в `main`, CI/CD сам пересоберёт и перезапустит шлюз.

> Если приложение не умеет работать под префиксом (`/project2/`) и ссылается на `/static/...`
> от корня, у такого проекта сломаются стили. Тогда ему нужен параметр base path или свой порт.

## CI/CD (`.github/workflows/ci-cd.yml`)

push в `main` → сборка образа → `nginx -t` и проверка, что главная отдаётся → публикация в GHCR → деплой.
Секреты и переменные такие же, как в репозитории фотохостинга (`SSH_HOST`, `SSH_USER`, `SSH_KEY`,
`SSH_PORT`, `DEPLOY_PATH`, по умолчанию `/opt/landing`, и `DEPLOY_MODE=self-hosted` для закрытой сети).

## Локально

```bash
docker network create web    # один раз
docker compose up -d --build # http://localhost/  (другой порт: HTTP_PORT=8080 docker compose up -d)
```
