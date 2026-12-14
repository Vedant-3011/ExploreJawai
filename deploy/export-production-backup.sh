#!/usr/bin/env bash
# Export DB + uploads + plugins for local sync (does not include wp-config secrets).
set -euo pipefail

SITE_ROOT="/var/www/html/domain/explorejawai.com"
PUBLIC="${SITE_ROOT}/public_html"
BACKUP_ROOT="${SITE_ROOT}/backups"
STAMP="$(date -u +%Y%m%d-%H%M%S)"
OUT="${BACKUP_ROOT}/${STAMP}"
LATEST="${BACKUP_ROOT}/latest"

wp() {
	command wp --allow-root --path="${PUBLIC}" "$@"
}

mkdir -p "${OUT}"
echo "Exporting Explore Jawai → ${OUT}"

wp db export "${OUT}/database.sql" --add-drop-table
tar -czf "${OUT}/uploads.tar.gz" -C "${PUBLIC}/wp-content" uploads
tar -czf "${OUT}/plugins.tar.gz" -C "${PUBLIC}/wp-content" plugins

wp option get siteurl >"${OUT}/siteurl.txt" 2>/dev/null || true
wp option get home >"${OUT}/home.txt" 2>/dev/null || true
wp plugin list --format=csv >"${OUT}/plugins-list.csv" 2>/dev/null || true
wp user list --fields=ID,user_login,roles --format=csv >"${OUT}/users-list.csv" 2>/dev/null || true

{
	echo "created_utc=${STAMP}"
	echo "public_html=${PUBLIC}"
	echo "database=${OUT}/database.sql"
	echo "uploads=${OUT}/uploads.tar.gz"
	echo "plugins=${OUT}/plugins.tar.gz"
} >"${OUT}/manifest.txt"

rm -rf "${LATEST}"
ln -s "${OUT}" "${LATEST}"

chown -R www-data:www-data "${BACKUP_ROOT}" 2>/dev/null || true
chmod -R u+rwX "${BACKUP_ROOT}" 2>/dev/null || true

echo "Done. Download via SFTP from: ${LATEST}/"
ls -la "${OUT}"