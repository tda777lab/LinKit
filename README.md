# Linkit

Установка Linux-инструментов одной командой.

```text
                Linkit
                  │
       ┌──────────┴──────────┐
   Одна программа         Набор программ
       │                     │
  bash install.sh btop   bash install.sh --profile all
```

## Быстрый запуск

В папке проекта выполните:

```bash
# Одна программа
bash install.sh lazygit

# Несколько программ
bash install.sh docker docker-compose btop

# Готовый набор
bash install.sh --profile all
```

| Что установить | Имя для команды |
|---|---|
| Docker | `docker` |
| Docker Compose | `docker-compose` |
| LazyDocker | `lazydocker` |
| LazyGit | `lazygit` |
| Btop | `btop` |

| Профиль | Состав | Команда |
|---|---|---|
| `developer` | LazyGit, Btop | `bash install.sh --profile developer` |
| `all` | Все пять программ | `bash install.sh --profile all` |

Профили и отдельные программы можно совмещать:

```bash
bash install.sh --profile developer docker
```

## Что произойдёт

```text
Выбор программ → Проверка ОС и архитектуры → Проверка установленного
                                                    │
                              ┌─────────────────────┴────────────────────┐
                         Уже установлено                         Нужно установить
                              │                                          │
                           [SKIP]                       Загрузка / пакетный менеджер
                                                                         │
                                                       Проверка SHA-256 бинарников
                                                                         │
                                                               [OK] или [FAIL]
                              └─────────────────────┬────────────────────┘
                                                    ↓
                                              Итоговый отчёт
```

Повторный запуск пропускает установленное ПО и не обновляет его. Docker Compose при необходимости сначала установит Docker. Ошибка одного пакета не отменяет установку остальных.

## Что нужно

| | Поддержка |
|---|---|
| Система | Ubuntu, Debian, Amazon Linux 2023 |
| Процессор | x86-64, ARM64 |
| Права | root или `sudo` |
| Инструменты | Bash, `curl`, `tar`, `sha256sum`, стандартные GNU-утилиты и системный пакетный менеджер |

Docker устанавливается через системный пакетный менеджер. Остальные программы устанавливаются из релизов GitHub в `/usr/local`; `/usr/local/bin` должен быть в `PATH`. Docker-служба включается автоматически, если запущен systemd. Для работы Docker пользователю может понадобиться дополнительная настройка прав.

## Как добавить программу или профиль

```text
Linkit/
├── install.sh           запуск и итоговый отчёт
├── packages/            по одному .sh-файлу на программу
├── profiles/            по одному .txt-файлу на набор
├── lib/common.sh        общие функции
└── bootstrap.sh         заготовка для короткого URL
```

**Программа:** добавьте `packages/имя.sh` с функциями `is_installed` и `install_package`. Затем запускайте `bash install.sh имя`.

**Профиль:** добавьте `profiles/имя.txt`, указав по одной программе в строке. Пустые строки и комментарии `#` разрешены. Затем запускайте `bash install.sh --profile имя`.

## Короткий URL в будущем

```text
Короткий URL → bootstrap.sh → архив Linkit → проверка SHA-256 → install.sh
     ↑                              ↑
 Cloudflare Worker        URL и хеш задаёт пользователь
```

Worker пока не настроен и ничего не опубликовано. Архив должен содержать файлы проекта в корне:

```bash
git archive --format=tar.gz -o linkit.tar.gz HEAD
```

После настройки своих адресов скачайте bootstrap, проверьте его содержимое и запустите, передав адрес архива и его SHA-256, полученный по независимому доверенному каналу:

```bash
curl -fsSL https://example.com/install -o linkit-bootstrap.sh

LINKIT_ARCHIVE_URL=https://example.com/linkit.tar.gz \
LINKIT_ARCHIVE_SHA256=<sha256-архива> \
bash linkit-bootstrap.sh --profile developer
```

## Проверка

```bash
shellcheck install.sh bootstrap.sh lib/*.sh packages/*.sh tests/*.sh
bash tests/test.sh
```

Коды выхода: `0` — успех, `1` — ошибка окружения или установки, `2` — ошибка аргументов. Хеши Compose и Btop закреплены в проекте; LazyGit и LazyDocker проверяются по файлам сумм того же релиза, загруженным по HTTPS. Это обнаруживает повреждение загрузки, но не защищает от компрометации источника.
