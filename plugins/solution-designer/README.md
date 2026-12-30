# Solution Designer

Create, extend or review a Dynamics 365 / Power Platform technical design document with Claude, from a prototype, a BRD or an existing design.

## Install

```
/plugin marketplace add Abdullah-Magdy-Muhammed/claude-plugins
/plugin install solution-designer@abdullah-magdy-plugins
```

Then start a new session.

## Use

**Guided:** give Claude your files, send `/solution-designer:design` with nothing after it, and click the answers.

**One message:** fill in the template, and Claude asks nothing you already answered:

```
/solution-designer:design
Prototype: Prototype.html
Existing design: Technical_Design_v0.1.docx
Mode: Create or extend
Modules: all
Sections: all
Field naming: display and schema names
Channels: Model-driven app, Portal
Exclude: Notifications
```

| Field | What to write | If you leave it empty |
|---|---|---|
| `Prototype` / `Existing design` / `BRD` / `Template` | File names or paths. At least one of the first three | Claude uses the attached files, or asks |
| `Mode` | `Create or extend` · `Review only` | `Create or extend` |
| `Modules` | `all`, or module names | Claude asks |
| `Sections` | `all`, or any of `Data model`, `BPF and business rules`, `Plug-ins and SLA`, `Security matrix` | Claude asks |
| `Field naming` | `display and schema names` · `display names only` | Claude asks |
| `Channels` | `Model-driven app`, `Field Service mobile`, `Custom mobile app`, `Portal` | Taken from the files, or Claude asks |
| `Exclude` | Shared components to leave out, or `none` | `Notifications` |

## What happens

1. **Setup:** Claude works out what each file is for and asks one form of questions.
2. **Analyse:** it reads each file once into a single design model.
3. **Review:** you get counts, an ERD, the logic list, conflicts and open questions. **Claude stops here until you approve.**
4. **Generate:** a Word document, one module at a time. An existing design is saved as the next version; the original is never overwritten.
5. **Check:** lookups, fields, statuses and screens are checked against each other.

## Design rules it follows

- Out-of-the-box first. Every custom table and plug-in needs a reason.
- Real-time processes are C# plug-ins, never classic or real-time workflows.
- Rules that must also apply in portals and custom mobile apps don't rely on form logic.
- Missing information is marked `[TBC]` with a proposed default, never guessed.

The output is a draft: have a solution architect review it before it goes to a client.

## Files

| File | Purpose |
|---|---|
| `commands/design.md` | The `/solution-designer:design` command: guided start or one-message template |
| `skills/solution-designer/SKILL.md` | The workflow Claude follows |
| `skills/solution-designer/specifications.md` | The exact tables for entities, fields, BPF, business rules, plug-ins, SLA and security |

Independent project, not made or endorsed by Microsoft. Dynamics 365, Power Apps and Dataverse are Microsoft products.

## License

[MIT](LICENSE) © 2026 Abdullah Magdy
