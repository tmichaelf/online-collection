---
id: TASK-2
title: Back up the database and box scans every night
status: To Do
assignee: []
created_date: '2026-12-01T00:40:13Z'
labels:
  - deploy
dependencies:
  - TASK-1
priority: medium
ordinal: 2000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Nightly pg_dump of the production database plus a copy of the Active Storage files, since the scans are the archival masters.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 A pg_dump runs every night and old dumps are pruned
- [ ] #2 Active Storage files are copied to a second disk or offsite
- [ ] #3 A restore has been tested once
<!-- AC:END -->
