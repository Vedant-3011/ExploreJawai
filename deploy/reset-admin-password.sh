#!/usr/bin/env bash
# Set WordPress admin password without email (use GitHub secret WP_ADMIN_NEW_PASSWORD).
set -euo pipefail

PUBLIC="${1:-/var/www/html/domain/explorejawai.com/public_html}"
LOGIN="${EXPLORE_JAWAI_ADMIN_LOGIN:-admin}"
NEW_PASS="${WP_ADMIN_NEW_PASSWORD:-}"

if [[ -z "${NEW_PASS}" ]]; then
	echo "ERROR: Set WP_ADMIN_NEW_PASSWORD in the environment (do not commit)." >&2
	exit 1
fi

if ! command -v wp >/dev/null 2>&1; then
	echo "ERROR: wp-cli not found" >&2
	exit 1
fi

wp --allow-root --path="${PUBLIC}" user update "${LOGIN}" --user_pass="${NEW_PASS}"
echo "OK: Password updated for user_login=${LOGIN} (not printed). Log in at $(wp --allow-root --path="${PUBLIC}" option get siteurl)/wp-admin/"