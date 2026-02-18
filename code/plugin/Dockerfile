FROM php:8.4-apache

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    unzip git curl libzip-dev libjpeg-dev libpng-dev \
    libfreetype6-dev libicu-dev libxml2-dev libpq-dev cron && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

RUN docker-php-ext-configure gd --with-freetype --with-jpeg && \
    docker-php-ext-install mysqli zip gd intl soap exif pgsql pdo_pgsql opcache

RUN git clone --branch MOODLE_500_STABLE --depth 1 git://git.moodle.org/moodle.git /tmp/moodle && \
    cp -rf /tmp/moodle/* /var/www/html/ && \
    rm -rf /tmp/moodle

RUN { \
    echo 'max_input_vars=5000'; \
    echo 'opcache.enable=1'; \
    echo 'opcache.enable_cli=1'; \
    echo 'opcache.memory_consumption=128'; \
    echo 'opcache.interned_strings_buffer=8'; \
    echo 'opcache.max_accelerated_files=10000'; \
    echo 'opcache.revalidate_freq=60'; \
    echo 'opcache.validate_timestamps=1'; \
    } > /usr/local/etc/php/conf.d/moodle.ini

RUN mkdir -p /var/www/moodledata && \
    chown -R www-data:www-data /var/www/ && \
    echo "* * * * * www-data /usr/local/bin/php /var/www/html/admin/cli/cron.php > /dev/null" > /etc/cron.d/moodle-cron && \
    chmod 0644 /etc/cron.d/moodle-cron

WORKDIR /var/www/html

ARG ENVIRONMENT=local
ENV ENVIRONMENT=${ENVIRONMENT}

COPY --chmod=755 entrypoint.sh /entrypoint.sh
COPY --chmod=644 000-default.conf /etc/apache2/sites-available/000-default.conf
COPY --chmod=644 remoteip.conf /etc/apache2/conf-available/remoteip.conf

RUN if [ "$ENVIRONMENT" = "production" ]; then \
        a2enmod remoteip && a2enconf remoteip; \
    fi && \
    a2enmod rewrite headers

EXPOSE 80

ENTRYPOINT ["/bin/bash", "/entrypoint.sh"]