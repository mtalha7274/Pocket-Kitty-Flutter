/* eslint-disable require-jsdoc */

const admin = require("firebase-admin");
const {getSupabaseClient} = require("./supabase");
const handlers = require("./handlers");
const config = require("./config");
const logger = require("firebase-functions/logger");

const SUPPORTED_TYPES = Object.keys(handlers);
const {NOTIFICATION_STATUS} = config;

async function fetchPendingNotifications(environment) {
  const supabase = getSupabaseClient(environment);
  const {data, error} = await supabase
      .from("notifications")
      .select("*")
      .in("type", SUPPORTED_TYPES)
      .in("push_status", config.supportedPushStatuses)
      .order("created_at", {ascending: true});

  if (error) {
    logger.error("Failed to fetch notifications", error);
    return [];
  }
  return data || [];
}

async function getDeviceTokens(recipientId, environment) {
  const supabase = getSupabaseClient(environment);
  const {data, error} = await supabase
      .from("devices")
      .select("token")
      .eq("user_id", recipientId)
      .order("last_active_at", {ascending: false})
      .limit(config.maxDeviceTokens);

  if (error) {
    logger.error("Failed to fetch device tokens", {recipientId, error});
    return [];
  }
  return (data || []).map((d) => d.token).filter(Boolean);
}

function groupNotifications(notifications) {
  const groups = {};

  for (const notification of notifications) {
    const handler = handlers[notification.type];
    if (!handler) continue;

    const key = handler.groupKey(notification);
    if (!groups[key]) groups[key] = [];
    groups[key].push(notification);
  }

  return groups;
}

async function markNotifications(ids, status, environment) {
  const supabase = getSupabaseClient(environment);
  const update = {push_status: status};
  if (status === NOTIFICATION_STATUS.SENT) {
    update.push_sent_at = new Date().toISOString();
  }

  const {error} = await supabase
      .from("notifications")
      .update(update)
      .in("id", ids);

  if (error) {
    logger.error("Failed to update notification status", {ids, error});
  }
}

async function sendToTokens(tokens, payload) {
  const message = {
    ...payload,
    tokens,
  };

  const response = await admin.messaging().sendEachForMulticast(message);

  if (response.failureCount > 0) {
    response.responses.forEach((resp, idx) => {
      if (!resp.success) {
        logger.warn("FCM send failed", {
          token: tokens[idx],
          error: resp.error?.message,
        });
      }
    });
  }

  return response;
}

async function processNotifications(environment) {
  const notifications = await fetchPendingNotifications(environment);

  if (notifications.length === 0) {
    logger.info("No pending notifications");
    return;
  }

  logger.info(`Processing ${notifications.length} pending notifications`);

  const groups = groupNotifications(notifications);

  for (const [, group] of Object.entries(groups)) {
    const ids = group.map((n) => n.id);
    const recipientId = group[0].recipient_id;
    const handler = handlers[group[0].type];

    const tokens = await getDeviceTokens(recipientId, environment);
    if (tokens.length === 0) {
      logger.info("No device tokens, skipping", {recipientId});
      await markNotifications(ids, NOTIFICATION_STATUS.CANCELLED, environment);
      continue;
    }

    try {
      const payload = handler.buildPayload(group);
      await sendToTokens(tokens, payload);
      await markNotifications(ids, NOTIFICATION_STATUS.SENT, environment);
    } catch (err) {
      logger.error("Failed to send push", {recipientId, error: err.message});
    }
  }
}

module.exports = {processNotifications};
