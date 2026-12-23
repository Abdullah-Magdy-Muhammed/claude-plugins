# Solution Localizer

Translate a Dynamics 365 / Power Apps (Dataverse) solution with Claude.

**Guided:** send `/solution-localizer:translate` with nothing after it and click through 5 steps: **environment → solution → language → table names → how far to go** (export only, export + import, or export + import + publish).

**One message:** fill in the template, and Claude asks nothing you already answered:

```
/solution-localizer:translate
Environment: My Dev Environment
Solution: Customer Service Core
Language: Arabic
Table names: skip
Run mode: Export + import + publish
Scope: new labels only
My words:
- Case = طلب
Terms file:
```

All template fields, recipes, install steps and troubleshooting are in the [repo README](../../README.md).

## What happens
**Language:** Claude reads the languages installed in your environment and lets you pick one.

Steps 4 and 5 run only if your run mode includes them.

1. **Export:** Claude opens make.powerapps.com in the built-in browser → Solutions → ⋮ → Translations → Export translations.
2. **Translate:** it finds the labels to translate (new ones, plus existing ones that contain your words) and translates them using your words → terms file → team glossary. Repeated texts are translated once.
3. **Check:** empty translations, broken placeholders and texts too long to import stop the run until they're fixed. It also saves `undo.zip` with the previous texts.
4. **Import:** it builds a small import file holding only the changed rows (fast, no timeouts) → Import translations, checking the import job without waiting on the page.
5. **Publish:** Publish all customizations, through the browser or `pac solution publish --async`.
6. **Summary:** a status line, sample labels (source → chosen language), and `review.csv` (opens in Excel) for a native-speaker check.

Already have a `CrmTranslations_*.zip`? Tell Claude its path and step 1 is skipped.

## Requirements
Claude desktop app (Code tab) on Windows · Windows PowerShell 5.1+ (built in) · target language enabled in the environment · System Customizer role.

**Not covered by the translation file:** canvas apps, JS web resources, email templates, Power Automate texts, Copilot / Power Pages content, data records.

## Files
| File | Purpose |
|---|---|
| `commands/translate.md` | The `/solution-localizer:translate` command: guided start or one-message template |
| `templates/terms-template.csv` | Starter word list (English, Translation, Notes) – open in Excel, save as CSV UTF-8 |
| `skills/solution-localizer/SKILL.md` | The workflow Claude follows |
| `skills/solution-localizer/glossary.md` | Team terminology for Arabic (edit via PR). Other languages: add `glossary.<LCID>.md`, e.g. `glossary.1036.md` |
| `skills/solution-localizer/scripts/languages.ps1` | Lists the languages installed in the environment → `languages.json` |
| `skills/solution-localizer/scripts/extract.ps1` | Lists each different text to translate once (`-All`, `-Words`, `-PlusNew`, `-Entity`, `-ExcludeIds`) → `pending.json` |
| `skills/solution-localizer/scripts/tables.ps1` | Lists every table with its name, plural and current translation → `tables.json` |
| `skills/solution-localizer/scripts/apply.ps1` | Checks the translations, then writes the small import zip, `undo.zip` and `review.csv` (`-Full` for the whole file) |

Independent project, not made or endorsed by Microsoft. Dynamics 365, Power Apps and Dataverse are Microsoft products.

## License

[MIT](LICENSE) © 2026 Abdullah Magdy
