# План автоматизации деплоя на VPS

## Обзор архитектуры

### Характеристики VPS
- **OS**: Ubuntu 24.04 LTS
- **CPU**: 4 vCPU
- **RAM**: 8 GB
- **Storage**: 120 GB NVMe
- **Network**: 3Tb @ 1Gbps
- **Location**: Россия
- **IPv4**: 1 адрес

### Архитектура деплоя
```
VPS (4 vCPU, 8GB RAM, Ubuntu 24.04)
├── Пользователь: den (с sudo access)
├── SSH доступ: только по ключам для пользователя den
├── Root login: отключён
├── Shell: Zsh (Oh My Zsh + тема robbyrussell)
├── Редактор: Micro (дефолтный, замена nano/vi)
├── CI/CD: Coolify.io Self-Hosted Runner
├── Docker контейнеры:
│   ├── app (Node.js, 2GB RAM limit)
│   ├── nginx (Reverse Proxy + SSL, 500MB RAM limit)
│   └── certbot (Auto-renewal SSL сертификатов)
├── Git repo: /home/den/game-river-raid
└── Domain: river.79z.ru → HTTPS (Let's Encrypt)
```

### Поток деплоя

**Initial Setup (один раз на чистом VPS):**
1. Подключение как root
2. Создание пользователя `den` с sudo access
3. Настройка SSH ключей для пользователя den
4. Установка Micro (дефолтный редактор)
5. Установка Oh My Zsh с темой robbyrussell
6. Агрессивная очистка системы
7. Установка Docker + Docker Compose
8. Настройка Coolify.io для GitHub Actions
9. Клонирование репозитория под пользователя den
10. Получение SSL сертификата через certbot
11. Настройка автообновления SSL
12. Запуск контейнеров под пользователя den

**Обновления (автоматические через Coolify.io):**
1. Разработчик делает `git push`
2. Coolify.io подхватывает push
3. Coolify.io Runner выполняет workflow
4. Runner выполняет команды на VPS
5. Контейнеры перезапускаются
6. Health checks

---

## Файлы для создания

### 1. deploy/setup-vps.sh
Полный скрипт автоматической настройки VPS.

**Что делает:**
- Создаёт пользователя `den` с sudo access
- Устанавливает Zsh + Oh My Zsh (тема robbyrussell)
- Устанавливает Micro текстовый редактор (как дефолтный)
- Агрессивная очистка системы (без поломок)
- Устанавливает Docker + Docker Compose
- Настраивает SSH для пользователя den
- Отключает root login по SSH
- Инструкции по настройке Coolify.io

**Где найти:** В проекте после создания (будет в branch)

---

### 2. docker-compose.yml
Конфигурация Docker Compose для оркестрации контейнеров.

**Особенности:**
- app: 2GB RAM limit (для 8GB RAM VPS)
- nginx: 500MB RAM limit
- certbot: auto-renewal SSL
- Prometheus/Grafana: НЕ включены (по вашему требованию)

**Изменения по сравнению с Railway:**
- Увеличены лимиты памяти (app: 300MB → 2GB)
- Убраны prometheus/grafana сервисы

---

### 3. .github/workflows/deploy.yml
GitHub Actions workflow для автоматического деплоя через Coolify.io.

**Особенности:**
- Trigger: push на main branch
- Runner: self-hosted, linux, x64, coolify
- Локальное выполнение на VPS (без SSH)
- Health checks
- Rollback при ошибке

---

### 4. Dockerfile
Multi-stage build для оптимизации размера Docker image.

**Без изменений** - остаётся таким же как в предыдущем плане.

---

### 5. nginx.conf
Nginx reverse proxy конфиг с SSL.

**Без изменений** - остаётся таким же как в предыдущем плане.

---

### 6. .dockerignore
Исключение ненужных файлов из Docker image.

**Без изменений** - остаётся таким же как в предыдущем плане.

---

### 7. .env
Файл с переменными окружения (DOMAIN, EMAIL).

**Нужно создать после клонирования репозитория.**

