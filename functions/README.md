# Firebase Cloud Functions

## Functions

- `notificationWorker`: scheduled job that groups pending Supabase notifications and sends push notifications through FCM.
- `createR2UploadUrl`: callable function that verifies the caller's Supabase session and returns a signed Cloudflare R2 `PUT` URL.
- `deleteR2Object`: callable function that verifies the caller's Supabase session and deletes an object from Cloudflare R2.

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

Set these with Firebase Secret Manager:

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

For the local emulator, put the same secret names and values in `functions/.env.local` so you can run with dev credentials without changing deployed secrets.

## `functions/.env.local`

Create `functions/.env.local` (gitignored via `*.local` in `firebase.json`). It holds non-secret URLs and local values for the keys above.

- `SUPABASE_URL_DEV`
  Supabase dev project URL from Supabase Dashboard -> Project Settings -> API.
- `SUPABASE_URL_PROD`
  Supabase prod project URL from Supabase Dashboard -> Project Settings -> API.
- `CLOUDFLARE_ACCESS_KEY_ID`
- `CLOUDFLARE_SECRET_ACCESS_KEY`
- `CLOUDFLARE_S3_API`
- `CLOUDFLARE_ACCOUNT_API_TOKEN`
- `SUPABASE_SECRET_KEY_DEV`
- `SUPABASE_SECRET_KEY_PROD`

You can start from the checked-in URL template:

```bash
cp .env.example .env.local
```

Then add the remaining keys (same names as in Secret Manager).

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
```

## Local Run

1. `cd functions && npm install`
2. Create `functions/.env.local` from `.env.example`, add the Secret Manager keys listed above, and fill every value.
3. Make sure `SUPABASE_URL_DEV` and `SUPABASE_SECRET_KEY_DEV` belong to the same Supabase project. If they do not match, Supabase returns `Invalid API key`.
4. If you prefer not to use `.env.local`, make sure the emulator can access the same Secret Manager keys through Firebase credentials.
5. Start the emulator from the repo root:

```bash
npm --prefix functions run serve
```

## Deploy

Deploy from the repo root:

```bash
npm --prefix functions run deploy
```

This setup replaces the old `firebase functions:config:set ...` flow. All secrets come from Secret Manager in production; `functions/.env.local` is only for local emulator configuration.
