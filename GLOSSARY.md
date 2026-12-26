# Saldovo Domain

The shared language of Saldovo's local-first personal finance model. The UI is German; code, database, and this glossary are English.

## Accounts

**Account** (UI: *Konto*):
One of the user's own containers for money movements. Every **Account** is either an **Asset Account** or a **Liability Account**.
_Avoid_: Wallet, balance, payee

**IBAN** (UI: *IBAN*):
An optional identifier stored on an **Account**. When present, CSV imports use it to match a statement to the account and to recognise transfers between own accounts.
_Avoid_: Account number, bank details

**Asset Account** (UI: *Vermögenskonto*):
An **Account** the user expects to hold value. Its balance is normally positive and adds to **Net Worth**; a negative balance (overdraft) reduces it.
_Avoid_: Asset, bank account

**Liability Account** (UI: *Verbindlichkeit*):
An **Account** the user expects to owe. Its balance is normally negative and reduces **Net Worth**; an overpayment can make it positive.
_Avoid_: Debt, credit card

**Opening Balance** (UI: *Anfangsbestand*):
The first **Balance Adjustment** of an **Account**, establishing a non-zero starting balance and its effective date. An account created with zero balance has none.
_Avoid_: Initial balance, starting amount

**Balance Reconciliation** (UI: *Saldenabgleich*):
The act of comparing an **Account**'s computed balance with its actual balance and recording the difference as a **Balance Adjustment**.
_Avoid_: Sync, reconcile

**Balance Adjustment** (UI: *Saldenkorrektur*):
A **Transaction** that corrects an **Account** balance without counting as **Income** or **Expense**.
_Avoid_: Correction, write-off

**Account Balance** (UI: *Kontostand*):
The sum of all non-deleted **Transactions** on an **Account** up to the point in time being shown, starting from zero or its **Opening Balance**.
_Avoid_: Saldo, current value

**Credit Balance** (UI: *Guthaben*):
A positive **Account Balance** on a **Liability Account**, typically caused by an overpayment. It increases **Net Worth**.
_Avoid_: Positive debt

## Transactions

**Transaction** (UI: *Buchung*):
A recorded money movement of one of four types: **Expense**, **Income**, **Transfer**, or **Balance Adjustment**.
_Avoid_: Transaktion, entry

**Expense** (UI: *Ausgabe*):
A **Transaction** that reduces an **Account** balance and counts as spending.
_Avoid_: Payment, debit

**Income** (UI: *Einnahme*):
A **Transaction** that increases an **Account** balance and counts as income. A refund is an **Income** in the original **Category**, not a separate type.
_Avoid_: Credit, deposit, refund as a type

**Transfer** (UI: *Umbuchung*):
A **Transaction** that moves money between two **Accounts**. It is neither **Income** nor **Expense**.
_Avoid_: Internal payment, transfer booking

**Source Account** (UI: *Quellkonto*):
The **Account** from which a **Transfer** leaves.

**Target Account** (UI: *Zielkonto*):
The **Account** that receives a **Transfer**.

**Occurred At** (UI: *Buchungszeitpunkt*):
The local date and time at which a **Transaction** happened. It determines the calendar month the **Transaction** belongs to.
_Avoid_: Created at, booking date

**Payee** (UI: *Empfänger / Zahlungspartner*):
The external counterparty of an **Expense** or **Income**; optional. Not an **Account**.
_Avoid_: Merchant, vendor, account

**Title** (UI: *Bezeichnung*):
The mandatory short description of a **Transaction**, stored separately from the optional **Payee** and **Note**.
_Avoid_: Description, subject

**Recurring Rule** (UI: *Wiederkehrende Buchung*):
A rule that automatically creates normal **Transactions** for its scheduled **Occurrences**. Due occurrences are caught up when the app is opened or resumed.
_Avoid_: Subscription, template

