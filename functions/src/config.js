const NOTIFICATION_STATUS = {
  PENDING: "PENDING",
  SENT: "SENT",
  CANCELLED: "CANCELLED",
};

module.exports = {
  // 10 minutes
  r2UploadUrlTtlSeconds: 10 * 60,
  // 1 month (30 days)
  r2ReadSignedUrlTtlSeconds: 30 * 24 * 60 * 60,
  workerSchedule: "every 5 minutes",
  maxDeviceTokens: 1,
  supportedPushStatuses: [NOTIFICATION_STATUS.PENDING],
  NOTIFICATION_STATUS,
};
