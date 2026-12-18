# Вариант 4. Тестовые окружения для веток Git

Ветка main содержит Catalog v1, feature/catalog — Catalog v2.

## Запуск

Нужны Bash, Git, Docker Engine, curl, flock и доступ к Docker. Для работы без сети заранее загрузите образ python:3.12-slim и замените URL в git clone на путь к variant4.bundle.

    git clone -b main https://github.com/deni31formax-bot/devops-branch-previews.git variant4
    cd variant4
    sudo -v
    ./demo.sh

Если Docker доступен без sudo, пропустите sudo -v. Ожидаются четыре строки PASS. Ошибка для ветки missing с кодом 3 предусмотрена тестом. В конце остаётся feature/catalog.

## Проверка вручную

    ./preview.sh up main
    ./preview.sh up feature/catalog
    ./preview.sh up main
    ./preview.sh up missing; echo $?
    ./preview.sh show main
    ./preview.sh show feature/catalog
    ./preview.sh down main
    ./preview.sh show feature/catalog

Откройте http://127.0.0.1:ПОРТ/ на машине с Docker. Порт указан в выводе show. При повторном up с тем же коммитом ID и порт сохраняются. После удаления main проверьте, что второй контейнер по-прежнему отдаёт Catalog v2. Для завершения выполните ./preview.sh down feature/catalog.

## Схема

    ветка → git rev-parse → SHA → git archive → docker build
          → docker run → 127.0.0.1:свободный порт → curl
    down → имя по хешу ветки → проверка метки → docker rm -f

Сначала ищется локальная ветка, затем origin. Для обновления удалённых ссылок выполните git fetch origin. В сборку входят Dockerfile и index.html из коммита. При смене SHA контейнер заменяется после сборки, порт может измениться. Запускайте одну копию проекта на одном Docker-демоне.
