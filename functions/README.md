# Push Notification Worker

Firebase Cloud Function that runs every 5 minutes to send push notifications via FCM.

## Structure

```
functions/
├── index.js                        # Scheduled function entry point
├── src/
│   ├── supabase.js                 # Supabase client (uses firebase functions config)
│   ├── notificationWorker.js       # Core worker: fetch → group → send → update
│   └── handlers/
│       ├── index.js                # Handler registry (type → handler mapping)
│       └── comment.js              # Handles COMMENT & COMMENT_REPLY
```

## Flow

1. Fetch all `PENDING` notifications from Supabase `notifications` table for supported types
2. Group notifications using handler's `groupKey()` (e.g. same recipient + type + post_id = one push)
3. Fetch up to 3 device tokens per recipient from `devices` table (ordered by `last_active_at` desc)
4. Build grouped message via handler's `buildPayload()` (e.g. "Max and 3 others commented on your post")
5. Send via FCM `sendEachForMulticast`, mark as `SENT` (or `CANCELLED` if no device tokens)

## Adding a New Notification Type

1. Create `src/handlers/yourType.js` exporting `groupKey(notification)` and `buildPayload(group)`
2. Register it in `src/handlers/index.js`

## Config

```bash
firebase functions:config:set supabase.url="https://xxx.supabase.co"
firebase functions:config:set supabase.secret="YOUR_SECRET_KEY"
```

## Expected Metadata

Notifications should have `metadata` containing: `actor_name`, `post_id`, `post_title` (optional).

## Tables

- **notifications**: id, created_at, recipient_id, actor_id, type, title, body, metadata, is_read, push_status (PENDING/SENT/CANCELLED), push_sent_at
- **devices**: id, created_at, user_id, token, platform, last_active_at

