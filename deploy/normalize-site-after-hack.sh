#!/usr/bin/env bash
# Restore normal public site + wp-admin post list after hack/spam (safe allowlist cleanup).
set -euo pipefail

PUBLIC="${1:-/var/www/html/domain/explorejawai.com/public_html}"
REPO="${2:-/var/www/html/domain/explorejawai.com/repo}"

wp() {
	command wp --allow-root --path="${PUBLIC}" "$@"
}

echo "=== Normalize Explore Jawai site ==="

bash "${REPO}/deploy/harden-wp-security.sh" "${PUBLIC}"
bash "${REPO}/deploy/cleanup-spam-posts.sh" "${PUBLIC}" "${REPO}"

echo "--- Empty trash (all statuses) ---"
trash_ids="$(wp post list --post_type=post --post_status=trash --format=ids 2>/dev/null || true)"
if [[ -n "${trash_ids}" ]]; then
	wp post delete ${trash_ids} --force 2>/dev/null || true
	echo "Removed trashed posts."
fi

echo "--- One SEO plugin (avoid layout/admin conflicts) ---"
if wp plugin is-active wp-seopress 2>/dev/null && wp plugin is-active wordpress-seo 2>/dev/null; then
	echo "Deactivating SEOPress; keeping Yoast SEO active."
	wp plugin deactivate wp-seopress 2>/dev/null || true
fi

bash "${REPO}/deploy/repair-block-theme.sh" "${PUBLIC}"
WP_PATH="${PUBLIC}" bash "${REPO}/deploy/set-blog-page.sh" 2>/dev/null || true

wp rewrite flush 2>/dev/null || true
wp cache flush 2>/dev/null || true

echo "--- Final counts ---"
for status in publish draft pending private trash; do
	n="$(wp post list --post_type=post --post_status="${status}" --format=count 2>/dev/null | tr -cd '0-9' || echo 0)"
	echo "posts/${status}: ${n}"
done

echo "=== Normalize complete — refresh wp-admin Posts (All) ==="