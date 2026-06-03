# Fundraiser Backend Specification

## Tables

### fundraisers

- id (uuid, primary key, default gen_random_uuid())
- user_id (uuid, references auth.users)
- pet_name (text, not null)
- description (text, not null)
- goal_amount (numeric, not null)
- raised_amount (numeric, default 0)
- donor_count (int, default 0)
- bank_name (text, not null)
- account_title (text, not null)
- account_number (text, not null)
- status (text, default 'pending') - values: pending, active, completed, rejected
- created_at (timestamptz, default now())
- updated_at (timestamptz, default now())

### fundraiser_images

- id (uuid, primary key)
- fundraiser_id (uuid, references fundraisers)
- image_url (text)
- image_type (text) - values: pet, vet_proof
- created_at (timestamptz, default now())

### donations

- id (uuid, primary key)
- fundraiser_id (uuid, references fundraisers)
- donor_user_id (uuid, references auth.users)
- amount (numeric, not null)
- proof_image_url (text) - screenshot of bank transfer
- status (text, default 'pending') - values: pending, verified, rejected
- created_at (timestamptz, default now())

## Indexes

- `fundraisers(user_id)` - for fetching user's own fundraisers
- `fundraisers(status)` - for filtering active/pending
- `fundraisers(created_at DESC)` - for feed ordering
- `fundraiser_images(fundraiser_id)` - for joining images
- `donations(fundraiser_id)` - for aggregating donations per fundraiser
- `donations(donor_user_id)` - for user donation history

## Functions & Triggers

### update_raised_amount()

Trigger function on `donations` table - fires AFTER INSERT when a donation status is set to `verified`. Increments `fundraisers.raised_amount` by `donations.amount` and increments `fundraisers.donor_count` by 1. Also sets `fundraisers.status` to `completed` if `raised_amount >= goal_amount`.

### set_updated_at()

Trigger on `fundraisers` - fires BEFORE UPDATE, sets `updated_at = now()`.

## RLS Policies

### fundraisers

- SELECT: public (anyone can read active fundraisers)
- INSERT: authenticated users only
- UPDATE: only the owner (user_id = auth.uid()) or admin role
- DELETE: only the owner or admin role

### fundraiser_images

- SELECT: public
- INSERT: authenticated, only if they own the parent fundraiser
- DELETE: only owner or admin

### donations

- SELECT: authenticated (donors can see their own; fundraiser owner can see all for their fundraiser)
- INSERT: authenticated users only
- UPDATE: admin only (for verifying/rejecting proof)

## Storage Buckets

- `fundraiser-pet-images` - public bucket, accepted: jpg/png/webp, max 5MB
- `fundraiser-vet-proof` - private bucket (only owner + admin can read), accepted: jpg/png/pdf, max 10MB
- `donation-proofs` - private bucket, accepted: jpg/png, max 5MB

## Notes for implementation

- Fundraisers should go through admin review before status changes from `pending` to `active`
- Consider adding a `flagged` boolean on fundraisers for community reporting
- When full payments are integrated, the donations table will need a `payment_intent_id` column for Stripe Connect reference
- All monetary values stored in PKR (Pakistani Rupee) as numeric with 2 decimal places
