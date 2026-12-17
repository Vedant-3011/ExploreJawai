#!/usr/bin/env bash
set -euo pipefail

SITE_ROOT="/var/www/html/domain/explorejawai.com"
REPO_DIR="${SITE_ROOT}/repo"
PUBLIC="${SITE_ROOT}/public_html"

# Preserves DB content: rsync never touches wp-config.php, uploads, or posts.
cd "${REPO_DIR}"
git fetch --prune origin main || git remote prune origin
git checkout -f main
git reset --hard "origin/main" 2>/dev/null || git pull --ff-only origin main
# origin on server: git@github-explorejawai:Vedant-3011/ExploreJawai.git

rsync -a --delete \
  --exclude 'wp-config.php' \
  --exclude 'wp-mail-secrets.php' \
  --exclude 'wp-content/cache/' \
  --exclude 'wp-content/uploads/' \
  --exclude 'wp-content/upgrade/' \
  --exclude 'wp-content/upgrade-temp-backup/' \
  --exclude 'wp-content/plugins/' \
  "${REPO_DIR}/public_html/" "${PUBLIC}/"

chown -R www-data:www-data "${PUBLIC}"
bash "${REPO_DIR}/deploy/repair-wp-config-fs-method.sh" "${PUBLIC}"
bash "${REPO_DIR}/deploy/fix-wp-content-permissions.sh" "${PUBLIC}"
bash "${REPO_DIR}/deploy/harden-wp-security.sh" "${PUBLIC}"
bash "${REPO_DIR}/deploy/repair-admin-user.sh" "${PUBLIC}"
bash "${REPO_DIR}/deploy/restore-wordpress-plugins.sh" "${PUBLIC}"
bash "${REPO_DIR}/deploy/normalize-site-after-hack.sh" "${PUBLIC}" "${REPO_DIR}"

bash "${REPO_DIR}/deploy/repair-block-theme.sh" "${PUBLIC}"
WP_PATH="${PUBLIC}" bash "${REPO_DIR}/deploy/set-about-page.sh"

# UTF-8 BOM in theme PHP breaks wp-login cookies ("unexpected output").
FUNC_PHP="${PUBLIC}/wp-content/themes/explore-jawai/functions.php"
if [[ -f "${FUNC_PHP}" ]]; then
	python3 -c "p='${FUNC_PHP}'; d=open(p,'rb').read(); open(p,'wb').write(d[3:] if d[:3]==b'\\xef\\xbb\\xbf' else d)" 2>/dev/null || true
fi
WP_PATH="${PUBLIC}" bash "${REPO_DIR}/deploy/set-blog-page.sh"
WP_PATH="${PUBLIC}" bash "${REPO_DIR}/deploy/set-contact-page.sh"
REPO_DIR="${REPO_DIR}" WP_PATH="${PUBLIC}" bash "${REPO_DIR}/deploy/setup-contact-form-7.sh"
bash "${REPO_DIR}/deploy/ensure-mail-transport.sh"
bash "${REPO_DIR}/deploy/ensure-journal-posts.sh" "${PUBLIC}"
bash "${REPO_DIR}/deploy/unpublish-plan-your-trip-page.sh" "${PUBLIC}"
bash "${REPO_DIR}/deploy/set-site-logo.sh"
bash "${REPO_DIR}/deploy/verify-homepage.sh" "https://explorejawai.com/"
bash "${REPO_DIR}/deploy/verify-blog-page.sh" "https://explorejawai.com/blog/"

echo "Deploy complete: ${PUBLIC}"