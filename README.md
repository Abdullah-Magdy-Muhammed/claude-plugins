# Claude plugins for Dynamics 365 / Power Platform

By Abdullah Magdy. Each plugin works on its own: **install only the one you need.**

| | [Solution Designer](#solution-designer) | [Solution Localizer](#solution-localizer) |
|---|---|---|
| **Use it to** | Write or review a technical design document | Translate a solution's labels |
| **You give it** | A prototype, a BRD or an existing design | An environment and a solution |
| **You get** | A Word document: tables, fields, BPF, business rules, plug-ins, SLA, security | Translated labels, imported and published if you choose |
| **Works in** | The Claude app and Claude Code | Everything: desktop app, **Code** tab, on Windows. Translation only: chat |
| **Command** | `/solution-designer:design` | `/solution-localizer:translate` |
| **Full guide** | [Open](plugins/solution-designer/README.md) | [Open](plugins/solution-localizer/README.md) |

---

## Add the marketplace (one time, for either plugin)

In the Claude app: **Customize → Plugins → Add → Add marketplace → Add from a repository**, then enter:

```
Abdullah-Magdy-Muhammed/claude-plugins
```

This only makes the plugins available. You then install the one you want below. Using a terminal? The commands are in each full guide.

---

## Solution Designer

Creates, extends or reviews a Dynamics 365 / Power Platform technical design from your files.

1. **Install:** Customize → Plugins → **Discover** → **solution-designer** → add it.
2. **Attach your files** in a new chat: a prototype, a BRD or an existing design. One is enough.
3. **Start:** send this with nothing after it:
   ```
   /solution-designer:design
   ```
4. **Click the answers:** files → goal → modules → content → channels. Steps your files already answer are skipped.
5. **Review the analysis** and the main decisions. Nothing is written until you approve.
6. **Get the Word document.** Your original file is never overwritten.

**[Full Solution Designer guide →](plugins/solution-designer/README.md)**

---

## Solution Localizer

Translates a Dynamics 365 / Power Apps solution into any language installed in your environment (Arabic, French, …).

1. **Turn on your language** in the environment, if it isn't there yet ([how](plugins/solution-localizer/README.md#step-1--turn-on-your-language-in-the-environment-one-time-per-environment)).
2. **Install:** Customize → Plugins → **Discover** → **solution-localizer** → add it.
3. **Open a session** in the Claude desktop app, **Code** tab, on Windows. In a regular chat, use [manual mode](plugins/solution-localizer/README.md#manual-mode-no-code-tab).
4. **Start:** send this with nothing after it:
   ```
   /solution-localizer:translate
   ```
5. **Click the answers:** environment → solution → language → table names → how far to go.
6. **Check the result** in the app. If you don't like it, say *"undo this translation"*.

**[Full Solution Localizer guide →](plugins/solution-localizer/README.md)**

---

## For maintainers

| | Solution Designer | Solution Localizer |
|---|---|---|
| **Folder** | `plugins/solution-designer/` | `plugins/solution-localizer/` |
| **Command** | `commands/design.md` | `commands/translate.md` |
| **Workflow** | `skills/solution-designer/SKILL.md` | `skills/solution-localizer/SKILL.md` |
| **Supporting files** | `skills/solution-designer/specifications.md` | `skills/solution-localizer/glossary.md` and `scripts/` |

- Bump `version` in **both** the plugin's `.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json` on every change, so users get the update.
- Keep each plugin's steps in its own README. This page only gives the short version.
- Test locally before pushing: `/plugin marketplace add C:\path\to\this\folder`, then `/plugin install <plugin-name>@abdullah-magdy-plugins`.

Independent project, not made or endorsed by Microsoft. Dynamics 365, Power Apps and Dataverse are Microsoft products.

## License

[MIT](LICENSE) © 2026 Abdullah Magdy
