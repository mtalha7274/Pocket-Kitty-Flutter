# Video Feature Reference

This document describes the video feature exactly as it is currently implemented in this codebase.

## Source Files

- Actual feed/post card implementation: `lib/widgets/community_feed_widgets/post_card.dart`
- Actual comment card implementation: `lib/widgets/community_feed_widgets/comment_card.dart`
- Actual post detail implementation: `lib/views/community/post_detail_screen.dart`
- Actual create post implementation: `lib/views/community/create_post_screen.dart`
- Fullscreen player: `lib/views/feed/video_viewer_screen.dart`
- Feed state: `lib/viewmodels/community_feed_view_model.dart`
- Detail state: `lib/viewmodels/post_detail_view_model.dart`
- Comment state: `lib/viewmodels/comments_view_model.dart`
- Feed autoplay coordinator: `lib/viewmodels/feed_video_controller.dart`
- Shared video controller cache/reuse layer: `lib/core/utils/community_video_controller_cache.dart`
- Video compression / thumbnail generation: `lib/views/mixins/image_editor.dart`
- Video picker: `lib/views/mixins/image_picker.dart`
- Post repository: `lib/data/repositories/remote/posts/post_repository.dart`
- Media and post models: `lib/models/post_models.dart`
- Constants: `lib/core/constants/app_constants.dart`

## 1. OVERVIEW

### Feature Scope

- ✅ Implemented: Posts support mixed media arrays containing both images and videos.
- ✅ Implemented: The maximum media count per post is `4`, enforced by `AppConstants.maxPostMediaCount`.
- ✅ Implemented: Feed posts can display videos.
- ✅ Implemented: Post detail can display videos.
- ✅ Implemented: Comments can render video media if it already exists in comment data.
- ✅ Implemented: Fullscreen playback is provided by `VideoViewerScreen`.

### Where Videos Appear

- Feed grid:
  - Inline autoplay/live playback is used for the first video item in a post.
  - Other videos in the same post render as thumbnails with a play icon.
- Post detail:
  - All video items render inline with `VideoPlayer` when their controllers are available.
- Comments:
  - The first comment media item is rendered.
  - If that item is a video, it renders as a thumbnail with a play icon.
- Viewer:
  - Any opened video is shown fullscreen in `VideoViewerScreen`.

### Duration Constraint

- ✅ Implemented: Video duration limit is `31000` ms (`AppConstants.maxVideoDurationMs`).
- ✅ Implemented: Duration is checked in two places:
  - `CreatePostScreen._handleVideoSelected(...)` via `getVideoDurationMs(...)`
  - `ImageEditorMixin.prepareVideoForPost(...)` via `VVideoCompressor.getVideoInfo(...)`
- ✅ Implemented: If duration exceeds the limit, the create flow rejects the video.
- ✅ Implemented: The user-facing toast/message key is `ViewConstants.videoTooLong`.
- ⚠️ Partial: The hard limit in code is 31,000 ms, while the translated message text says "30 seconds or shorter."

### Mixed Image/Video Posts

- ✅ Implemented: `Post.mediaUrls` is a single ordered list of `PostMedia`.
- ✅ Implemented: Each `PostMedia` item carries its own `type`.
- ✅ Implemented: Feed and detail rendering respect the original media order.
- ✅ Implemented: The "first video" for autoplay is the first media item whose `type == video`, not necessarily media index `0`.

## 2. VIDEO COMPRESSION & UPLOAD

### Compression Package

- ✅ Implemented: Video preparation uses `v_video_compressor` inside `ImageEditorMixin`.
- ✅ Implemented: Image compression remains separate and uses `flutter_image_compress`.

### Compression Flow

- ✅ Implemented: Duration and video metadata are read with `VVideoCompressor.getVideoInfo(...)`.
- ✅ Implemented: Videos smaller than `15 MB` are not compressed.
- ✅ Implemented: Small videos return the original file path as the upload source.
- ✅ Implemented: Larger videos are compressed to a temporary `.mp4` output path.

```dart
final result = await compressor.compressVideo(
  videoPath,
  VVideoCompressionConfig(
    quality: VVideoCompressQuality.medium,
    outputPath: outputPath,
    advanced: const VVideoAdvancedConfig(
      autoCorrectOrientation: true,
      frameRate: 30.0,
      audioBitrate: 128000,
    ),
  ),
  onProgress: (progress) {
    printLog(
      '[ImageEditorMixin] Video compression progress: ${(progress * 100).toStringAsFixed(1)}%',
    );
  },
);
```

