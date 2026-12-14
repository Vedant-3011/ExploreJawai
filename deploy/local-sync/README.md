# Production → local sync files

After running **GitHub Actions → Export production backup**, download these from the server folder  
`/var/www/html/domain/explorejawai.com/backups/latest/` into **this directory**:

- `database.sql`
- `uploads.tar.gz`
- `plugins.tar.gz` (optional)
- `manifest.txt`

Then run from repo root:

```powershell
.\scripts\sync-production-to-local.ps1
```

See **`OFFICE-CHECKLIST.md`** at the repo root.