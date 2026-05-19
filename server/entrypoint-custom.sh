#!/bin/bash
set -e

DB_HOST_ONLY="${WORDPRESS_DB_HOST%%:*}"

echo "Waiting for database TCP port on $DB_HOST_ONLY:3306..."
while ! (echo > /dev/tcp/$DB_HOST_ONLY/3306) >/dev/null 2>&1; do
    sleep 1
done

WP_CLI="php -d memory_limit=-1 /usr/local/bin/wp"

if [ ! -f wp-load.php ]; then
    $WP_CLI core download --allow-root --force
fi

if [ ! -f wp-config.php ]; then
    $WP_CLI config create \
        --dbname="${WORDPRESS_DB_NAME}" \
        --dbuser="${WORDPRESS_DB_USER}" \
        --dbpass="${WORDPRESS_DB_PASSWORD}" \
        --dbhost="${WORDPRESS_DB_HOST}" \
        --allow-root --force
fi

# Allow Application Passwords over HTTP (local environment without SSL)
$WP_CLI config set WP_ENVIRONMENT_TYPE local --allow-root 2>/dev/null || true

if ! $WP_CLI core is-installed --allow-root; then
    $WP_CLI core install \
        --url="${WP_URL}" \
        --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --skip-email --allow-root
fi

echo "Configuring Apache to pass Authorization header..."
# Apache fix: force it to pass HTTP_AUTHORIZATION to PHP
if [ ! -f .htaccess ]; then
    echo "RewriteEngine On" > .htaccess
fi
if ! grep -q "HTTP:Authorization" .htaccess; then
    echo "RewriteRule .* - [E=HTTP_AUTHORIZATION:%{HTTP:Authorization}]" >> .htaccess
fi

echo "Registering Application Password from environment..."
# Register the known password from .env
# This allows the client to use WP_APPLICATION_PASSWORD directly from its env
php -d memory_limit=-1 -r "
require('/var/www/html/wp-load.php');
\$user = get_user_by('login', getenv('WP_ADMIN_USER'));
if (!\$user) { echo 'ERROR: user not found' . PHP_EOL; exit(1); }

// Clear old Application Passwords for this app
\$existing = get_user_meta(\$user->ID, '_application_passwords', true) ?: [];
\$existing  = array_values(array_filter(\$existing, fn(\$p) => \$p['name'] !== 'laravel-client'));

// Normalize password (WordPress removes all non-alphanumeric characters during authentication)
\$raw_pass = getenv('WP_APPLICATION_PASSWORD');
\$clean_pass = preg_replace('/[^a-z\d]/i', '', \$raw_pass);

\$hashed_pass = class_exists('WP_Application_Passwords')
    ? WP_Application_Passwords::hash_password(\$clean_pass)
    : wp_hash_password(\$clean_pass);

// Add a new entry with the known password
\$existing[] = [
    'uuid'      => wp_generate_uuid4(),
    'app_id'    => '',
    'name'      => 'laravel-client',
    'password'  => \$hashed_pass,
    'created'   => time(),
    'last_used' => null,
    'last_ip'   => null,
];
update_user_meta(\$user->ID, '_application_passwords', \$existing);
echo 'Application Password registered successfully.' . PHP_EOL;
"

echo "========================================================"
echo " WordPress is ready!"
echo "========================================================"

exec docker-entrypoint.sh apache2-foreground