### Validation and Rejection

- ✅ Implemented: Create flow rejects long videos before compression starts in `CreatePostScreen._handleVideoSelected(...)`.
- ✅ Implemented: `prepareVideoForPost(...)` validates duration again and throws `CustomException` if the limit is exceeded.
- ✅ Implemented: `CreatePostScreen` catches that exception and shows a toast.

### Thumbnail Generation

- ✅ Implemented: Thumbnail generation uses `VVideoCompressor.getVideoThumbnail(...)`.
- ✅ Implemented: Thumbnail settings:
  - `timeMs: 0`
  - `maxWidth: 1280`
  - `maxHeight: 720`
  - `format: jpeg`
  - `quality: 85`
- ✅ Implemented: The generated thumbnail is copied into a stable temporary file.
- ✅ Implemented: A separate preview thumbnail path is also supported by `prepareVideoPreviewThumbnail(...)`.

### Dimensions

- ✅ Implemented: `prepareVideoForPost(...)` stores `width` and `height`.
- ✅ Implemented: Width/height come from:
  - compressed video info if available
  - otherwise original `getVideoInfo(...)` values

### Upload Flow

- ✅ Implemented: `CreatePostScreen` does not directly upload media.
- ✅ Implemented: On submit, `CreatePostScreen` returns:
  - an optimistic `Post`
  - `List<PostMediaUpload>`
  - title/content/topic/location data
- ✅ Implemented: `CommunityFeedScreen` receives that payload and calls `CommunityFeedViewModel.uploadPostInBackground(...)`.
- ✅ Implemented: `CommunityFeedViewModel.uploadPostInBackground(...)`:
  - inserts the optimistic post into the feed
  - creates the post record first with `mediaUrls: null`
  - uploads media afterwards
  - updates `media_urls` on the post row
  - re-fetches the final post from the feed view when possible
- ✅ Implemented: `PostRepository.uploadPostMedia(...)` uploads each media item sequentially.
- ✅ Implemented: For video items, the repository uploads:
  - the compressed video file
  - the thumbnail file as a separate storage object
- ✅ Implemented: The returned stored media data includes:
  - `url`
  - `width`
  - `height`
  - `type`
  - `thumbnailUrl` for videos
  - `thumbnailWidth` for videos
  - `thumbnailHeight` for videos

### Media Model Storage

- ✅ Implemented: `PostMedia` distinguishes media type with `type`.
- ✅ Implemented: Video items use:
  - `type: AppConstants.mediaTypeVideo`
  - `thumbnailUrl != null` when a thumbnail exists
  - `thumbnailWidth` / `thumbnailHeight` when thumbnail dimensions are known
- ✅ Implemented: Image items default to `type: AppConstants.mediaTypeImage`.

## 3. VIDEO CONTROLLER INITIALIZATION & LIFECYCLE

### Where Controllers Are Created

- Feed:
  - ✅ Implemented: Controllers are created through `CommunityVideoControllerCache.acquireConfigured(...)` in `PostCard`.
- Post detail:
  - ✅ Implemented: Controllers are created or retained through `CommunityVideoControllerCache` in `PostDetailScreen`.
- Comments:
  - ✅ Implemented: Controllers are created on demand in `CommentCard._openVideoViewer(...)`.
- Viewer:
  - ✅ Implemented: `VideoViewerScreen` receives a controller from the caller.
  - ⚠️ Not Implemented: `VideoViewerScreen` does not create or initialize controllers itself.

### Initialization Strategy

- Feed:
  - ✅ Implemented: The first video in a post is initialized eagerly when the `PostCard` mounts/updates.
  - ✅ Implemented: Remaining videos in the same post are preloaded in the background after the first video controller is ready.
- Post detail:
  - ✅ Implemented: All video items are initialized eagerly.
  - ✅ Implemented: Already-ready cached controllers are retained synchronously before async initialization of missing controllers.
  - ✅ Implemented: Missing-controller loads are de-duplicated per media index through `_videoControllerLoadFutures`.
- Comments:
  - ✅ Implemented: Controllers are initialized lazily on tap.

### Storage Structure

