# Linkit

Установка Linux-инструментов через Bash. Поддерживаются Ubuntu, Debian и Amazon Linux 2023 на x86-64 и ARM64. Нужны Bash, стандартные GNU-утилиты, `curl`, `tar`, `sha256sum`, пакетный менеджер и root или `sudo` с доступом к установке. Для работы Docker Compose необходим Docker; при его отсутствии он устанавливается автоматически.

```bash
bash install.sh lazygit btop
bash install.sh docker docker-compose
bash install.sh --profile developer
bash install.sh --profile all lazygit
```

Программы, уже доступные в `PATH`, пропускаются; Compose проверяется командой `docker compose version`. Docker устанавливается из репозиториев системы, остальные программы — из закреплённых релизов GitHub в `/usr/local` (Compose как системный CLI-плагин). Для Docker могут потребоваться запуск службы и отдельная настройка прав пользователя. При наличии systemd служба включается автоматически. Повторная установка не обновляет существующие программы. При отсутствии `/usr/local/bin` в `PATH` добавьте его до запуска установщика.

Каждый пакет реализует `is_installed` и `install_package` в `packages/<имя>.sh`. Профиль — файл `profiles/<имя>.txt` с именами пакетов по одному на строку; поддерживаются пустые строки и комментарии `#`. Установщик сначала проверяет все имена, затем выполняет установки и выводит итоги. Код выхода 0 означает успех, 1 — ошибку установки или окружения, 2 — ошибку аргументов.

Проверка SHA-256 обязательна до извлечения или установки загруженных бинарников. Хеши Compose и Btop закреплены в коде; для LazyGit и LazyDocker используются файлы контрольных сумм того же релиза по HTTPS. Последние защищают от повреждения при передаче, но не от компрометации источника. Docker проверяется пакетным менеджером системы.

## Подготовка к короткому URL

`bootstrap.sh` можно в дальнейшем отдавать через Cloudflare Worker. Он скачивает архив проекта по HTTPS и проверяет заранее известную SHA-256, прежде чем запустить `install.sh`. Ничего не опубликовано и Worker не настроен. Архив должен содержать файлы проекта непосредственно в корне, например `git archive --format=tar.gz -o linkit.tar.gz HEAD`. Передача контрольной суммы по независимому доверенному каналу обязательна. Пример после настройки собственных адресов:

```bash
curl -fsSL https://example.com/install -o linkit-bootstrap.sh
LINKIT_ARCHIVE_URL=https://example.com/linkit.tar.gz \
LINKIT_ARCHIVE_SHA256=<sha256-архива> \
bash linkit-bootstrap.sh --profile developer
```

Проверьте содержимое bootstrap-файла перед запуском. Для локальной проверки: `shellcheck install.sh bootstrap.sh lib/*.sh packages/*.sh tests/*.sh` и `bash tests/test.sh`.
