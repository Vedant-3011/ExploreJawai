#!/usr/bin/env bash
# Remove post spam: keep slugs in deploy/content/keep-post-slugs.txt; force-delete everything else.
set -euo pipefail

PUBLIC="${1:-/var/www/html/domain/explorejawai.com/public_html}"
REPO="${2:-/var/www/html/domain/explorejawai.com/repo}"
KEEP_FILE="${REPO}/deploy/content/keep-post-slugs.txt"

wp() {
	command wp --allow-root --path="${PUBLIC}" "$@"
}

echo "=== Post counts by status (before) ==="
for status in publish draft pending private trash future; do
	n="$(wp post list --post_type=post --post_status="${status}" --format=count 2>/dev/null | tr -cd '0-9' || echo 0)"
	echo "${status}: ${n}"
done

if [[ ! -f "${KEEP_FILE}" ]]; then
	echo "Missing keep list: ${KEEP_FILE}" >&2
	exit 1
fi

mapfile -t KEEP_SLUGS < <(grep -vE '^\s*(#|$)' "${KEEP_FILE}" | tr -d '\r')

is_kept() {
	local slug="$1"
	for k in "${KEEP_SLUGS[@]}"; do
		[[ "${slug}" == "${k}" ]] && return 0
	done
	return 1
}

deleted=0
kept=0
while IFS= read -r pid; do
	[[ -z "${pid}" ]] && continue
	slug="$(wp post get "${pid}" --field=post_name 2>/dev/null || echo "")"
	title="$(wp post get "${pid}" --field=post_title 2>/dev/null || echo "")"
	if is_kept "${slug}"; then
		kept=$((kept + 1))
		continue
	fi
	echo "DELETE post ${pid} slug=${slug} title=${title:0:80}"
	wp post delete "${pid}" --force 2>/dev/null || true
	deleted=$((deleted + 1))
done < <(wp post list --post_type=post --post_status=any --format=ids 2>/dev/null || true)

echo "Kept ${kept} posts matching keep list; force-deleted ${deleted} others."

echo "=== Post counts by status (after) ==="
for status in publish draft pending private trash future; do
	n="$(wp post list --post_type=post --post_status="${status}" --format=count 2>/dev/null | tr -cd '0-9' || echo 0)"
	echo "${status}: ${n}"
done
echo "=== Cleanup complete ==="