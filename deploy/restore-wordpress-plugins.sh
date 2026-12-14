#!/usr/bin/env bash
# Re-install plugins from WordPress.org when missing (deploy rsync must not delete wp-content/plugins/).
set -euo pipefail

PUBLIC="${1:-/var/www/html/domain/explorejawai.com/public_html}"

wp() {
	command wp --allow-root --path="${PUBLIC}" "$@"
}

echo "=== Restore plugins from WordPress.org (if missing) ==="

# Slug => folder expected by WordPress active_plugins option (when known).
declare -A ORG_PLUGINS=(
	[contact-form-7]=contact-form-7
	[disable-comments]=disable-comments
	[google-site-kit]=google-site-kit
	[jetpack]=jetpack
	[wordpress-seo]=wordpress-seo
	[wp-seopress]=wp-seopress
)

for slug in "${!ORG_PLUGINS[@]}"; do
	dir="${ORG_PLUGINS[$slug]}"
	if [[ -d "${PUBLIC}/wp-content/plugins/${dir}" ]] && compgen -G "${PUBLIC}/wp-content/plugins/${dir}/*.php" >/dev/null; then
		echo "OK: ${dir} already on disk"
		wp plugin activate "${dir}" 2>/dev/null || true
		continue
	fi
	echo "Installing ${slug}..."
	if wp plugin is-installed "${slug}" 2>/dev/null; then
		wp plugin install "${slug}" --force --activate 2>/dev/null || wp plugin activate "${slug}" 2>/dev/null || true
	else
		wp plugin install "${slug}" --activate 2>/dev/null || {
			echo "WARN: could not install ${slug}" >&2
		}
	fi
done

echo "--- Custom plugins (not on WordPress.org) — must exist on server or be uploaded in wp-admin ---"
CUSTOM=(
	aero-dashboard-go
	claude-yoast-rest-fields
	prop-pik-chatgpt-yoast-sync
)
missing_custom=0
for dir in "${CUSTOM[@]}"; do
	if [[ -d "${PUBLIC}/wp-content/plugins/${dir}" ]] && compgen -G "${PUBLIC}/wp-content/plugins/${dir}/*.php" >/dev/null; then
		echo "OK: custom plugin ${dir}"
		wp plugin activate "${dir}" 2>/dev/null || true
	else
		echo "MISSING: ${dir} — upload ZIP via Plugins → Add New, or add to repo deploy/custom-plugins/${dir}/"
		missing_custom=1
	fi
done

if [[ "${missing_custom}" -eq 1 && -d "${PUBLIC%/public_html}/repo/deploy/custom-plugins" ]]; then
	for dir in "${CUSTOM[@]}"; do
		src="${PUBLIC%/public_html}/repo/deploy/custom-plugins/${dir}"
		if [[ -d "${src}" ]]; then
			echo "Copying custom plugin from repo: ${dir}"
			rsync -a "${src}/" "${PUBLIC}/wp-content/plugins/${dir}/"
			wp plugin activate "${dir}" 2>/dev/null || true
		fi
	done
fi

echo "--- Active plugins ---"
wp plugin list --fields=name,status,version --format=table 2>/dev/null || true
echo "=== Plugin restore done ==="