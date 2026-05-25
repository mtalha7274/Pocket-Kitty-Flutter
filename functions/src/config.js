const NOTIFICATION_STATUS = {
  PENDING: "PENDING",
  SENT: "SENT",
  CANCELLED: "CANCELLED",
};

const RUNTIME_LOCAL = "local";
const RUNTIME_DEV = "dev";
const RUNTIME_PROD = "prod";

const isEmulator = process.env.FUNCTIONS_EMULATOR === "true";

module.exports = {
  r2UploadUrlTtlSeconds: 10 * 60,
  r2ReadSignedUrlTtlSeconds: 60 * 60,
  workerSchedule: "every 5 minutes",
  maxDeviceTokens: 1,
  supportedPushStatuses: [NOTIFICATION_STATUS.PENDING],
  NOTIFICATION_STATUS,
  RUNTIME_DEV,
  RUNTIME_LOCAL,
  RUNTIME_PROD,
  isEmulator,
};
