# Firebase Cloud Functions

## Functions

- `notificationWorker`: scheduled job that groups pending Supabase notifications and sends push notifications through FCM.
- `createR2UploadUrl`: callable function that verifies the caller's Supabase session and returns a signed Cloudflare R2 `PUT` URL.
- `deleteR2Object`: callable function that verifies the caller's Supabase session and deletes an object from Cloudflare R2.
- `generateR2SignedUrl`: callable function that verifies the caller's Supabase session and returns a time-limited signed Cloudflare R2 `GET` URL for reading an object. Only the `chat` bucket is supported; community media must use another access path.

## Runtime Config

Dev vs prod is detected only with:

```js
const isDev = process.env.FUNCTIONS_EMULATOR === "true";
```

When `isDev` is `true`, Functions use:

- `SUPABASE_URL_DEV`
- `SUPABASE_SECRET_KEY_DEV`
- `community-dev`
- `chats-dev`

Otherwise Functions use:

- `SUPABASE_URL_PROD`
- `SUPABASE_SECRET_KEY_PROD`
- `community`
- `chats`

## Secret Manager Keys

All values below are Firebase secrets (Secret Manager in production). They are bound to each function that needs them and appear as `process.env` at runtime.

Set them in production with `firebase functions:secrets:set` (see [Set Secrets](#set-secrets)).

- `CLOUDFLARE_ACCESS_KEY_ID`
  Cloudflare R2 S3 access key ID. Get it from Cloudflare Dashboard -> R2 -> API / S3 credentials.
- `CLOUDFLARE_SECRET_ACCESS_KEY`
  Cloudflare R2 S3 secret access key. Get it from the same R2 S3 credentials flow.
- `CLOUDFLARE_S3_API`
  Cloudflare R2 S3-compatible endpoint. Get it from Cloudflare Dashboard -> R2 -> API.
- `CLOUDFLARE_ACCOUNT_API_TOKEN`
  Cloudflare account API token for account-level operations. Get it from Cloudflare Dashboard -> My Profile -> API Tokens. It is bound now for future account-level Cloudflare calls even though current R2 uploads use the S3 API path.
- `SUPABASE_SECRET_KEY_DEV`
  Supabase dev service role key. Get it from Supabase Dashboard -> Project Settings -> API.
- `SUPABASE_SECRET_KEY_PROD`
  Supabase prod service role key. Get it from Supabase Dashboard -> Project Settings -> API.
- `SUPABASE_URL_DEV`
  Supabase dev project URL from Supabase Dashboard -> Project Settings -> API.
- `SUPABASE_URL_PROD`
  Supabase prod project URL from Supabase Dashboard -> Project Settings -> API.

## Local development: `functions/.secret.local`

The Firebase Functions emulator loads `functions/.secret.local` automatically and exposes the same names as environment variables, so local runs match production secret names without touching deployed secrets.

Create the file from the example:

```bash
cp .secret.local.example .secret.local
```

Fill every key. Use dev Supabase URL and service role key together: if `SUPABASE_URL_DEV` and `SUPABASE_SECRET_KEY_DEV` are from different projects, Supabase returns `Invalid API key`.

`functions/.secret.local` is gitignored (see `functions/.gitignore`). Do not commit real values.

## Set Secrets

Run this once for each secret:

```bash
firebase functions:secrets:set KEY_NAME
```

Required keys:

```bash
firebase functions:secrets:set CLOUDFLARE_ACCESS_KEY_ID
firebase functions:secrets:set CLOUDFLARE_SECRET_ACCESS_KEY
firebase functions:secrets:set CLOUDFLARE_S3_API
firebase functions:secrets:set CLOUDFLARE_ACCOUNT_API_TOKEN
firebase functions:secrets:set SUPABASE_SECRET_KEY_DEV
firebase functions:secrets:set SUPABASE_SECRET_KEY_PROD
firebase functions:secrets:set SUPABASE_URL_DEV
firebase functions:secrets:set SUPABASE_URL_PROD
```

## Local Run

1. `cd functions && npm install`
2. Create `functions/.secret.local` from `.secret.local.example` and fill every value.
3. Make sure `SUPABASE_URL_DEV` and `SUPABASE_SECRET_KEY_DEV` belong to the same Supabase project. If they do not match, Supabase returns `Invalid API key`.
4. Start the emulator from the repo root (Functions only):

```bash
firebase emulators:start --only functions
```

Equivalent:

```bash
npm --prefix functions run serve
```

## Deploy

Deploy from the repo root:

```bash
npm --prefix functions run deploy
```

This setup replaces the old `firebase functions:config:set ...` flow. All sensitive configuration comes from Secret Manager in production; `functions/.secret.local` is only for the local emulator.