---

## Пошаговая инструкция по настройке VPS

### Шаг 1: Подготовка файлов на разработчике

```bash
# На вашем компьютере
cd /path/to/game-river-raid

# Создать директорию для скриптов
mkdir -p deploy .github/workflows

# После создания файлов (см. секцию "Файлы для создания"):
git add deploy/ docker-compose.yml .github/workflows/deploy.yml
git commit -m "Add VPS deployment automation (Coolify.io + Micro + Oh My Zsh)"
git push origin feature/vps-deployment
```

---

### Шаг 2: Создание VPS

1. Создать VPS с Ubuntu 24.04 LTS, 4 vCPU, 8GB RAM, 120GB NVMe
2. Получить IPv4 адрес
3. Запомнить пароль root (для первого подключения)

---

### Шаг 3: Подключение как root

```bash
# На вашем компьютере
ssh root@<VPS_IP>
```

---

### Шаг 4: Запуск setup-vps.sh

```bash
# На VPS (как root)
# Скопировать скрипт из репозитория (после создания)
cd /root
wget https://raw.githubusercontent.com/zaplakhov/game-river-raid/main/deploy/setup-vps.sh
chmod +x setup-vps.sh
./setup-vps.sh
```

**Скрипт выполнит:**
- Создание пользователя `den` с sudo access
- Установку Zsh + Oh My Zsh (тема robbyrussell)
- Установку Micro текстового редактора
- Агрессивную очистку системы
- Установку Docker + Docker Compose
- Настройку SSH для пользователя `den`
- Отключение root login по SSH
- Вывод инструкций по настройке Coolify.io

---

### Шаг 5: Добавление SSH ключа для пользователя den

**На вашем компьютере:**

Если нет SSH ключа - сгенерировать:
```bash
ssh-keygen -t ed25519 -C "denis.zaplakhov@gmail.com"
# Сохранить: /home/<user>/.ssh/id_ed25519

# Скопировать публичный ключ
cat ~/.ssh/id_ed25519.pub
```

**На VPS (как root или после переключения на den):**
```bash
mkdir -p /home/den/.ssh
chown -R den:den /home/den/.ssh
chmod 700 /home/den/.ssh

# Добавить публичный ключ
nano /home/den/.ssh/authorized_keys
# Вставить публичный ключ из вашего локального компьютера
# Ctrl+O, Enter, Ctrl+X

chmod 600 /home/den/.ssh/authorized_keys
chown den:den /home/den/.ssh/authorized_keys
```

---

### Шаг 6: Подключение как den

```bash
# На вашем компьютере
ssh den@<VPS_IP>

# Проверить что работает Micro:
micro --version

# Проверить тему Zsh (robbyrussell):
echo $ZSH_THEME
```

---

### Шаг 7: Настройка DNS

1. В панели управления доменом 79z.ru:
   - Type: A
   - Host: `river`
   - Value: `<VPS_IP>`
   - TTL: 3600

2. Проверить DNS propagation:
```bash
dig river.79z.ru +short
```

---

### Шаг 8: Настройка Coolify.io

#### Регистрация в Coolify.io
1. Открыть: https://coolify.io
2. Sign up / Login через GitHub
3. Создать новый проект:
   - Name: `river-raid`
   - Source: GitHub repository `zaplakhov/game-river-raid`
   - Branch: `main`

#### Создание Self-Hosted Runner в GitHub
1. GitHub repository → Settings → Actions → Runners
2. "New self-hosted runner"
3. Runner group: `coolify` (или свой)
4. Name: `vps-runner`
5. Labels: `self-hosted, linux, x64, coolify`
6. Сгенерировать и сохранить TOKEN

#### Подключение Coolify.io к GitHub
1. В Coolify.io dashboard → Settings → Integrations → GitHub
2. Авторизовать Coolify.io для доступа к репозиторию
3. Выбрать репозиторий: `zaplakhov/game-river-raid`
4. Выбрать ветку: `main`