- Feed `PostCard`:
  - ✅ Implemented: `_feedVideoControllers` is a `Map<int, VideoPlayerController>` keyed by media index.
  - ✅ Implemented: `_feedVideoControllerPaths` stores storage paths keyed by media index.
  - ✅ Implemented: `_feedVideoLoadFutures` de-duplicates concurrent loads per media index.
- Post detail:
  - ✅ Implemented: `_videoControllers` is a `Map<int, VideoPlayerController>` keyed by media index.
  - ✅ Implemented: `_videoControllerPaths` stores release paths keyed by media index.
  - ✅ Implemented: `_videoControllerLoadFutures` stores in-flight loads keyed by media index.
- Cache layer:
  - ✅ Implemented: `CommunityVideoControllerCache` stores controllers by `bucket::storagePath`.
  - ✅ Implemented: The cache also stores one shared `initializationFuture` per controller.

### Ownership and Disposal

- Feed card:
  - ✅ Implemented: `PostCard` owns the feed controllers it has retained from the cache.
  - ✅ Implemented: `PostCard.dispose()` releases all retained paths through `releaseAll(...)`.
- Feed autoplay coordinator:
  - ✅ Implemented: `FeedVideoController` can `play()` / `pause()` controllers.
  - ✅ Implemented: `FeedVideoController` also stores per-post mute state for autoplay videos.
  - ⚠️ Not Implemented: `FeedVideoController` never disposes controllers.
- Post detail:
  - ✅ Implemented: `PostDetailScreen` owns the controller references it retained/acquired.
  - ✅ Implemented: `dispose()` releases all retained controller paths.
- Comments:
  - ✅ Implemented: `CommentCard` acquires one controller for the duration of the viewer session and releases it in `finally`.
- Viewer:
  - ✅ Implemented: `VideoViewerScreen` disposes the controller only when `ownsController == true`.
  - ✅ Implemented: When `ownsController == false`, disposal is left to the caller/cache owner.

### Reuse vs Recreation

- Feed to viewer:
  - ✅ Implemented: Feed videos are passed to the viewer using already prepared or still-initializing shared controllers.
- Post detail to viewer:
  - ✅ Implemented: Detail passes the already prepared or still-initializing shared controller instance.
- Comment to viewer:
  - ✅ Implemented: Comment flow initializes a controller before navigation, then passes that same controller into the viewer.

## 4. AUTOPLAY BEHAVIOR

### Feed Autoplay

- ✅ Implemented: Feed autoplay applies only to the first video item found in a post's media array.
- ✅ Implemented: Feed autoplay is enabled only when the post card is visible enough in the viewport.
- ✅ Implemented: Visibility threshold is `0.7` via `AppConstants.videoAutoplayVisibilityThreshold`.
- ✅ Implemented: Feed autoplay is muted.
- ✅ Implemented: Feed autoplay loops.
- ✅ Implemented: Feed autoplay is coordinated globally by `FeedVideoController`.

### Detail Autoplay

- ✅ Implemented: Post detail also identifies the first video item in the post.
- ✅ Implemented: After detail controllers are initialized, the first video is played automatically.
- ✅ Implemented: The first detail video is also played as soon as its own controller becomes ready; it does not wait for every other detail video to finish loading first.
- ✅ Implemented: The detail autoplay video is looped.
- ✅ Implemented: The detail autoplay video starts muted by default because `_isAutoplayVideoMuted` is initialized to `true`.

### Mute Handling

- Feed:
  - ✅ Implemented: Feed autoplay starts muted.
  - ✅ Implemented: The autoplaying feed video shows an inline mute/unmute button.
  - ✅ Implemented: Feed mute state is preserved through the autoplay coordinator when autoplay pauses and resumes.
- Post detail:
  - ✅ Implemented: The first autoplaying video shows a mute/unmute button inline.
  - ✅ Implemented: Tapping that button toggles volume between `0` and `1`.
- Viewer:
  - ⚠️ Not Implemented: `VideoViewerScreen` has no mute/unmute control.

### Navigation to Viewer and Return

- Feed autoplay video:
  - ✅ Implemented: `PostCard` calls `FeedVideoController.pauseAll()` before opening the viewer.
  - ✅ Implemented: `PostCard` calls `resumeEvaluation()` after returning from the viewer.
- Any feed route transition:
  - ✅ Implemented: `CommunityFeedScreen.deactivate()` also pauses feed autoplay.
  - ✅ Implemented: `CommunityFeedScreen.activate()` resumes evaluation.
