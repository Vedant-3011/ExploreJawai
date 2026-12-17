#!/usr/bin/env bash
# Report post counts (publish/draft/trash) — compare with wp-admin → Posts.
set -euo pipefail

PUBLIC="${1:-/var/www/html/domain/explorejawai.com/public_html}"

wp() {
	command wp --allow-root --path="${PUBLIC}" "$@"
}

echo "=== Explore Jawai — post audit ==="
for status in publish draft pending private trash future; do
	n="$(wp post list --post_type=post --post_status="${status}" --format=count 2>/dev/null | tr -cd '0-9' || echo 0)"
	echo "${status}: ${n}"
done

echo "--- Published posts (newest first) ---"
wp post list --post_type=post --post_status=publish --orderby=date --order=DESC \
	--posts_per_page=100 --fields=ID,post_date,post_title,post_author --format=table 2>/dev/null || true

echo "=== Done ==="