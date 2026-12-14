#!/usr/bin/env bash
# Re-install plugins from WordPress.org when missing (deploy rsync must not delete wp-content/plugins/).
set -euo pipefail

PUBLIC="${1:-/var/www/html/domain/explorejawai.com/public_html}"

wp() {
	command wp --allow-root --path="${PUBLIC}" "$@"
}

echo "=== Restore plugins from WordPress.org (if missing) ==="

install_if_missing() {
	local slug="$1"
	local dir="$2"
	if [[ -d "${PUBLIC}/wp-content/plugins/${dir}" ]] && compgen -G "${PUBLIC}/wp-content/plugins/${dir}/*.php" >/dev/null; then
		echo "OK: ${dir} already on disk"
		wp plugin activate "${dir}" 2>/dev/null || true
		return 0
	fi
	echo "Installing ${slug} → ${dir}..."
	wp plugin install "${slug}" --activate 2>/dev/null \
		|| wp plugin install "${slug}" --force --activate 2>/dev/null \
		|| echo "WARN: could not install ${slug}" >&2
}

install_if_missing contact-form-7 contact-form-7
install_if_missing disable-comments disable-comments
install_if_missing google-site-kit google-site-kit
install_if_missing jetpack jetpack
install_if_missing wordpress-seo wordpress-seo
install_if_missing wp-seopress wp-seopress

echo "--- Custom plugins (not on WordPress.org) ---"
REPO="$(dirname "$(dirname "$(realpath "$0")")")"
CUSTOM=(
	aero-dashboard-go
	claude-yoast-rest-fields
	prop-pik-chatgpt-yoast-sync
)
for dir in "${CUSTOM[@]}"; do
	if [[ -d "${PUBLIC}/wp-content/plugins/${dir}" ]] && compgen -G "${PUBLIC}/wp-content/plugins/${dir}/*.php" >/dev/null; then
		echo "OK: custom plugin ${dir}"
		wp plugin activate "${dir}" 2>/dev/null || true
		continue
	fi
	src="${REPO}/deploy/custom-plugins/${dir}"
	if [[ -d "${src}" ]] && compgen -G "${src}/*.php" >/dev/null; then
		echo "Copying custom plugin from repo: ${dir}"
		mkdir -p "${PUBLIC}/wp-content/plugins/${dir}"
		rsync -a "${src}/" "${PUBLIC}/wp-content/plugins/${dir}/"
		wp plugin activate "${dir}" 2>/dev/null || true
		continue
	fi
	echo "MISSING: ${dir} — upload ZIP in wp-admin or add folder under deploy/custom-plugins/${dir}/"
done

echo "--- Installed plugins ---"
wp plugin list --fields=name,status,version --format=table 2>/dev/null || true
echo "=== Plugin restore done ==="