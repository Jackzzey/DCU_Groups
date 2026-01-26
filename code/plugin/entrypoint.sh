#!/bin/env bash
set -e

MOODLE_CONFIG="/var/www/html/config.php"

if [ ! -z "$MOODLE_URL" ]; then
    echo "Setting Moodle source URL to: $MOODLE_URL"
    
    if [ -f "$MOODLE_CONFIG" ]; then
        sed -i "s|\$CFG->wwwroot.*=.*|\$CFG->wwwroot = '$MOODLE_URL';|g" "$MOODLE_CONFIG"
    fi
fi

service cron start

# Start Apache in the foreground
exec apache2-foreground
