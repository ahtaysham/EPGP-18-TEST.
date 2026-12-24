# Connect EPGP — isolated data foundation

This folder contains the first PostgreSQL schema migration for the cross-cohort Connect EPGP modules.

## Scope

The migration creates the following private data domains:

- Member profiles and verification state
- Events and event registrations
- Mentorship offers and requests
- Job, referral, project and consulting opportunities
- Community groups and memberships
- Direct/group conversations and messages
- Member reports, notifications and audit events

## Security posture

- Row-level security is enabled on every table.
- No client-facing RLS policies or grants are created in this migration. Access is therefore intentionally default-deny until the actual Neon Auth token claims and backend execution model are verified.
- Private contact details are not included in this first schema.
- Verification status defaults to `pending`; a signup must never self-assign `verified`.
- Opportunity posts default to `pending_review`; they are not public until moderated.
- Event posts default to `draft`.
- Do not put a Neon owner/API key or database connection string in browser code.

## Deployment gate

Apply `migrations/0001_connect_epgp_core.sql` only to a dedicated EPGP Network staging Neon project/branch. Do not apply it to the existing EPGP-18 Planner Supabase project or its production database.

Before enabling any Connect EPGP write workflow:

1. Confirm the staging Neon project and branch are separate from Planner production.
2. Verify the exact Neon Auth JWT/session claims used by the deployed project.
3. Design and test least-privilege RLS policies for verified members, profile owners, event hosts and moderators.
4. Add server-side handlers for moderation, messaging, notifications and audit logging.
5. Run tests proving one member cannot read another member's private data or access another conversation.
6. Add migration rollback and backup/restore procedures.

This is a schema foundation, not a deployed backend. No database was modified by committing this file.
