---
status: accepted
---
# 12. MCP server registry

Goal: TBD in step 14
Branch: agent/mcp-servers
Base: agent/audit-viewer

The checklist for each further MCP server is [G16 in the MCP gateway plan](_archive/mcp-gateway.md#g16-checklist-for-each-further-mcp-server).

## Steps

- [ ] **P5A.16** `feat(admin): register MCP servers and their credentials` · sonnet · after G16 approves the first third-party server, P5A.6
  Deferred: not part of W3. Files: `services/admin/src/{mcp,secrets,db}.rs` (new `mcp.rs`), a migration, one route line each in `lib.rs`, `docs/openapi/admin.v1.yaml`, tests; the front gains `rmcp` and the upstream-MCP tool kind (an owner-approved dependency, G16, with its own step).
  Do: when it runs: a table of servers (name, transport, address or command, enabled), an API to create, list, update and delete them, each credential stored as provider keys are and sent only to the front, never returned; each change is an admin action; the G16 checklist in the PR.
  Accept: a credential never appears in any response, log or audit attribute; an unregistered server cannot be called; OpenAPI test passes. Gate: each new server is a separate owner approval.
- [ ] **P8.6g** `feat(admin): add MCP server registry pages` · sonnet · after P5A.16 · not part of W6 · register servers and credentials (write-only fields: a credential is never shown again after saving), enable, disable and remove (removal drops the credential and the server's egress entries), each server's egress status from `GET /egress/status`.
