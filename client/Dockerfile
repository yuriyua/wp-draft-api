FROM php:8.3-cli-alpine

# Встановлюємо необхідні системні утиліти та розширення PHP
RUN apk add --no-cache bash curl git unzip openssh-client \
    && docker-php-ext-install pcntl

# Встановлюємо Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/client

# Команда за замовчуванням — просто тримати контейнер запущеним, щоб ми могли викликати Artisan
CMD ["php", "-a"]
