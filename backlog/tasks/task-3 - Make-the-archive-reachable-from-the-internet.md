---
id: TASK-3
title: Make the archive reachable from the internet
status: Done
assignee: []
created_date: '2026-12-01T00:40:14Z'
updated_date: '2026-12-01T18:06:08Z'
labels:
  - deploy
dependencies:
  - TASK-1
priority: medium
ordinal: 3000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Expose the Mac mini through Cloudflare Tunnel or Tailscale Funnel. The Cloudflare Tunnel free plan caps request bodies at 100 MB, but box scans can be up to 500 MB, so large uploads need a plan (upload on the local network, or use Tailscale).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The public archive loads from outside the home network over HTTPS
- [x] #2 Large scan uploads still work, or there is a documented way around the size cap
<!-- AC:END -->
