# Home Appliance Tracker (iOS)

A native SwiftUI app for keeping track of every appliance in your home, what
maintenance each one needs, when it was last serviced, and what it has cost you.

Everything is stored locally with SwiftData. Nothing leaves the device.

## Requirements

- Xcode 16 or later
- iOS 17.0 or later (iPhone and iPad)

## Getting started

```bash
open HomeApplianceTracker/HomeApplianceTracker.xcodeproj
```

Pick an iPhone simulator and press ⌘R.

Two things to change before running on a physical device:

1. **Signing** — select the `HomeApplianceTracker` target → *Signing &
   Capabilities* → pick your development team.
2. **Bundle identifier** — it ships as `com.example.HomeApplianceTracker`.
   Change it to something you own.

To see the app populated, open **Settings → Load sample data**. It adds a
furnace, dishwasher, washing machine and water heater with realistic schedules
and history.

## What it does

**Overview** — the landing tab. Counts of what is overdue, what is due in your
chosen window, how many appliances you own, and what you have spent on service
this year. Below that: overdue work, upcoming work, warranties about to lapse,
and appliances that have passed the typical service life for their category.

**Appliances** — the full library, grouped by room or by type, searchable
across name, brand, model number, serial number, location and notes. Each
appliance holds a photo, purchase date and price, warranty length, and free
notes (a good home for filter sizes and your installer's phone number).

**Maintenance** — every task across every appliance, bucketed into Overdue /
Today / Next 7 days / Next 30 days / Later / Paused. Swipe right to complete,
left to snooze a week or delete.

**Settings** — reminder notifications and the hour they fire, how far ahead
"due soon" reaches, currency, JSON backup and CSV service-history export, and
a full data reset.

### Maintenance scheduling

A task is an interval (`every 3 months`) plus a next-due date. Completing a
task does three things: stamps the completion date, rolls the next due date
forward one interval from the day the work was actually done, and writes a
service-history entry so the cost and notes are kept.

Tasks can be paused when an appliance is out of service, and snoozed a week at
a time without recording that any work happened.

### Suggested schedules

Adding an appliance offers a tick-list of maintenance jobs typical for that
category — HVAC filters every three months, water-heater flush annually, dryer
vent clearing annually, and so on. The recommended ones are pre-ticked. See
`Models/MaintenanceTemplate.swift` for the full library; it is a plain Swift
array and easy to extend.

### Reminders

Local notifications, off until you enable them in Settings. Each task sets its
own lead time (default three days before due). The scheduler rebuilds the
pending set on launch and whenever the app backgrounds, sorts by fire date, and
caps at 60 requests to stay inside the iOS per-app limit.

## Project layout

```
HomeApplianceTracker/
├── App/            App entry point, tab shell, preview container
├── Models/         SwiftData models, category and recurrence enums,
│                   the maintenance template library, sample data
├── Services/       Due-date maths, notification scheduling, export,
│                   UserDefaults-backed settings
├── Views/
│   ├── Appliances/ List, detail, add/edit form
│   ├── Components/ Icon, row, badge and stat-card building blocks
│   ├── Dashboard/  Overview tab
│   ├── Maintenance/All-tasks list, task editor, completion sheet
│   ├── Service/    Service-record editor
│   └── Settings/   Settings tab
└── Resources/      Asset catalog
```

The Xcode project uses a file-system synchronized group, so adding a `.swift`
file anywhere under `HomeApplianceTracker/` picks it up automatically — no
project-file edit needed.

## Data model

| Model | Holds | Relationships |
| --- | --- | --- |
| `Appliance` | Identity, location, purchase, warranty, photo, notes | cascades to tasks and service records |
| `MaintenanceTask` | Title, interval, next due, last completed, reminder lead, part number | belongs to an appliance |
| `ServiceRecord` | Date, kind, summary, cost, provider, notes | belongs to an appliance |

Service records store the originating task's title as plain text rather than a
relationship, so deleting a recurring task never erases the history of work
already done.

## Known gaps

- No iCloud sync — the store is device-local by design.
- Export is one-way; there is no JSON import yet.
- No automated test target.
