#!/usr/bin/env bash
# Audit users/options and align database with Explore Jawai publishing lockdown.
set -euo pipefail

PUBLIC="${1:-/var/www/html/domain/explorejawai.com/public_html}"

wp() {
	command wp --allow-root --path="${PUBLIC}" "$@"
}

echo "=== Explore Jawai security audit ==="

wp option update users_can_register 0 2>/dev/null || true
wp option update default_role subscriber 2>/dev/null || true

# Only this login may remain an administrator (backdoor accounts are removed).
ALLOWED_ADMIN_LOGIN="${EXPLORE_JAWAI_ADMIN_LOGIN:-admin}"
PRIMARY_ADMIN_ID="$(wp user get "${ALLOWED_ADMIN_LOGIN}" --field=ID 2>/dev/null || echo "")"

echo "--- Removing unauthorized administrator accounts ---"
while IFS= read -r uid; do
	[[ -z "${uid}" ]] && continue
	login="$(wp user get "${uid}" --field=user_login 2>/dev/null || echo "")"
	if [[ -z "${login}" || "${login}" == "${ALLOWED_ADMIN_LOGIN}" ]]; then
		continue
	fi
	echo "DELETE admin account: ${login} (ID ${uid})"
	if [[ -n "${PRIMARY_ADMIN_ID}" ]]; then
		wp user delete "${uid}" --reassign="${PRIMARY_ADMIN_ID}" --yes 2>/dev/null || wp user delete "${uid}" --yes 2>/dev/null || true
	else
		wp user delete "${uid}" --yes 2>/dev/null || true
	fi
done < <(wp user list --role=administrator --field=ID 2>/dev/null || true)

echo "--- WordPress users (all) ---"
wp user list --fields=ID,user_login,user_email,roles,user_registered --format=table

echo "--- Demoting non-admin roles that can publish ---"
for role in author editor contributor; do
	while IFS= read -r uid; do
		[[ -z "${uid}" ]] && continue
		login="$(wp user get "${uid}" --field=user_login 2>/dev/null || echo "?")"
		echo "Demote ${login} (${uid}) from ${role} → subscriber"
		wp user set-role "${uid}" subscriber 2>/dev/null || true
	done < <(wp user list --role="${role}" --field=ID 2>/dev/null || true)
done

echo "--- Active plugins ---"
wp plugin list --status=active --fields=name,title,version,update --format=table 2>/dev/null || true

echo "--- Recent published posts (last 15) ---"
wp post list --post_status=publish --orderby=date --order=DESC --posts_per_page=15 \
	--fields=ID,post_date,post_title,post_author --format=table 2>/dev/null || true

post_count="$(wp post list --post_status=publish --format=count 2>/dev/null | tr -cd '0-9' || echo 0)"
user_count="$(wp user list --format=count 2>/dev/null | tr -cd '0-9' || echo 0)"
admin_count="$(wp user list --role=administrator --format=count 2>/dev/null | tr -cd '0-9' || echo 0)"

echo "Summary: ${post_count} published posts, ${user_count} users, ${admin_count} administrator(s)"
if [[ "${admin_count}" -gt 1 ]]; then
	echo "WARN: More than one administrator — review accounts above and remove any you do not recognise." >&2
fi

if [[ ! -f "${PUBLIC}/wp-content/mu-plugins/explore-jawai-security.php" ]]; then
	echo "WARN: mu-plugin explore-jawai-security.php missing — deploy theme/repo again." >&2
else
	echo "OK: must-use security plugin present"
fi

echo "=== Security harden complete ==="