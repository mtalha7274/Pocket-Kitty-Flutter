## v1.0.3

- **Community feed** — Improved feed visibility with a **sliver** layout and **floating app bar**; posts can show **location** (topic and place metadata on each card).

- **Create post** — **Pre-fetches signed upload URLs** on the create post screen so media uploads start faster when you publish.

- **Post card** — Two-image layouts use **square** tiles instead of rectangles; **See more** / **See less** expansion is smoother; **thicker dividers** between images in multi-image grids.

## v1.0.2

- **File storage** — User file storage moved from **Supabase** to **Cloudflare** (R2).

- **Chat** — **Compression** is available on the conversation screen to reduce upload size before sending.

- **Cloud Functions** — **`createR2UploadUrl`**, **`deleteR2Object`**, and **`generateR2SignedUrl`** were added. **`createR2UploadUrl`** and **`generateR2SignedUrl`** are deployed and live; **`deleteR2Object`** exists in the codebase but is not part of the live deploy set yet.

- **Countries** — **Search** is supported when picking or filtering by country.

## v1.0.1

- **Community feed & topics** — Share posts in the community feed, create topics (for example “cats being cats”), and attach topics to your posts so others can find them by theme.

- **Feed filters** — Narrow the feed with a **topics** filter and a **location** filter. Use either or both to focus on what you want to see.

- **Chat** — Message other users in the app to follow up on posts or stay in touch.

- **Sign-in** — v1.0.1 supports **Sign in with Apple** and **Sign in with Google** only; no other sign-in options in this release.

- **Verified badges** — **Premium** and **Elite** users display verified badges on their profiles.
