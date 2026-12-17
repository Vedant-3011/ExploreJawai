#!/usr/bin/env bash
# Restore site owner (admin) role and capabilities on production after DB/user corruption.
set -euo pipefail

PUBLIC="${1:-/var/www/html/domain/explorejawai.com/public_html}"
LOGIN="${EXPLORE_JAWAI_ADMIN_LOGIN:-admin}"

wp() {
	command wp --allow-root --path="${PUBLIC}" "$@"
}

echo "=== Repair WordPress admin user: ${LOGIN} ==="

if ! wp user get "${LOGIN}" --field=ID >/dev/null 2>&1; then
	echo "ERROR: No user with login '${LOGIN}'. Create it in wp-admin or import users from backup." >&2
	exit 1
fi

UID="$(wp user get "${LOGIN}" --field=ID)"
echo "User ID: ${UID}"

wp user set-role "${LOGIN}" administrator

wp user get "${LOGIN}" --fields=ID,user_login,user_email,roles
echo "=== Done. Log out and log in again at $(wp option get siteurl)/wp-admin/ ==="