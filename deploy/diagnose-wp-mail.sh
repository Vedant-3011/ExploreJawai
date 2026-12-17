#!/usr/bin/env bash
# Check why WordPress password-reset / wp_mail may not arrive.
set -euo pipefail

PUBLIC="${1:-/var/www/html/domain/explorejawai.com/public_html}"

wp() {
	command wp --allow-root --path="${PUBLIC}" "$@"
}

echo "=== WordPress mail diagnostic ==="
echo "Site URL: $(wp option get siteurl 2>/dev/null || echo '?')"
echo "Admin email (Settings → General): $(wp option get admin_email 2>/dev/null || echo '?')"
echo "admin user email: $(wp user get admin --field=user_email 2>/dev/null || echo 'NO admin USER')"

if [[ -f "${PUBLIC}/wp-mail-secrets.php" ]]; then
	echo "SMTP: wp-mail-secrets.php present on server."
else
	echo "SMTP: wp-mail-secrets.php MISSING — password reset uses PHP/postfix only (often blocked or spam)."
fi

if wp eval 'echo explore_jawai_mail_smtp_enabled() ? "SMTP MU-plugin: active\n" : "SMTP MU-plugin: not configured\n";' 2>/dev/null; then
	:
else
	echo "SMTP MU-plugin: explore-jawai-mail.php not loaded yet (deploy mu-plugins)."
fi

echo "--- sendmail / postfix ---"
if command -v sendmail >/dev/null 2>&1; then
	echo "sendmail: $(command -v sendmail)"
else
	echo "sendmail: not found"
fi
systemctl is-active postfix 2>/dev/null && postconf myhostname myorigin 2>/dev/null | head -5 || echo "postfix: not running"

TEST_TO="${EXPLORE_JAWAI_MAIL_TEST_TO:-}"
if [[ -n "${TEST_TO}" ]]; then
	echo "--- wp_mail test to ${TEST_TO} ---"
	wp eval "var_dump( wp_mail( '${TEST_TO}', 'Explore Jawai wp_mail test', 'If you received this, WordPress mail works.' ) );" 2>/dev/null || true
else
	echo "Skip live send (set EXPLORE_JAWAI_MAIL_TEST_TO to run test)."
fi

echo "=== Done ==="