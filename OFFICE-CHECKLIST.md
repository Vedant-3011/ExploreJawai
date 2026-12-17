# Explore Jawai — office checklist (security + local copy)

Use this when you are back at the office. **Online site:** https://explorejawai.com  
**Code** is already on GitHub (`main` → auto-deploy). **Content** (posts, pages, media, plugin files) lives in the WordPress database and on the server — use the sync steps below so your **local** site matches **online**.

---

## Part 1 — Security (do first, ~30 minutes)

### Already done on the server (you only verify)

- [ ] **Plugins → Plugins** — Jetpack, Contact Form 7, Disable Comments, Google Site Kit, Yoast, SEOPress should be present (not “file does not exist”).
- [ ] **Users → All Users** — you should see **only one** administrator: **`admin`**. If you see anyone else, delete them (or tell us).
- [ ] Must-use plugin **Explore Jawai Security** is active (you will not see it in the normal list; it is under must-use if you use a “Must Use” plugin viewer, or trust deploy).

### You must do in wp-admin

1. [ ] **Change password** — Users → Profile (`admin`) → set a **new strong password** (old one may have been exposed when the site was hacked).
2. [ ] **Two-factor login** — install **Two-Factor** (WordPress.org) or use Jetpack’s protect/login features; enable 2FA for `admin`.
3. [ ] **Review posts** — Posts → **All Posts** (top: show **All** / **Trash**). We run **Emergency spam cleanup** on the server to delete posts not on the allowlist; only keep real Jawai guides. If spam returns, **change your `admin` password immediately** (attackers may still know it).
4. [ ] **One SEO plugin** — you have **Yoast** and **SEOPress**; **deactivate** the one you do not use (both active can break SEO).
5. [ ] **Custom plugins** (if you still need them) — upload ZIPs again under **Plugins → Add New → Upload**:
   - `aero-dashboard-go`
   - `claude-yoast-rest-fields`
   - `prop-pik-chatgpt-yoast-sync`  
   Or copy folders into `deploy/custom-plugins/<name>/` in this repo and push (see `deploy/custom-plugins/README.md`).
6. [ ] **Reconnect services** after reinstall — Google Site Kit, Jetpack, Yoast: open each plugin and sign in / reconnect analytics.
7. [ ] **Test contact form** — submit a test on https://explorejawai.com/contact/ and confirm email arrives.

### Password reset email not arriving

WordPress sends reset mail with `wp_mail()`. On the VPS, plain **Postfix** often **does not deliver** to Gmail/Outlook (SPF/DKIM). Fix:

1. In **Hostinger hPanel → Emails**, create or confirm mailbox **`admin@explorejawai.com`** and note its **email password**.
2. On the server, copy `deploy/wp-mail-secrets.php.example` to **`public_html/wp-mail-secrets.php`**, fill in SMTP user/password (file is **not** in Git; deploy excludes it).
3. **Settings → General** — set **Administration Email Address** to the same mailbox you can read.
4. GitHub → **Actions → Diagnose / fix WordPress mail** — run with **send test** = true; check inbox and spam.
5. **Without email:** add GitHub repo secret **`WP_ADMIN_NEW_PASSWORD`**, run the same workflow with **reset password** = true, then log in at `/wp-admin/` with username **`admin`** and that new password.

### Optional (recommended)

- [ ] Install **Wordfence** or **Solid Security** for firewall + login limits.
- [ ] In **Settings → General**, confirm **Membership** (“Anyone can register”) is **unchecked**.

---

## Part 2 — Local copy same as online

Your PC project folder has **theme + WordPress core from git**. It does **not** automatically have production **database**, **uploads**, or **all plugins**. After sync, local should match live content.

### One-time: local WordPress running

Follow **`LOCAL-WORDPRESS-SETUP.md`** (Laragon or XAMPP). You need:

- Document root → `...\Explore Jawai\public_html`
- Local URL e.g. `http://explore-jawai.test` or `http://localhost/explore-jawai/public_html`
- `wp-config.php` from `wp-config.example.php` with local database credentials

### Every time you want local = online

**On the server** (we added a script; run via GitHub or SSH):

1. In GitHub: **Actions** → **Export production backup** → **Run workflow**  
   *(or SSH as root and run `bash .../repo/deploy/export-production-backup.sh`)*

2. On the server, files appear in:  
   `/var/www/html/domain/explorejawai.com/backups/latest/`

3. **Download** with FileZilla / WinSCP (host `72.61.255.120`, SFTP, your SSH user) into this project:

   ```
   deploy/local-sync/
     database.sql
     uploads.tar.gz
     plugins.tar.gz   (optional but needed for full plugin parity)
     manifest.txt
   ```

4. **On your PC** (PowerShell, from repo root):

   ```powershell
   cd "D:\Office\Project\Projects\Explore Jawai"
   .\scripts\sync-production-to-local.ps1
   ```

   That imports the database, extracts uploads/plugins, and runs URL search-replace for your local URL.

5. Open your local site, log in as `admin` (use the **same password as production** until you change it locally), and spot-check home, blog, contact.

### Keep code in sync

```powershell
cd "D:\Office\Project\Projects\Explore Jawai"
git pull origin main
```

Production theme changes deploy automatically when you push `main`. **Never** copy `wp-config.php` from server into git (secrets).

---

## Part 3 — What deploy will not break anymore

- **Plugins** on the server are **excluded** from destructive rsync (deploy will not delete Jetpack, Yoast, etc.).
- **Unauthorized admin accounts** are removed on each deploy (only login **`admin`** is kept).
- **Publishing** is limited to administrators via `wp-content/mu-plugins/explore-jawai-security.php`.

---

## Quick contacts / paths

| Item | Location |
|------|----------|
| Live site | https://explorejawai.com |
| Repo | GitHub `Vedant-3011/ExploreJawai` |
| Server path | `/var/www/html/domain/explorejawai.com/public_html` |
| Local setup doc | `LOCAL-WORDPRESS-SETUP.md` |
| Plugin restore (manual) | GitHub Actions → **Restore WordPress plugins** |

If anything in this checklist fails (export, import, login), note the exact error message and we can fix the script or server permissions.