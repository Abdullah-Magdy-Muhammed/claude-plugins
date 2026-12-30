# Specifications

Exact content for each kind of item. "Each language" means one column per language in the inputs. Omit the schema name column when the user chose display names only.

## Entities

Display name (each language) | Plural name | Schema name | Type (OOB / OOB-Extended / Custom) | Ownership | Primary column and autonumber format | Activities | Attachments | Auditing | Change tracking | BPF enabled | SLA enabled | Channels | Alternate keys | Description | Source

Status model: Status | Status reason (each language) | Allowed next statuses | Who can change it | Enforced by

## Fields

Display name (each language) | Schema name | Data type | Length, precision or range | Choice values | Default | Required level | Read-only | OOB or Custom | Calculated by | Column security | PII | Audited | Screen | Description

- Dataverse data types only. A lookup names its target table.
- Map every prototype input, column and badge to a field, or list it as not stored with a reason.
- For OOB entities, list only the OOB fields used plus the new ones.
- Define shared lists once, as global choices.

## Relationships

ID | Parent | Child | Cardinality | Lookup field | Required | Behaviour (Parental / Referential / Referential, Restrict Delete / Custom) | Cascade for assign, share and delete | OOB or Custom | Meaning

For N:N, state whether it is native or uses an intersect table, and why.

## Business process flows

ID | Name | Primary entity | Other entities | Security roles | Start condition | End condition

- Stages: No. | Name | Entity | Steps | Required steps | Entry condition | Exit condition | Persona | Status reason
- Branches: Condition | Next stage

Define return, rejection and cancellation, and name the plug-in that keeps the stage and status reason aligned. Include a flow diagram.

## Business rules

ID | Name | Entity | Scope (Entity / All Forms / Specific Form) | IF | THEN | ELSE | Error message (each language) | Channels covered | Source

- Always define ELSE, so fields reset when the condition stops applying.
- Supported actions only: set, default or clear a value, show an error, set required, show or hide, lock or unlock, recommend.
- Needs related-record data, complex calculation or an unsupported field type: use a plug-in.

## Plug-ins

ID | Name | Purpose | Entity | Message | Stage (PreValidation / PreOperation / PostOperation) | Mode | Filtering attributes | Pre-image and post-image fields | Execution order | Run-as context | Channels affected

Then for each plug-in:
1. Preconditions.
2. Numbered logic steps in plain language, without code.
3. Entities and fields read, created and updated.
4. Error messages (each language).
5. Recursion prevention and rollback behaviour.
6. Exception handling and tracing.
7. Test scenarios: positive, negative and edge case.

Performance:
- Filtering attributes on every Update step.
- Request only the columns needed, and use images instead of extra retrieves.
- One set-based query instead of queries inside a loop.
- Synchronous only when the user needs the result immediately or the transaction must be blocked.

## SLA

ID | Name | Entity | KPI | Applicable when | Success criteria | Warn after | Fail after | Start-time field | Business hours and holidays | Pause conditions | Resume conditions | Behaviour on reassign or reopen | Warning and breach actions | Component performing each action

Take durations from the inputs only. Mark a missing one [TBC] with a proposed default.

## Security matrix

Per entity: Role | Create | Read | Write | Delete | Append | Append To | Assign | Share

Access levels: None / User / Business Unit / Parent:Child BU / Organization.
