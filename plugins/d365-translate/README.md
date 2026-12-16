# d365-translate

Translate Dynamics 365 / Power Apps (Dataverse) solution labels with Claude.

**Flow:** make.powerapps.com → Solutions → ⋮ → Translations → Export translations → Claude fills the target-language column (default Arabic, 1025) using `glossary.md` → Import translations → Publish all customizations.

**Use:** ask Claude "translate solution X to Arabic", or run `/d365-translate:d365-translate`. Already have a `CrmTranslations_*.zip`? Give Claude its path and it skips the browser export.

**Outputs:** `CrmTranslations_<Solution>_<LCID>.zip` (ready to import) and `review.csv` for a native-speaker check.

**Requirements:** Windows PowerShell 5.1+ (built in), Claude desktop app for the browser steps, target language enabled in the environment, System Customizer role.

**Not covered by the translation file:** canvas apps, JS web resources, email templates, Power Automate texts, Copilot / Power Pages content, data records.

## Files
- `skills/d365-translate/SKILL.md`: the workflow Claude follows
- `skills/d365-translate/glossary.md`: team terminology (edit via PR)
- `skills/d365-translate/scripts/extract.ps1`: lists untranslated labels → `pending.json`
- `skills/d365-translate/scripts/apply.ps1`: writes `translations.json` back → importable zip
