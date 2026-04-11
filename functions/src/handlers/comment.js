/* eslint-disable require-jsdoc */

function groupKey(notification) {
  const postId = notification.metadata?.post_id;
  return `${notification.recipient_id}:${notification.type}:${postId}`;
}

function buildPayload(group) {
  const actorNames = group.map((n) => n.metadata?.actor_name).filter(Boolean);
  const firstName = actorNames[0] || "Someone";
  const othersCount = actorNames.length - 1;
  const postTitle = group[0].metadata?.post_title || "your post";
  const type = group[0].type;

  let title;
  let body;

  if (type === "COMMENT") {
    title = "New Comment";
    body =
      othersCount > 0 ?
        `${firstName} and ${othersCount} other` +
          `${othersCount > 1 ? "s" : ""} commented on ${postTitle}` :
        `${firstName} commented on ${postTitle}`;
  } else if (type === "COMMENT_REPLY") {
    title = "New Reply";
    body =
      othersCount > 0 ?
        `${firstName} and ${othersCount} other` +
          `${othersCount > 1 ? "s" : ""} replied to your comment` :
        `${firstName} replied to your comment`;
  }

  return {
    notification: {title, body},
    data: {
      type,
      post_id: String(group[0].metadata?.post_id || ""),
      notification_ids: JSON.stringify(group.map((n) => n.id)),
    },
  };
}

module.exports = {groupKey, buildPayload};
