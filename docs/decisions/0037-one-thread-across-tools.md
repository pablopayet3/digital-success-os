# 0037: One thread across the tools

Status: accepted (28 November 2026). Synthetic data, fictional company. Extends ADR 0032
and ADR 0036.

## Context

A message with two needs becomes a Sales task in the CRM and a Customer Success task in
the CS platform (ADR 0036). Each team answers in its own tool. Without sharing, Sales
cannot see what Customer Success told the customer, and a task completed in the CRM stays
open in the console.

## Options

1. **No sharing.** Each tool holds only its own task.
2. **One shared thread**, read from the operational store, shown on every task of the
   customer; replies copied to the other tool; completions read back from the CRM.
3. **A full two-way sync of every field.** More than a demo needs.

## Decision

Option 2.

- `app/thread.py::account_thread`: the customer's latest conversation with the agent,
  then each reply a person sent and each task completed in the CRM, in order. The console
  shows it on every task, read again each time the page is drawn.
- A reply sent with "Send the reply and close" is added to the customer's other open CRM
  tasks (`crm_sync.add_update`, once only), so Sales sees it in Salesforce.
- Each time the console is drawn for the presenter, open Sales tasks marked completed in
  the CRM are closed in the console too (`crm_sync.completed_in_crm`, resolved by
  `salesforce`). A real connector does this every few minutes.

## Consequences

- The console makes one CRM call per open Sales task with a CRM id when the presenter has
  the live link on. A handful at most in the demo.
- Emails a rep sends from the CRM itself are not read back; only the task's status is.

## Revisit if

The demo should show the rep's own email in the console: then read the CRM's email
activity for the account as well.