- Detail videos:
  - ✅ Implemented: `PostDetailScreen` pauses the tapped controller before opening the viewer.
  - ⚠️ Not Implemented: There is no explicit "resume detail autoplay on pop" method. Playback resumes only through existing controller state and screen logic.

### Multiple Videos in One Post

- ✅ Implemented: Only the first video item in the post is eligible for autoplay.
- ✅ Implemented: Remaining videos are preloaded in feed but do not autoplay inline.
- ✅ Implemented: Remaining videos open fullscreen when tapped.

## 5. FEED VIDEO MANAGEMENT

### Feed Rendering

- ✅ Implemented: Feed uses the existing mixed-media grid layout.
- ✅ Implemented: Single-media posts clamp media height between `30%` and `70%` of screen height.
- ✅ Implemented: Within those single-media bounds, single images use contained rendering while single videos keep the same cropped/cover behavior as multi-media videos.
- ✅ Implemented: If the media item is the post's first video, the feed renders a live `VideoPlayer`.
- ✅ Implemented: Other feed videos render as thumbnail tiles with a play icon.
- ✅ Implemented: Feed images keep hero navigation into the image viewer.
- ✅ Implemented: The autoplaying feed video shows the same inline mute/unmute button style used in detail view.

### Feed Controller Initialization

- ✅ Implemented: Feed controllers are initialized in `PostCard`, not in the feed screen.
- ✅ Implemented: The first video controller is initialized eagerly.
- ✅ Implemented: Remaining video controllers are background-preloaded after the first controller succeeds.
- ✅ Implemented: Preloading happens even before the post becomes autoplay-eligible, as long as the `PostCard` widget is mounted.

### Cover and Loading Views

- First feed video inline:
  - ✅ Implemented: If `thumbnailUrl` exists, the inline tile uses that thumbnail as the loading/background cover.
  - ✅ Implemented: If no thumbnail exists, the tile falls back to a black placeholder with `Icons.play_circle_outline`.
  - ✅ Implemented: Once the controller initializes, the `VideoPlayer` swaps in through `ValueListenableBuilder` without an explicit fade.
  - ✅ Implemented: Tapping while the controller is still initializing opens `VideoViewerScreen` immediately using the in-flight controller.
- Non-inline feed videos:
  - ✅ Implemented: If `thumbnailUrl` exists, the feed tile uses the thumbnail as the cover image.
  - ✅ Implemented: A centered play icon is always drawn on top of the thumbnail.
  - ✅ Implemented: If the user taps while that non-inline video is still loading, the tile shows an additional dark overlay with `CircularProgressIndicator`.

### Controller Count While Scrolling

- ⚠️ Partial: There is no fixed controller budget.
- ✅ Implemented: Each mounted `PostCard` with video can hold one controller per video item in that post.
- ✅ Implemented: `PostDetailScreen` can hold controllers for every video in the open post.
- ✅ Implemented: `CommentCard` can hold one on-demand controller temporarily while the viewer is active.

### Off-Screen Behavior

- ✅ Implemented: Feed autoplay pauses when a post is no longer sufficiently visible.
- ⚠️ Partial: Controllers are not immediately destroyed when a post scrolls out of view.
- ✅ Implemented: Controllers are released when the owning widget is disposed or when the media signature changes.

### Pooling / Recycling

- ✅ Implemented: `CommunityVideoControllerCache` acts as a controller reuse layer.
- ✅ Implemented: Reuse is keyed by `bucket::storagePath`.
- ✅ Implemented: Initialization is shared through `initializationFuture`.
- ⚠️ Not Implemented: There is no LRU eviction, memory cap, or max active video-controller count in the cache itself.

## 6. SCROLL BEHAVIOR & PAUSE/PLAY MANAGEMENT

### Visibility Detection

- ✅ Implemented: Feed scroll visibility is detected with `VisibilityDetector`.
- ✅ Implemented: The detector wraps the entire feed post card, not just the video tile.
- ✅ Implemented: `onVisibilityChanged` reports `visibleFraction` to `FeedVideoController`.

### Automatic Pause / Resume

- ✅ Implemented: If visible fraction drops below `0.7`, the feed coordinator pauses the current autoplay controller.
- ✅ Implemented: If a post becomes visible again at or above `0.7`, the coordinator may resume that post's autoplay.
- ✅ Implemented: The feed screen also pauses autoplay when:
  - the app becomes paused/inactive
  - the feed screen deactivates because another route is pushed
