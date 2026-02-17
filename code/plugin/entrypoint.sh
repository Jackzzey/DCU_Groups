#!/bin/bash
set -e

export MOODLE_URL="${PROTOCOL:-http}://${DOMAIN:-localhost}${MOODLE_PATH:-:8080}"
export MOODLE_DJANGO_API="${PROTOCOL:-http}://server:8082/api/test"

MOODLE_CONFIG="/var/www/html/config.php"

if [ ! -f "$MOODLE_CONFIG" ]; then
    echo "Config not found. Generating fresh config.php..."
    if [ -f "/var/www/html/config-dist.php" ]; then
        cp /var/www/html/config-dist.php "$MOODLE_CONFIG"
    else
        echo "Error: config-dist.php not found at /var/www/html/"
        exit 1
    fi
fi

set_config() {
    local var_name=$1
    local var_value=$2
    local is_string=$3
    
    if [ ! -z "$var_value" ]; then
        sed -i "/\$CFG->$var_name/d" "$MOODLE_CONFIG"
        if [ "$is_string" = true ]; then
            sed -i "/require_once(__DIR__ . '\/lib\/setup.php')/i \$CFG->$var_name = '$var_value';" "$MOODLE_CONFIG"
        else
            sed -i "/require_once(__DIR__ . '\/lib\/setup.php')/i \$CFG->$var_name = $var_value;" "$MOODLE_CONFIG"
        fi
    fi
}

echo "Configuring Moodle using Environment Variables..."
echo "Environment: ${ENVIRONMENT:-local}"

set_config "dbtype" "$MOODLE_DB_TYPE" true
set_config "dbhost" "$MOODLE_DB_HOST" true
set_config "dbname" "$MOODLE_DB_NAME" true
set_config "dbuser" "$MOODLE_DB_USER" true
set_config "dbpass" "$MOODLE_DB_PASSWORD" true
set_config "prefix" "mdl_" true
set_config "dataroot" "/var/www/moodledata" true
set_config "directorypermissions" "0777" false
set_config "django_api" "$MOODLE_DJANGO_API" true

sed -i "/\/\/ DYNAMIC_HOST_LOGIC/d" "$MOODLE_CONFIG"
sed -i "/\$CFG->wwwroot =/d" "$MOODLE_CONFIG"

DYNAMIC_LOGIC="\$host = \$_SERVER['HTTP_HOST'] ?? 'moodle-app'; \
if (\$host === 'moodle-app' || \$host === 'moodle') { \
    \$CFG->wwwroot = 'http://moodle-app'; \
} else { \
    \$CFG->wwwroot = '$MOODLE_URL'; \
} // DYNAMIC_HOST_LOGIC"

sed -i "/require_once(__DIR__ . '\/lib\/setup.php')/i $DYNAMIC_LOGIC" "$MOODLE_CONFIG"

if [ "$ENVIRONMENT" = "production" ]; then
    echo "Configuring SSL proxy settings for production..."
    set_config "sslproxy" "true" false
    set_config "reverseproxy" "true" false
    sed -i "/\\\$_SERVER\['HTTPS'\]/d" "$MOODLE_CONFIG"
    sed -i "/require_once(__DIR__ . '\/lib\/setup.php')/i if (!empty(\$_SERVER['HTTP_X_FORWARDED_PROTO']) && \$_SERVER['HTTP_X_FORWARDED_PROTO'] == 'https') { \$_SERVER['HTTPS'] = 'on'; }" "$MOODLE_CONFIG"
else
    echo "Configuring for local development (no SSL proxy)..."
    set_config "sslproxy" "false" false
    set_config "reverseproxy" "false" false
    sed -i "/\\\$_SERVER\['HTTPS'\]/d" "$MOODLE_CONFIG"
fi

chown www-data:www-data "$MOODLE_CONFIG"
chmod 664 "$MOODLE_CONFIG"

service cron start

echo "Setting plugin permissions..."
chown -R www-data:www-data /var/www/html/blocks/groupmanager 2>/dev/null || true
chown -R www-data:www-data /var/www/html/local/redirector 2>/dev/null || true

exec apache2-foreground