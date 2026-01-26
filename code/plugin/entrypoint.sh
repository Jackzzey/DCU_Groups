#!/bin/bash
set -e

# Path to Moodle config
MOODLE_CONFIG="/var/www/html/config.php"

# If the MOODLE_URL env var is set, update or create the config line
if [ ! -z "$MOODLE_URL" ]; then
    echo "Setting Moodle source URL to: $MOODLE_URL"
    
    # If config.php exists, use sed to replace the line. 
    # If not, you might need to generate a basic config.php first.
    if [ -f "$MOODLE_CONFIG" ]; then
        sed -i "s|\$CFG->wwwroot.*=.*|\$CFG->wwwroot = '$MOODLE_URL';|g" "$MOODLE_CONFIG"
    fi
fi

# Start services
service cron start
exec apache2-foreground