---
status: accepted
---
# 01. Search providers and extension manifests
Goal: TBD in step 7
Branch: agent/extension-manifests
Base: agent/plans-sequence

## Steps

## S2: extension foundations

Branch `refactor/extension-foundations`. PR title `refactor(proto): extension foundations: roles, features and manifests`.

- [ ] **E4.2** `feat(proto): search and fetch manifests with egress from manifests` · worker · after E4.1
  Files: the `search` and `fetch` manifests, `services/admin/src/egress_link.rs`, `services/admin/src/constants.rs`.
  Do: `search` and `fetch` are the first manifests; `egress_link.rs` builds egress sources from manifests, removing `CPA_EGRESS_HOSTS` and `SEARXNG_EGRESS_HOSTS` from admin constants. `fetch` keeps `any_public` as the stated exception. Removing a manifest drops its egress and credentials.
  Accept: egress sources come from the manifests; removing a manifest drops its egress; `cargo test` passes.

- [ ] **E4.3** `refactor(model-gateway): take the approval path from the manifest effect` · worker · deep · after E4.1
  Files: `services/model-gateway/src/call.rs`.
  Do: `call.rs` takes the approval path from the manifest's `effect` instead of a hard-coded branch.
  Accept: `cargo test` passes; the approval path matches each manifest's effect.

- [ ] **E2.1** `feat(admin): the setup gaps endpoint with the first arms` · worker · deep · after E3.2, E4.3
  Files: new `services/admin/src/setup.rs`, `services/admin/src/{admin_api,roles}.rs`, `docs/openapi/admin.v1.yaml`.
  Do: `GET /api/admin/v1/setup/gaps` with `Need` arms `FeatureOn`, `Approved`, `Tested`, `ListUsable`, `PrivateOk`, `ContextLimit`, `EgressOk`, `PrivateApproval`, `Credential`, `Permission`, `Restarted`, and functions `provider_needs`, `manifest_needs`, `feature_needs`; each arm added with the feature that first needs it. Fix the unapproved-model gap: a role-list entry pointing at a model no longer approved is skipped silently today (`roles.rs`); make it a shown gap.
  Accept: the endpoint returns the gaps and the unapproved-model gap; `docs/openapi/admin.v1.yaml` matches the route.

- [ ] **E2.2** `refactor(admin): move SETUP_GAPS server-side` · worker · after E2.1
  Files: `services/admin/src/app.js`, `services/admin/src/setup.rs`.
  Do: move the browser `SETUP_GAPS` logic server-side so the gaps come from the endpoint.
  Accept: the admin browser tests pass; the gaps shown match the endpoint.