#### Установка Coolify.io Agent на VPS
**На VPS (как den):**
```bash
# Установка Coolify.io agent (как указано вами)
curl -fsSL https://cdn.coollabs.io/coolify/install.sh | sudo bash
```

Coolify.io автоматически настроит Runner в GitHub.

---

### Шаг 9: Клонирование репозитория как den

```bash
# На VPS (как den)
cd /home/den
git clone https://github.com/zaplakhov/game-river-raid.git
cd game-river-raid
```

---

### Шаг 10: Создание .env файла

```bash
# На VPS (как den)
cd /home/den/game-river-raid

cat > .env << 'EOF'
DOMAIN=river.79z.ru
EMAIL=denis.zaplakhov@gmail.com
EOF
```

---

### Шаг 11: Получение SSL сертификата через certbot

```bash
# На VPS (как den)
cd /home/den/game-river-raid

# Создать директории для SSL
mkdir -p certbot/conf certbot/www

# Получить сертификат
docker run --rm \
  -v $(pwd)/certbot/conf:/etc/letsencrypt \
  -v $(pwd)/certbot/www:/var/www/certbot \
  -p 80:80 \
  certbot/certbot:latest \
  certonly --webroot --webroot-path /var/www/certbot \
  --email denis.zaplakhov@gmail.com \
  --agree-tos \
  --no-eff-email \
  -d river.79z.ru
```

---

### Шаг 12: Настройка автообновления SSL

Auto-обновление уже настроено в `docker-compose.yml` через certbot контейнер.

certbot контейнер автоматически обновляет сертификаты каждые 12 часов.

**Проверка:**
```bash
# На VPS (как den)
cd /home/den/game-river-raid
docker logs river-raid-certbot
```

---

### Шаг 13: Запуск контейнеров

```bash
# На VPS (как den)
cd /home/den/game-river-raid
docker-compose up -d

# Проверить статус
docker ps

# Проверить логи
docker-compose logs -f
```

---

### Шаг 14: Проверка деплоя

```bash
# Health check
curl https://river.79z.ru/health

# API test
curl https://river.79z.ru/api/highscores
```

---

### Шаг 15: Создание Telegram WebApp

1. @BotFather → `/newapp`
2. Выбрать бота: `@riveraid_bot`
3. Заполнить поля:
   - Short Name: `game`
   - Title: `River Raid: Retro Strike`
   - Description: `Классическая River Raid в стиле ZX Spectrum! Соревнуйтесь за лучшие рекорды!`
   - URL: `https://river.79z.ru`
4. Получить URL: `https://t.me/riveraid_bot/game`

---

### Шаг 16: Тестирование автоматического деплоя

```bash
# На вашем компьютере (разработка)
cd /path/to/game-river-raid

# Внести изменения
micro index.html

# Commit и push
git add .
git commit -m "Test deployment"
git push origin main
```

Coolify.io автоматически деплоит на VPS!

Проверить логи в GitHub Actions: https://github.com/zaplakhov/game-river-raid/actions

---

## Использование после настройки

### Команды для управления Docker

```bash
# На VPS (как den)
cd /home/den/game-river-raid

# Просмотр статуса контейнеров
docker ps

# Просмотр логов всех контейнеров
docker-compose logs -f

# Просмотр логов только app
docker-compose logs -f app

# Перезапуск контейнеров
docker-compose restart

# Остановка контейнеров
docker-compose down

# Перезапуск только nginx
docker-compose restart nginx

# Перезапуск только app
docker-compose restart app

# Просмотр использования ресурсов
docker stats
```

### Ручное обновление

```bash
# На VPS (как den)
cd /home/den/game-river-raid
git pull origin main
docker-compose up -d
```

### Мониторинг ресурсов VPS

```bash
# RAM usage
free -h

# CPU usage
htop

# Disk usage
df -h

# Docker контейнеры
docker stats --no-stream
```

---

## Проверочные списки

### Перед запуском setup-vps.sh:

