# Link Development – Claude Code plugins

Team plugin marketplace for Claude Code.

| Plugin | What it does |
|---|---|
| `d365-translate` | Translates a Dynamics 365 / Power Apps solution's labels (e.g. to Arabic) end to end: export translations → Claude translates with the team glossary → import → publish. |

## For new users (one time, ~2 minutes)

**You need:** Claude desktop app (Code tab) on Windows, access to the Git repo hosting this marketplace, and System Customizer (or System Administrator) in the Power Apps environment you'll translate.

1. In Claude Code, add the marketplace (GitHub repo `Abdullah-Magdy-Muhammed/claude-plugins`):
   ```
   /plugin marketplace add Abdullah-Magdy-Muhammed/claude-plugins
   ```
2. Install the plugin:
   ```
   /plugin install d365-translate@linkdev-plugins
   ```
3. Start a new session, then just ask, for example:
   > Translate the solution "Customer Service Core" in the "UAT" environment to Arabic

   Claude opens make.powerapps.com in its built-in browser. The first time, sign in with your Microsoft account in the browser pane; it is remembered afterwards. Claude asks you before downloading the export and before importing/publishing.

Updates: `/plugin marketplace update linkdev-plugins` (or enable auto-update for the marketplace in `/plugin`).

## For maintainers

- Plugin lives in `plugins/d365-translate/`. Bump `version` in **both** `plugins/d365-translate/.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json` when you change it, so users get the update.
- Shared terminology: `plugins/d365-translate/skills/d365-translate/glossary.md`. Changes via pull request so the team stays consistent.
- Test locally before pushing:
  ```
  claude plugin validate .
  /plugin marketplace add C:\path\to\this\folder
  /plugin install d365-translate@linkdev-plugins
  ```
