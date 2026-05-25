const {onSchedule} = require("firebase-functions/v2/scheduler");
const admin = require("firebase-admin");
const {processNotifications} = require("./src/notificationWorker");
const config = require("./src/config");
const {supabaseSecrets} = require("./src/runtimeConfig");
const storage = require("./src/storage");

admin.initializeApp();

exports.notificationWorker = onSchedule(
    {
      schedule: config.workerSchedule,
      secrets: supabaseSecrets,
    },
    async () => {
      await processNotifications("prod");
    },
);

exports.notificationWorkerDev = onSchedule(
    {
      schedule: config.workerSchedule,
      secrets: supabaseSecrets,
    },
    async () => {
      await processNotifications("dev");
    },
);

exports.createR2UploadUrl = storage.createR2UploadUrl;
exports.deleteR2Object = storage.deleteR2Object;
exports.generateR2SignedUrl = storage.generateR2SignedUrl;

exports.createR2UploadUrlDev = storage.createR2UploadUrlDev;
exports.deleteR2ObjectDev = storage.deleteR2ObjectDev;
exports.generateR2SignedUrlDev = storage.generateR2SignedUrlDev;