- [ ] VPS создан (Ubuntu 24.04 LTS, 4 vCPU, 8GB RAM, 120GB NVMe)
- [ ] SSH доступ как root проверен
- [ ] DNS запись `river.79z.ru` создана и propagating

### После создания файлов:

- [ ] deploy/setup-vps.sh создан
- [ ] docker-compose.yml создан/обновлён
- [ ] .github/workflows/deploy.yml создан
- [ ] Dockerfile существует
- [ ] nginx.conf существует
- [ ] .dockerignore существует

### После запуска setup-vps.sh:

- [ ] Пользователь `den` создан
- [ ] Zsh + Oh My Zsh установлены
- [ ] Тема robbyrussell установлена
- [ ] Micro текстовый редактор установлен
- [ ] Система очищена агрессивно
- [ ] Docker + Docker Compose установлены
- [ ] SSH ключи настроены
- [ ] Root login отключён
- [ ] GitHub Runner установлен (Coolify.io)

### После клонирования репозитория:

- [ ] Репозиторий склонирован в /home/den/game-river-raid
- [ ] .env файл создан
- [ ] Docker контейнеры запущены
- [ ] SSL сертификат получен
- [ ] HTTPS работает

### После создания Telegram WebApp:

- [ ] WebApp URL доступен
- [ ] Игра загружается в Telegram
- [ ] API работает
- [ ] Highscores сохраняются
- [ ] Автоматический деплой работает (git push → deploy)

---

## Возможные проблемы и решения

### Проблема: DNS не propagating

**Решение:**
- Подождать 1-24 часа после создания DNS записи
- Проверить: `dig river.79z.ru +short`

### Проблема: Certbot не может получить сертификат

**Решение:**
- Проверить что DNS запись указывает на VPS
- Проверить что порт 80 открыт: `ufw status`
- Попробовать повторно через 5 минут

### Проблема: Docker контейнеры не запускаются

**Решение:**
```bash
# Проверить логи
docker-compose logs

# Проверить что Docker запущен
systemctl status docker

# Перезапустить Docker
systemctl restart docker
```

### Проблема: Автоматический деплой не работает

**Решение:**
- Проверить GitHub Actions: https://github.com/zaplakhov/game-river-raid/actions
- Проверить что Coolify.io Runner в сети (в GitHub → Settings → Actions → Runners)
- Проверить логи workflow

---

## Полезные команды

### Подключение

```bash
# Подключение как den
ssh den@river.79z.ru

# Подключение как root (только для начальной настройки)
ssh root@<VPS_IP>
```

### Управление файлами

```bash
# Редактировать файл с Micro
micro docker-compose.yml

# Редактировать файл с Nano (если Micro недоступен)
nano docker-compose.yml
```

### Проверка статуса

```bash
# Проверить что контейнеры запущены
docker ps

# Проверить использование ресурсов
docker stats

# Проверить дисковое пространство
df -h

# Проверить RAM
free -h
```

### Логи

```bash
# Логи всех контейнеров
cd /home/den/game-river-raid && docker-compose logs

# Логи только app
docker logs river-raid-app

# Логи nginx
docker logs river-raid-nginx
```

---

## Полезные ссылки

- Coolify.io: https://coolify.io
- GitHub Actions: https://github.com/zaplakhov/game-river-raid/actions
- Docker Documentation: https://docs.docker.com/
- Docker Compose: https://docs.docker.com/compose/
- Nginx Documentation: https://nginx.org/en/docs/
- Let's Encrypt: https://letsencrypt.org/
- Oh My Zsh: https://ohmyz.sh/
- Micro Editor: https://micro-editor.github.io/

---

## Поддержка и дальнейшее развитие

### Мониторинг

- В будущем можно добавить Prometheus + Grafana для мониторинга
- Настроить алерты на email/Telegram при проблемах

### Резервное копирование

- Регулярно копировать `highscores.json` в облако (S3, Backblaze)
- Настроить автоматический backup через cron

### Обновления

- Всегда проверять логи после автоматического деплоя
- Тестировать изменения перед push на main branch
- Использовать feature branches для новых фич
