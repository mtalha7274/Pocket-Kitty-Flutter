const NOTIFICATION_STATUS = {
  PENDING: "PENDING",
  SENT: "SENT",
  CANCELLED: "CANCELLED",
};

module.exports = {
  // 10 minutes
  r2UploadUrlTtlSeconds: 10 * 60,
  // 1 hour
  // Cloudflare R2 presigned read URLs must stay under 7 days.
  r2ReadSignedUrlTtlSeconds: 60 * 60,
  workerSchedule: "every 5 minutes",
  maxDeviceTokens: 1,
  supportedPushStatuses: [NOTIFICATION_STATUS.PENDING],
  NOTIFICATION_STATUS,
};