- ✅ Implemented: The feed screen resumes autoplay evaluation when:
  - app lifecycle returns to `resumed`
  - the feed screen `activate()` fires

### Multiple Posts / One-Video-At-A-Time Rule

- ✅ Implemented: Only one feed autoplay video is allowed to play at a time.
- ✅ Implemented: `FeedVideoController` keeps:
  - `_controllers` keyed by `postId`
  - `_visibilityMap`
  - `_registrationOrder`
- ✅ Implemented: Visible candidates are filtered by threshold.
- ✅ Implemented: The winner is `visibleCandidates.first`, where candidate order comes from `_registrationOrder`.
- ⚠️ Partial: The "topmost" decision is implemented as earliest registration order, not an explicit on-screen y-position sort.
- ✅ Implemented: Non-winning autoplay controllers are paused.
- ✅ Implemented: Non-autoplay videos in the same post are not managed by `FeedVideoController`.

## 7. POST DETAIL SCREEN VIDEO HANDLING

### Controller Initialization

- ✅ Implemented: `PostDetailScreen` attempts to initialize every video item in the post.
- ✅ Implemented: Initialization is kicked off eagerly for every video item, with in-flight loads de-duplicated by `_videoControllerLoadFutures`.
- ✅ Implemented: If `initialPost` is provided and some controllers are already hot in the shared cache, `_primeReadyVideoControllers(...)` attaches them synchronously before async initialization starts.

### Storage

- ✅ Implemented: Controllers are stored in `_videoControllers`, keyed by media index.
- ✅ Implemented: Corresponding storage paths are stored in `_videoControllerPaths`.
- ✅ Implemented: In-flight loads are tracked in `_videoControllerLoadFutures`, keyed by media index.
- ✅ Implemented: `_videoControllersSignature` is used to avoid redundant re-initialization.

### Inline Rendering

- ✅ Implemented: Detail reuses `PostCard` with `isDetailView: true`.
- ✅ Implemented: In detail mode, every video media item uses `_buildInlineVideo(...)`.
- ✅ Implemented: `_buildInlineVideo(...)` renders:
  - a thumbnail-backed play-icon cover while not initialized when `thumbnailUrl` exists
  - a black play-icon placeholder when no thumbnail is available
  - a `VideoPlayer` inside `FittedBox` when initialized
  - a centered play icon overlay when initialized but paused

### Loading State

- ✅ Implemented: Before initialization, inline detail video uses the thumbnail as a cover when `thumbnailUrl` exists.
- ✅ Implemented: If no thumbnail exists, the loading state falls back to a black placeholder with `Icons.play_circle_outline`.
- ⚠️ Not Implemented: There is no dedicated buffering indicator after initialization.

### Inline Controls

- ✅ Implemented: Inline detail playback does not show transport controls.
- ✅ Implemented: Tapping a detail video opens `VideoViewerScreen`.
- ✅ Implemented: Tapping a detail video while its controller is still initializing still opens `VideoViewerScreen` immediately.
- ✅ Implemented: The first autoplaying detail video shows an inline mute/unmute button.
- ⚠️ Partial: The centered play icon can appear when inline playback is paused, but tapping the tile still opens the viewer rather than toggling inline playback.

### First Video Autoplay

- ✅ Implemented: After detail initialization finishes, the first video controller is played if it exists and is initialized.
- ✅ Implemented: Cached/first-ready detail controllers can start the first autoplay video before the rest of the post's video controllers finish loading.
- ✅ Implemented: The first detail video is looped.
- ✅ Implemented: The first detail video starts muted unless the user toggles mute.

## 8. VIDEO VIEWER SCREEN

### Controller Input

- ✅ Implemented: `VideoViewerScreen` requires a `VideoPlayerController`.
- ✅ Implemented: `VideoViewerScreen` also requires `ownsController`.
- ✅ Implemented: `VideoViewerScreen` accepts an optional `thumbnailUrl` for its pre-initialization loading cover.
- ✅ Implemented: `VideoViewerScreen` also accepts optional `thumbnailWidth` / `thumbnailHeight` so the loading cover can use the thumbnail's aspect ratio.
- ⚠️ Not Implemented: The viewer does not create a controller from a URL.
- ⚠️ Not Implemented: The viewer does not call `initialize()` internally.

### Controller Reuse

