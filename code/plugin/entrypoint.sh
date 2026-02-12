#!/bin/bash
set -e

MOODLE_CONFIG="/var/www/html/config.php"

if [ ! -f "$MOODLE_CONFIG" ]; then
    cp /var/www/html/config-dist.php "$MOODLE_CONFIG"
    chown www-data:www-data "$MOODLE_CONFIG"
fi

set_cfg_var () {
    VAR_NAME=$1
    VAR_VALUE=$2
    QUOTE=$3

    if grep -q "\$CFG->$VAR_NAME" "$MOODLE_CONFIG"; then
        if [ "$QUOTE" = "true" ]; then
            sed -i "s|\$CFG->$VAR_NAME.*=.*|\$CFG->$VAR_NAME = '$VAR_VALUE';|g" "$MOODLE_CONFIG"
        else
            sed -i "s|\$CFG->$VAR_NAME.*=.*|\$CFG->$VAR_NAME = $VAR_VALUE;|g" "$MOODLE_CONFIG"
        fi
    else
        if [ "$QUOTE" = "true" ]; then
            echo "\$CFG->$VAR_NAME = '$VAR_VALUE';" >> "$MOODLE_CONFIG"
        else
            echo "\$CFG->$VAR_NAME = $VAR_VALUE;" >> "$MOODLE_CONFIG"
        fi
    fi
}

if [ -f "$MOODLE_CONFIG" ]; then

    set_cfg_var "dataroot" "/var/www/moodledata" true
    set_cfg_var "directorypermissions" "0777" false

    [ ! -z "$MOODLE_URL" ] && set_cfg_var "wwwroot" "$MOODLE_URL" true
    [ ! -z "$MOODLE_SSL_PROXY" ] && set_cfg_var "sslproxy" "$MOODLE_SSL_PROXY" false

    [ ! -z "$MOODLE_DB_TYPE" ] && set_cfg_var "dbtype" "$MOODLE_DB_TYPE" true
    [ ! -z "$MOODLE_DB_LIBRARY" ] && set_cfg_var "dblibrary" "$MOODLE_DB_LIBRARY" true
    [ ! -z "$MOODLE_DB_HOST" ] && set_cfg_var "dbhost" "$MOODLE_DB_HOST" true
    [ ! -z "$MOODLE_DB_NAME" ] && set_cfg_var "dbname" "$MOODLE_DB_NAME" true
    [ ! -z "$MOODLE_DB_USER" ] && set_cfg_var "dbuser" "$MOODLE_DB_USER" true
    [ ! -z "$MOODLE_DB_PASSWORD" ] && set_cfg_var "dbpass" "$MOODLE_DB_PASSWORD" true
    [ ! -z "$MOODLE_DB_PREFIX" ] && set_cfg_var "prefix" "$MOODLE_DB_PREFIX" true

    [ ! -z "$MOODLE_DB_PERSIST" ] && set_cfg_var "dbpersist" "$MOODLE_DB_PERSIST" false
    [ ! -z "$MOODLE_DB_SOCKET" ] && set_cfg_var "dbsocket" "$MOODLE_DB_SOCKET" true
    [ ! -z "$MOODLE_DB_PORT" ] && set_cfg_var "dbport" "$MOODLE_DB_PORT" false

    [ ! -z "$MOODLE_DJANGO_API" ] && set_cfg_var "django_api" "$MOODLE_DJANGO_API" true

fi

service cron start
exec apache2-foreground