**Occurrence** (UI: *Vorkommen*):
One scheduled date of a **Recurring Rule** that yields at most one **Transaction**. A generated or skipped occurrence is never recreated.
_Avoid_: Run, instance

## Imports

**Import Batch** (UI: *Import*):
The record of one CSV import, including source file metadata, mapping snapshot, row counts, its **Import Problem** entries, and the **Transactions** it created. It can be undone as a unit.
_Avoid_: Import job, upload, import file

**Import Problem** (UI: *Problem*):
A row-level finding of an **Import Batch** (error, warning, duplicate, or skipped row) with row reference, reason, and short raw excerpt.
_Avoid_: Error log, validation error (for non-error findings)

**Mapping Template** (UI: *Zuordnung*):
A saved mapping from CSV columns and formats to **Transaction** fields, applied automatically when a later file has the same header layout. It only prefills and never overrides validation.
_Avoid_: Bank preset, parser

## Categories and budgets

**Category** (UI: *Kategorie*):
A flat label used to group **Expenses** and **Income**. A **Category** has no type of its own and may be used for either.
_Avoid_: Expense category, income category, category type

**Budget** (UI: *Budget*):
A standing amount set for a **Category**. It applies from the month it is set until it is changed; consumption is evaluated per calendar month. Changes apply from the current month onward and leave past monthly reports unchanged until the budget is deleted.
_Avoid_: Limit, envelope, monthly budget

**Budget Consumption** (UI: *Budgetverbrauch*):
The net outflow for a **Category** in a calendar month: **Expenses** minus **Income**. It resets each month; **Transfers** and **Balance Adjustments** are excluded.
_Avoid_: Spend, usage, rollover

## Reporting

**Net Worth** (UI: *Nettovermögen*):
The sum of all **Account** balances, with **Liability Accounts** counted as negative.
_Avoid_: Total balance, equity

**Cashflow**:
**Income** minus **Expenses** in a period. **Transfers** and **Balance Adjustments** are excluded.
_Avoid_: Profit, net income

**Savings Rate** (UI: *Sparquote*):
**Cashflow** divided by **Income** in a period, expressed as a percentage. It is only defined when **Income** is greater than zero; otherwise the UI shows "—". On the start page it is a month-to-date snapshot; the **Monthly Report** shows it for a completed month.
_Avoid_: Savings ratio, savings quote, savings percentage

**Wealth Delta** (UI: *Vermögensdelta*):
The change in **Net Worth** over a period.
_Avoid_: Gain, return

**Monthly Report** (UI: *Monatsbericht*):
The report for a completed calendar month. Its screen title shows the selected month.
_Avoid_: Monatsrückblick, monthly review

**Forecast** (UI: *Prognose*):
The projected **Net Worth** 12 months after the selected month, based on the median monthly **Cashflow** of the last up to six completed months (no forecast under three months; three to five months are provisional).
_Avoid_: Prediction, estimate

## Backup and security

**Backup** (UI: *Backup*):
An encrypted snapshot of all Saldovo data except device-bound security settings. Restoring a **Backup** replaces all local data.
_Avoid_: Export file, cloud backup, sync

**Backup Passphrase** (UI: *Backup-Passphrase*):
The user-chosen secret that encrypts and decrypts a **Backup**. The app never stores it and it cannot be recovered.
_Avoid_: Password, device PIN, app lock code

**Restore** (UI: *Wiederherstellen*):
The act of replacing all local Saldovo data with the contents of a **Backup**. Device-bound settings such as the **App Lock** and the last backup time are not replaced.
_Avoid_: Import, merge, sync

**App Lock** (UI: *App-Sperre*):
An optional gate that requires the device's biometric or screen-lock credential before the app can be used. It is not database encryption.
_Avoid_: App password, app PIN, encryption

**Data Reset** (UI: *Alle Daten löschen*):
The act of deleting all local Saldovo data, settings, logs, and cached backups, returning the app to a fresh first-run state.
_Avoid_: Wipe, clear cache, restart
