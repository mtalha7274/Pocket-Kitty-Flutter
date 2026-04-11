const NOTIFICATION_STATUS = {
  PENDING: "PENDING",
  SENT: "SENT",
  CANCELLED: "CANCELLED",
};

module.exports = {
  workerSchedule: "every 5 minutes",
  maxDeviceTokens: 1,
  supportedPushStatuses: [NOTIFICATION_STATUS.PENDING],
  NOTIFICATION_STATUS,
};
