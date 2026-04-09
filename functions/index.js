const { onSchedule } = require("firebase-functions/v2/scheduler");
const admin = require("firebase-admin");
const { processNotifications } = require("./src/notificationWorker");
const config = require("./src/config");

admin.initializeApp();

exports.notificationWorker = onSchedule(config.workerSchedule, async () => {
  await processNotifications();
});
