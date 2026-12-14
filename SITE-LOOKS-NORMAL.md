# Make Explore Jawai look normal again

## What was wrong

1. **Hackers** created fake admin users and **thousands of spam posts** — the Posts screen in wp-admin looked endless.
2. **Deploy** briefly deleted plugins — errors like “Plugin file does not exist.”
3. **Two SEO plugins** (Yoast + SEOPress) at once can confuse admin and metadata.

The **public website** (homepage, blog, contact) uses the Explore Jawai theme and should look like the editorial design (green header, hero images, journal cards).

---

## What we fixed on the server

- Spam posts removed (keeps only real Jawai articles on the allowlist).
- Trash emptied.
- Only user **`admin`** can publish.
- Theme templates reset from git when deploy runs **normalize** script.
- **SEOPress deactivated** if Yoast is active (one SEO plugin).

---

## What you should do (5 minutes)

### A. WordPress admin

1. **Log out and log in again** as `admin`.
2. **Change your password** (Users → Profile).
3. Go to **Posts → All Posts** — titles should read as **normal horizontal lines** (not one letter per line). The wide “Meta Description” column was removed from this screen; edit SEO inside each post in Yoast if needed.
4. Top of the list: open the status filter and choose **Published** — you should see about **22** real articles, not hundreds.
5. Choose **Trash** — if anything is left, **Empty Trash**.
6. **Plugins** — red “file does not exist” messages should be gone after reinstall. If not, **Plugins → Add New** and reinstall, or run GitHub Action **Restore WordPress plugins**.
7. Keep **Yoast SEO** OR **SEOPress**, not both (we left **Yoast** on).

### B. Public site check

Open in a private window:

| Page | URL |
|------|-----|
| Home | https://explorejawai.com/ |
| Blog | https://explorejawai.com/blog/ |
| Contact | https://explorejawai.com/contact/ |

You should see: logo header, hero section, cream/green editorial layout, ~22 blog posts on the journal (paginated).

Hard refresh: **Ctrl + F5**.

### C. If admin still looks wrong

GitHub → **Actions** → **Emergency spam cleanup (production)** → **Run workflow**.

Then reload **Posts** in wp-admin.

---

## Local copy matches online

See **`OFFICE-CHECKLIST.md`** → Part 2 (export backup + `sync-production-to-local.ps1`).