- ✅ Implemented: Feed and detail can navigate with an already-ready or still-initializing shared controller.
- ✅ Implemented: Comment callers still initialize/acquire the controller before navigation.
- ✅ Implemented: The viewer reuses that controller directly.

### Playback Controls

- ✅ Implemented: A centered play/pause icon is shown with `AnimatedSwitcher`.
- ✅ Implemented: Animation is a fade + scale transition.
- ✅ Implemented: Tapping the video area behaves as follows:
  - if the video is playing and controls are hidden, it reveals controls
  - otherwise it toggles play/pause
- ✅ Implemented: `_handleControllerChanged()` auto-starts playback the first time the passed controller reports `isInitialized`.

### Progress Bar and Seeking

- ✅ Implemented: A bottom `Slider` shows progress.
- ✅ Implemented: Current time and total duration text are shown above the slider.
- ✅ Implemented: Dragging the slider updates `_dragValueMs`.
- ✅ Implemented: Actual seek occurs on `onChangeEnd` using `controller.seekTo(...)`.
- ⚠️ Partial: There is no separate custom tap-to-seek implementation beyond the standard Flutter `Slider` behavior.

### Progress Update Mechanism

- ✅ Implemented: A `Timer.periodic` runs every `50 ms` while the video is playing.
- ✅ Implemented: The timer is stopped when playback stops or the user is dragging.
- ✅ Implemented: If playback is restarted near the end, `_playVideo(...)` seeks back to `Duration.zero`.

### Controls Visibility

- ✅ Implemented: Controls are hidden while playing by default.
- ✅ Implemented: Controls are visible when:
  - playback is paused
  - `_controlsVisible == true`
  - the controller is not initialized
- ✅ Implemented: When playback reaches the end, controls are shown automatically if they were hidden.

### Pop / Disposal

- ✅ Implemented: When the viewer is popped:
  - controller is disposed only if `ownsController == true`
  - otherwise the controller remains owned by the caller/cache

### Loading State

- ✅ Implemented: If the controller is not initialized and `thumbnailUrl` exists, the viewer shows the thumbnail as the loading cover.
- ✅ Implemented: If thumbnail dimensions are available, the loading cover is wrapped in the thumbnail's own aspect ratio for more accurate sizing.
- ✅ Implemented: If the controller is not initialized and no thumbnail exists, the viewer falls back to a black background.
- ✅ Implemented: A centered `CircularProgressIndicator` is shown while the viewer is waiting for initialization.
- ⚠️ Partial: No buffering-specific UI exists in the viewer after initialization.

## 9. COMMENT VIDEOS

### Rendering

- ✅ Implemented: `CommentCard` can render a video if the first comment media item is a video.
- ✅ Implemented: The comment video tile uses:
  - `thumbnailUrl` when available
  - a black play-icon placeholder when no thumbnail is available
  - a play icon overlay on top of the thumbnail

### Controller Management

- ✅ Implemented: Comment video controllers are initialized on demand.
- ✅ Implemented: `CommentCard` acquires the controller through `CommunityVideoControllerCache.acquireConfigured(...)`.
- ✅ Implemented: The comment flow passes `ownsController: false` to the viewer.
- ✅ Implemented: `CommentCard` releases the retained controller after the viewer closes.

### Loading State

- ✅ Implemented: Before navigation, `CommentCard` shows a blocking modal dialog.
- ✅ Implemented: That dialog is a black full-screen `Material` with a centered play icon.
- ⚠️ Not Implemented: There is no thumbnail-local loading indicator for comments; loading uses a full-screen dialog.

### Opening the Viewer

- ✅ Implemented: The controller is acquired before `VideoViewerScreen` is pushed.
- ✅ Implemented: Navigation only happens after controller acquisition completes.

### Comment Creation

- ⚠️ Not Implemented: Comment creation UI only supports image attachments.
- ⚠️ Not Implemented: There is no comment video picker or comment video upload flow in `PostDetailScreen` / `CommentsViewModel`.
- ⚠️ Partial: Comment video playback exists for comment data that already contains video media.

## 10. LOADING & PLACEHOLDER STATES

### Feed Grid

- First autoplay video tile:
  - ✅ Implemented: Thumbnail cover with centered play icon until the controller is ready when `thumbnailUrl` exists.
  - ✅ Implemented: Black placeholder with centered play icon is used only when no thumbnail exists.
  - ✅ Implemented: Tapping while the controller is still initializing opens the fullscreen viewer immediately.
