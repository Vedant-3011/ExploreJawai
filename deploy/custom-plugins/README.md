# Custom WordPress plugins (Explore Jawai)

Deploy **does not delete** `wp-content/plugins/` on the server. Public plugins are re-installed from WordPress.org via `deploy/restore-wordpress-plugins.sh`.

Place custom plugin folders here so they deploy to production:

- `aero-dashboard-go/`
- `claude-yoast-rest-fields/`
- `prop-pik-chatgpt-yoast-sync/`

Each folder must contain the main plugin PHP file WordPress expects (same names as above).

After copying ZIPs here, commit and push — the restore script will sync them to the server on the next deploy.