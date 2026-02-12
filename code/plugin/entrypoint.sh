#!/bin/bash
set -e

MOODLE_CONFIG="/var/www/html/config.php"

if [ -f "$MOODLE_CONFIG" ]; then

    if [ ! -z "$MOODLE_URL" ]; then
        echo "Setting Moodle URL to: $MOODLE_URL"

        if grep -q "\$CFG->wwwroot" "$MOODLE_CONFIG"; then
            sed -i "s|\$CFG->wwwroot.*=.*|\$CFG->wwwroot = '$MOODLE_URL';|g" "$MOODLE_CONFIG"
        else
            echo "\$CFG->wwwroot = '$MOODLE_URL';" >> "$MOODLE_CONFIG"
        fi
    fi

    if [ ! -z "$MOODLE_SSL_PROXY" ]; then
        echo "Setting Moodle sslproxy to: $MOODLE_SSL_PROXY"

        if grep -q "\$CFG->sslproxy" "$MOODLE_CONFIG"; then
            sed -i "s|\$CFG->sslproxy.*=.*|\$CFG->sslproxy = $MOODLE_SSL_PROXY;|g" "$MOODLE_CONFIG"
        else
            echo "\$CFG->sslproxy = $MOODLE_SSL_PROXY;" >> "$MOODLE_CONFIG"
        fi
    fi
fi

service cron start
exec apache2-foreground