- Non-autoplay video tile:
  - ✅ Implemented: Thumbnail image if `thumbnailUrl` exists.
  - ✅ Implemented: Play icon overlay on top.
  - ✅ Implemented: If tapped before preloading finishes, a dark overlay with `CircularProgressIndicator` appears on that tile.

### Post Detail Screen

- ✅ Implemented: Inline video tiles use a thumbnail-backed play-icon cover when `thumbnailUrl` exists.
- ✅ Implemented: Inline video tiles fall back to a black play-icon placeholder only when no thumbnail exists.
- ✅ Implemented: If `initialPost` exists while the rest of the detail screen is still loading, the first list item can already render the post card.
- ⚠️ Partial: If a needed controller is still loading and no thumbnail exists, the detail screen can still show a black placeholder until async acquisition completes.

### Video Viewer Screen

- ✅ Implemented: Thumbnail cover with centered spinner while not initialized when `thumbnailUrl` exists.
- ✅ Implemented: When thumbnail dimensions are available, the loading UI uses the thumbnail aspect ratio instead of stretching arbitrarily.
- ✅ Implemented: Black background with centered spinner while not initialized when no thumbnail exists.
- ⚠️ Partial: No spinner/shimmer/buffering UI exists after initialization.

### Comment Card

- ✅ Implemented: Comment video thumbnail uses:
  - local thumbnail file when `comment.isUploading == true`
  - `SupabaseImage` when uploaded
  - black placeholder with play icon if thumbnail is missing
- ✅ Implemented: Tapping shows a full-screen modal loader before navigation.

### Thumbnail Cover Usage

- ✅ Implemented: Feed non-autoplay videos use `thumbnailUrl` as the cover.
- ✅ Implemented: Comment videos use `thumbnailUrl` as the cover when available.
- ✅ Implemented: Create-post draft preview uses the locally prepared thumbnail file as the video preview.
- ✅ Implemented: Feed inline autoplay and detail inline playback use thumbnail covers before initialization when `thumbnailUrl` exists.
- ✅ Implemented: `VideoViewerScreen` also uses the passed `thumbnailUrl` before initialization when available.

### Transition to Playing

- ✅ Implemented: Inline feed/detail video transitions from placeholder to `VideoPlayer` when `controller.value.isInitialized` becomes true.
- ✅ Implemented: Viewer transitions from loading placeholder to `VideoPlayer` using the same `ValueListenableBuilder`.
- ⚠️ Not Implemented: There is no explicit fade/shimmer transition between placeholder and active playback.

## 11. PERFORMANCE CONSIDERATIONS

### Controller Reuse and Pooling

- ✅ Implemented: Controllers are reused through `CommunityVideoControllerCache`.
- ✅ Implemented: The cache shares both controller instances and their initialization futures.
- ✅ Implemented: Detail can retain already-ready feed controllers without reinitializing them.
- ⚠️ Not Implemented: The controller cache has no eviction policy, memory ceiling, or max live-controller count.

### Feed Preloading

- ✅ Implemented: The first video controller is loaded immediately for any mounted feed post card with video.
- ✅ Implemented: Remaining videos in the same post are preloaded in the background after the first controller succeeds.
- ⚠️ Partial: This improves second-video open time, but it increases concurrent controller count and network/video preparation work for mounted feed posts.

### Lazy vs Eager Initialization

- Feed:
  - ⚠️ Partial: First controller is eager; remaining controllers are background-preloaded.
- Post detail:
  - ✅ Implemented: All post videos are initialized eagerly.
- Comments:
  - ✅ Implemented: Controllers are lazy/on-demand.

### Memory / Controller Count

- ✅ Implemented: Controller lifetime is tied to reference counts in the cache.
- ✅ Implemented: The same controller can be referenced simultaneously by:
  - a feed card
  - post detail
  - comment viewer flow
- ⚠️ Partial: The number of live controllers depends on how many feed cards with video are mounted plus any open detail/comment contexts.

### Thumbnail Caching

- ✅ Implemented: `SupabaseImage` uses `flutter_cache_manager`.
- ✅ Implemented: Cache settings in `SupabaseImage`:
  - cache key namespace: `supabase_images`
  - stale period: `30 days`
  - max objects: `200`
- ✅ Implemented: Downloaded thumbnails/images are stored locally and reused through both disk cache and an in-memory `_pathCache`.

### Network Usage

