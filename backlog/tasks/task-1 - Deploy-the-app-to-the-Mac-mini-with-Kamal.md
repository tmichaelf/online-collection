---
id: TASK-1
title: Deploy the app to the Mac mini with Kamal
status: To Do
assignee: []
created_date: '2026-12-01T00:40:13Z'
labels:
  - deploy
dependencies: []
references:
  - config/deploy.yml
priority: high
ordinal: 1000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Step 4 of the build plan. Kamal 2 deploy to the Mac mini at home: Docker, Postgres as a Kamal accessory, Active Storage files on a persistent volume.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 bin/kamal setup deploys the app to the Mac mini
- [ ] #2 Postgres runs as a Kamal accessory with its data on a persistent volume
- [ ] #3 Uploaded box scans survive a redeploy
<!-- AC:END -->