- ✅ Implemented: Video controllers stream from public Supabase storage URLs via `VideoPlayerController.networkUrl(...)`.
- ✅ Implemented: Background feed preloading can cause multiple video streams/controllers to initialize for the same mounted post.
- ✅ Implemented: Post detail will also acquire any missing video controllers for the whole post.
- ⚠️ Not Implemented: There is no custom video file cache layer analogous to `SupabaseImage`; reuse is controller-based rather than file-cache-based in this code.

### Other Runtime Costs

- ✅ Implemented: `VideoViewerScreen` repaints frequently while playing because of a `50 ms` periodic timer.
- ⚠️ Partial: Create-post image/video processing progress is partly synthetic UI progress:
  - image compression progress is time-based, not compressor-reported
  - video compression progress comes from `VVideoCompressor.listen(...)`

## 12. MEDIA MODEL & DATA LAYER

### Media Type Distinction

- ✅ Implemented: `PostMedia.type` distinguishes image vs video.
- ✅ Implemented: Type constants:
  - `AppConstants.mediaTypeImage`
  - `AppConstants.mediaTypeVideo`

### Fields Stored Per Video Item

- ✅ Implemented: `PostMedia` fields relevant to video:
  - `url`
  - `width`
  - `height`
  - `type`
  - `thumbnailUrl`
  - `thumbnailWidth`
  - `thumbnailHeight`

### Local Upload Model

- ✅ Implemented: `PostMediaUpload` stores:
  - `originalPath`
  - `localFilePath`
  - `width`
  - `height`
  - `type`
  - `thumbnailLocalPath`
  - `thumbnailWidth`
  - `thumbnailHeight`
- ✅ Implemented: `toLocalPostMedia()` converts local upload state into optimistic `PostMedia`.

### Mixed Media Arrays

- ✅ Implemented: `Post.mediaUrls` is `List<PostMedia>?`.
- ✅ Implemented: `PostComment.mediaUrls` is also `List<PostMedia>?`.
- ✅ Implemented: Ordering is preserved because the arrays are serialized/deserialized in list order.

### JSON Serialization

- ✅ Implemented: `PostMedia.toJson()` writes:

```json
{
  "url": "...",
  "height": 720,
  "width": 1280,
  "type": "video",
  "thumbnail_url": "...",
  "thumbnail_width": 1280,
  "thumbnail_height": 720
}
```

- ✅ Implemented: `PostMedia.fromJson(...)`:
  - accepts a plain string and treats it as an image URL
  - defaults missing `type` to `image`
  - reads both `thumbnail_url` and `thumbnailUrl`
  - reads both `thumbnail_width`/`thumbnail_height` and their camelCase variants
- ✅ Implemented: `Post.toJson()` and `PostComment.toJson()` serialize `media_urls` as lists of `PostMedia.toJson()`.
- ✅ Implemented: `Post.fromJson()` and `PostComment.fromJson()` deserialize `media_urls` into `List<PostMedia>`.

## 13. MISSING OR NOT IMPLEMENTED

- ⚠️ Not Implemented: Comment creation does not support selecting or uploading video.
- ⚠️ Not Implemented: `VideoViewerScreen` has no mute/unmute control.
- ⚠️ Partial: Buffering-specific UI after initialization is still not present in feed, detail, comment, or viewer contexts, even though pre-initialization loading covers/spinners now exist for feed/detail/viewer.
- ⚠️ Not Implemented: `VideoViewerScreen` does not create controllers from URLs and does not initialize controllers internally.
- ⚠️ Not Implemented: `CommunityVideoControllerCache` has no eviction strategy beyond reference counting.
- ⚠️ Not Implemented: There is no dedicated video file cache; video reuse is controller-based only.
- ⚠️ Partial: `CommentCard` only renders `mediaItems[0]` even though the model supports a media list.
- ⚠️ Partial: The "topmost visible video" rule is implemented by registration order in `FeedVideoController`, not by measured viewport y-position.
- ⚠️ Partial: `CreatePostViewModel.createPost(...)` contains a direct create/upload path, but `CreatePostScreen` currently submits by returning an optimistic payload to `CommunityFeedScreen`, which then calls `CommunityFeedViewModel.uploadPostInBackground(...)`.
- ⚠️ Partial: Post detail avoids the initial black placeholder whenever a thumbnail exists; videos without thumbnails still fall back to black placeholders until async acquisition completes.
