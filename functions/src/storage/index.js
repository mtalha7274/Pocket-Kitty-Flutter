/* eslint-disable require-jsdoc */

const crypto = require("node:crypto");
const https = require("node:https");
const logger = require("firebase-functions/logger");
const {onCall, HttpsError} = require("firebase-functions/v2/https");

const config = require("../config");
const {getSupabaseClient} = require("../supabase");
const {
  getCloudflareAccessKeyId,
  getCloudflareAccountApiToken,
  getCloudflareS3Api,
  getCloudflareSecretAccessKey,
  getSupabaseUrl,
  resolveR2BucketName,
  resolveRuntimeMode,
  storageSecrets,
} = require("../runtimeConfig");

const {RUNTIME_PROD} = config;

const AWS_ALGORITHM = "AWS4-HMAC-SHA256";
const AWS_REGION = "auto";
const AWS_SERVICE = "s3";
const COMMUNITY_BUCKET = "community";
const CHAT_BUCKET = "chat";
const EMPTY_PAYLOAD_HASH = crypto
    .createHash("sha256")
    .update("")
    .digest("hex");

function buildStorageFunctions(environment) {
  const isDev = resolveRuntimeMode(environment) !== RUNTIME_PROD;

  const createR2UploadUrl = onCall(
      {secrets: storageSecrets},
      async (request) => {
        const data = normalizeRequestData(request.data);
        const logicalBucket = normalizeLogicalBucket(data.bucket);
        const objectPath = normalizeRequiredRelativePath(
            data.filePath,
            "filePath",
        );
        const contentType = normalizeOptionalString(data.contentType);
        const accessToken = normalizeRequiredString(
            data.supabaseAccessToken,
            "supabaseAccessToken",
        );

        const authContext = await authenticateSupabaseUser(
            accessToken, environment, isDev,
        );
        await authorizeObjectPath({
          logicalBucket,
          objectPath,
          authId: authContext.authId,
          environment,
        });

        const bucketConfig = resolveBucketConfig(logicalBucket, environment);
        const presignedRequest = buildPresignedPutRequest({
          endpoint: bucketConfig.endpoint,
          bucketName: bucketConfig.bucketName,
          objectPath,
          accessKeyId: bucketConfig.accessKeyId,
          secretAccessKey: bucketConfig.secretAccessKey,
          contentType,
          expiresInSeconds: config.r2UploadUrlTtlSeconds,
        });

        return {
          filePath: objectPath,
          headers: presignedRequest.headers,
          uploadUrl: presignedRequest.url,
        };
      },
  );

  const deleteR2Object = onCall(
      {secrets: storageSecrets},
      async (request) => {
        const data = normalizeRequestData(request.data);
        const logicalBucket = normalizeLogicalBucket(data.bucket);
        const objectPath = normalizeRequiredRelativePath(
            data.filePath,
            "filePath",
        );
        const accessToken = normalizeRequiredString(
            data.supabaseAccessToken,
            "supabaseAccessToken",
        );

        const authContext = await authenticateSupabaseUser(
            accessToken, environment, isDev,
        );
        await authorizeObjectPath({
          logicalBucket,
          objectPath,
          authId: authContext.authId,
          environment,
        });

        const bucketConfig = resolveBucketConfig(logicalBucket, environment);
        await deleteObject({
          endpoint: bucketConfig.endpoint,
          bucketName: bucketConfig.bucketName,
          objectPath,
          accessKeyId: bucketConfig.accessKeyId,
          secretAccessKey: bucketConfig.secretAccessKey,
        });

        return {
          success: true,
        };
      },
  );

  const generateR2SignedUrl = onCall(
      {secrets: storageSecrets},
      async (request) => {
        const data = normalizeRequestData(request.data);
        const logicalBucket = normalizeLogicalBucket(data.bucket);
        if (logicalBucket !== CHAT_BUCKET) {
          throw new HttpsError(
              "invalid-argument",
              "Signed URL generation is only supported for chat media.",
          );
        }

        const objectPath = normalizeRequiredRelativePath(
            data.filePath,
            "filePath",
        );
        const accessToken = normalizeRequiredString(
            data.supabaseAccessToken,
            "supabaseAccessToken",
        );

        const authContext = await authenticateSupabaseUser(
            accessToken, environment, isDev,
        );
        await authorizeObjectPath({
          logicalBucket,
          objectPath,
          authId: authContext.authId,
          environment,
        });

        const bucketConfig = resolveBucketConfig(logicalBucket, environment);
        const expiresAt = new Date(
            Date.now() + config.r2ReadSignedUrlTtlSeconds * 1000,
        );
        const presignedRequest = buildPresignedGetRequest({
          endpoint: bucketConfig.endpoint,
          bucketName: bucketConfig.bucketName,
          objectPath,
          accessKeyId: bucketConfig.accessKeyId,
          secretAccessKey: bucketConfig.secretAccessKey,
          expiresInSeconds: config.r2ReadSignedUrlTtlSeconds,
        });

        return {
          expiresAt: expiresAt.toISOString(),
          signedUrl: presignedRequest.url,
        };
      },
  );

  return {createR2UploadUrl, deleteR2Object, generateR2SignedUrl};
}

async function authenticateSupabaseUser(accessToken, environment, isDev) {
  const supabase = getSupabaseClient(environment);
  const {data, error} = await supabase.auth.getUser(accessToken);
  if (error || !data.user) {
    const envLabel = isDev ? "dev" : "prod";
    logger.warn("Supabase storage auth failed", {
      environment: envLabel,
      reason: error?.message ?? "Missing authenticated user",
      supabaseHost: safeHostForLogs(getSupabaseUrl(environment)),
    });
    if (error?.message === "Invalid API key") {
      throw new HttpsError(
          "failed-precondition",
          `Supabase Functions config is invalid for ${envLabel}. ` +
          `Check that ${isDev ? "SUPABASE_URL_DEV" : "SUPABASE_URL_PROD"} ` +
          `matches ${isDev ? "SUPABASE_SECRET_KEY_DEV" :
            "SUPABASE_SECRET_KEY_PROD"}.`,
      );
    }
    throw new HttpsError(
        "unauthenticated",
        "A valid Supabase session is required.",
    );
  }

  return {
    authId: data.user.id,
  };
}

async function authorizeObjectPath({
  logicalBucket,
  objectPath,
  authId,
  environment,
}) {
  if (logicalBucket === COMMUNITY_BUCKET) {
    authorizeCommunityPath(objectPath, authId);
    return;
  }

  if (logicalBucket === CHAT_BUCKET) {
    const appUserId = await fetchAppUserId(authId, environment);
    await authorizeChatPath(objectPath, appUserId, environment);
    return;
  }

  throw new HttpsError("invalid-argument", "Unsupported storage bucket.");
}

function md5Hash(value) {
  return crypto.createHash("md5").update(String(value)).digest("hex");
}

async function fetchAppUserId(authId, environment) {
  const supabase = getSupabaseClient(environment);
  const {data: appUser, error: appUserError} = await supabase
      .from("users")
      .select("id")
      .eq("auth_id", authId)
      .single();

  if (appUserError || !appUser || typeof appUser.id !== "number") {
    logger.warn("Supabase storage user mapping failed", {
      authId,
      reason: appUserError?.message ?? "Missing users row",
    });
    throw new HttpsError(
        "permission-denied",
        "The current user is not allowed to access storage.",
    );
  }

  return appUser.id;
}

function authorizeCommunityPath(objectPath, authId) {
  const pathSegments = objectPath.split("/");
  if (pathSegments.length < 3) {
    throw new HttpsError("permission-denied", "Invalid community media path.");
  }

  const ownerPrefix = pathSegments[0];
  if (!["users", "posts", "comments"].includes(ownerPrefix)) {
    throw new HttpsError(
        "permission-denied",
        "Unsupported community media path.",
    );
  }

  const expectedHash = md5Hash(authId);
  if (pathSegments[1] !== expectedHash) {
    throw new HttpsError(
        "permission-denied",
        "You can only manage your own community media.",
    );
  }
}

async function authorizeChatPath(objectPath, appUserId, environment) {
  const pathSegments = objectPath.split("/");
  if (pathSegments.length < 2) {
    throw new HttpsError("permission-denied", "Invalid chat media path.");
  }

  const conversationId = parsePositiveInt(pathSegments[0]);
  if (conversationId == null) {
    throw new HttpsError(
        "permission-denied",
        "Invalid chat conversation id.",
    );
  }

  const supabase = getSupabaseClient(environment);
  const {data, error} = await supabase
      .from("conversations")
      .select("participant_1_id, participant_2_id")
      .eq("id", conversationId)
      .single();

  if (error || !data) {
    throw new HttpsError(
        "permission-denied",
        "Conversation access could not be verified.",
    );
  }

  if (data.participant_1_id !== appUserId &&
      data.participant_2_id !== appUserId) {
    throw new HttpsError(
        "permission-denied",
        "You can only manage media for your own conversations.",
    );
  }
}

function resolveBucketConfig(logicalBucket, environment) {
  const endpoint = getCloudflareS3Api();
  const accessKeyId = getCloudflareAccessKeyId();
  const secretAccessKey = getCloudflareSecretAccessKey();
  getCloudflareAccountApiToken();

  return {
    accessKeyId,
    bucketName: resolveR2BucketName(logicalBucket, environment),
    endpoint,
    secretAccessKey,
  };
}

function safeHostForLogs(url) {
  try {
    return new URL(url).host;
  } catch (error) {
    return "invalid-url";
  }
}

function buildPresignedPutRequest({
  endpoint,
  bucketName,
  objectPath,
  accessKeyId,
  secretAccessKey,
  contentType,
  expiresInSeconds,
}) {
  const now = new Date();
  const baseUri = new URL(endpoint);
  const amzDate = formatAmzDate(now);
  const dateStamp = formatDateStamp(now);
  const requestPath = buildRequestPath({
    baseUri,
    bucketName,
    objectPath,
  });
  const requestUrl = new URL(endpoint);
  requestUrl.pathname = requestPath;
  requestUrl.search = "";
  requestUrl.hash = "";

  const signedHeaders = {
    "host": hostHeaderValue(requestUrl),
    "x-amz-content-sha256": "UNSIGNED-PAYLOAD",
  };
  if (contentType) {
    signedHeaders["content-type"] = contentType;
  }

  const sortedHeaderNames = Object.keys(signedHeaders).sort();
  const canonicalHeaders = sortedHeaderNames
      .map((headerName) => `${headerName}:${signedHeaders[headerName]}\n`)
      .join("");
  const credentialScope =
    `${dateStamp}/${AWS_REGION}/${AWS_SERVICE}/aws4_request`;
  const queryParams = [
    ["X-Amz-Algorithm", AWS_ALGORITHM],
    ["X-Amz-Credential", `${accessKeyId}/${credentialScope}`],
    ["X-Amz-Date", amzDate],
    ["X-Amz-Expires", String(expiresInSeconds)],
    ["X-Amz-SignedHeaders", sortedHeaderNames.join(";")],
  ];
  const canonicalQueryString = toCanonicalQueryString(queryParams);
  const canonicalRequest = [
    "PUT",
    requestPath,
    canonicalQueryString,
    canonicalHeaders,
    sortedHeaderNames.join(";"),
    "UNSIGNED-PAYLOAD",
  ].join("\n");
  const stringToSign = [
    AWS_ALGORITHM,
    amzDate,
    credentialScope,
    sha256Hex(canonicalRequest),
  ].join("\n");
  const signingKey = buildSigningKey(secretAccessKey, dateStamp);
  const signature = hmacHex(signingKey, stringToSign);

  requestUrl.search = `${canonicalQueryString}&X-Amz-Signature=${signature}`;

  return {
    headers: signedHeaders,
    url: requestUrl.toString(),
  };
}

function buildPresignedGetRequest({
  endpoint,
  bucketName,
  objectPath,
  accessKeyId,
  secretAccessKey,
  expiresInSeconds,
}) {
  const now = new Date();
  const baseUri = new URL(endpoint);
  const amzDate = formatAmzDate(now);
  const dateStamp = formatDateStamp(now);
  const requestPath = buildRequestPath({
    baseUri,
    bucketName,
    objectPath,
  });
  const requestUrl = new URL(endpoint);
  requestUrl.pathname = requestPath;
  requestUrl.search = "";
  requestUrl.hash = "";

  const signedHeaders = {
    "host": hostHeaderValue(requestUrl),
  };
  const sortedHeaderNames = Object.keys(signedHeaders).sort();
  const canonicalHeaders = sortedHeaderNames
      .map((headerName) => `${headerName}:${signedHeaders[headerName]}\n`)
      .join("");
  const credentialScope =
    `${dateStamp}/${AWS_REGION}/${AWS_SERVICE}/aws4_request`;
  const queryParams = [
    ["X-Amz-Algorithm", AWS_ALGORITHM],
    ["X-Amz-Credential", `${accessKeyId}/${credentialScope}`],
    ["X-Amz-Date", amzDate],
    ["X-Amz-Expires", String(expiresInSeconds)],
    ["X-Amz-SignedHeaders", sortedHeaderNames.join(";")],
  ];
  const canonicalQueryString = toCanonicalQueryString(queryParams);
  const canonicalRequest = [
    "GET",
    requestPath,
    canonicalQueryString,
    canonicalHeaders,
    sortedHeaderNames.join(";"),
    "UNSIGNED-PAYLOAD",
  ].join("\n");
  const stringToSign = [
    AWS_ALGORITHM,
    amzDate,
    credentialScope,
    sha256Hex(canonicalRequest),
  ].join("\n");
  const signingKey = buildSigningKey(secretAccessKey, dateStamp);
  const signature = hmacHex(signingKey, stringToSign);

  requestUrl.search = `${canonicalQueryString}&X-Amz-Signature=${signature}`;

  return {
    url: requestUrl.toString(),
  };
}

async function deleteObject({
  endpoint,
  bucketName,
  objectPath,
  accessKeyId,
  secretAccessKey,
}) {
  const now = new Date();
  const baseUri = new URL(endpoint);
  const amzDate = formatAmzDate(now);
  const dateStamp = formatDateStamp(now);
  const requestPath = buildRequestPath({
    baseUri,
    bucketName,
    objectPath,
  });
  const requestUrl = new URL(endpoint);
  requestUrl.pathname = requestPath;
  requestUrl.search = "";
  requestUrl.hash = "";

  const canonicalHeaders = {
    "host": hostHeaderValue(requestUrl),
    "x-amz-content-sha256": EMPTY_PAYLOAD_HASH,
    "x-amz-date": amzDate,
  };
  const signedHeaderNames = Object.keys(canonicalHeaders).sort();
  const canonicalHeaderString = signedHeaderNames
      .map((headerName) => `${headerName}:${canonicalHeaders[headerName]}\n`)
      .join("");
  const canonicalRequest = [
    "DELETE",
    requestPath,
    "",
    canonicalHeaderString,
    signedHeaderNames.join(";"),
    EMPTY_PAYLOAD_HASH,
  ].join("\n");
  const credentialScope =
    `${dateStamp}/${AWS_REGION}/${AWS_SERVICE}/aws4_request`;
  const stringToSign = [
    AWS_ALGORITHM,
    amzDate,
    credentialScope,
    sha256Hex(canonicalRequest),
  ].join("\n");
  const signingKey = buildSigningKey(secretAccessKey, dateStamp);
  const signature = hmacHex(signingKey, stringToSign);
  const headers = {
    ...canonicalHeaders,
    "authorization":
      `${AWS_ALGORITHM} Credential=${accessKeyId}/${credentialScope}, ` +
      `SignedHeaders=${signedHeaderNames.join(";")}, Signature=${signature}`,
  };

  await sendHttpsRequest({
    headers,
    method: "DELETE",
    url: requestUrl,
  });
}

function sendHttpsRequest({url, method, headers}) {
  return new Promise((resolve, reject) => {
    const request = https.request(
        url,
        {
          headers,
          method,
        },
        (response) => {
          let responseBody = "";

          response.setEncoding("utf8");
          response.on("data", (chunk) => {
            responseBody += chunk;
          });
          response.on("end", () => {
            const statusCode = response.statusCode || 0;
            if (statusCode >= 200 && statusCode < 300) {
              resolve();
              return;
            }

            reject(new HttpsError(
                "internal",
                `Cloudflare R2 ${method} failed with status ${statusCode}.`,
                responseBody,
            ));
          });
        },
    );

    request.on("error", (error) => {
      reject(new HttpsError(
          "internal",
          `Cloudflare R2 ${method} request failed.`,
          error.message,
      ));
    });

    request.end();
  });
}

function buildRequestPath({baseUri, bucketName, objectPath}) {
  const segments = [
    ...baseUri.pathname.split("/").filter(Boolean),
    bucketName,
    ...normalizeRelativePath(objectPath).split("/").filter(Boolean),
  ];

  if (segments.length === 0) {
    return "/";
  }

  return `/${segments.map(encodePathSegment).join("/")}`;
}

function hostHeaderValue(url) {
  const hasExplicitPort =
    url.port && url.port !== "80" && url.port !== "443";
  return hasExplicitPort ? `${url.hostname}:${url.port}` : url.hostname;
}

function buildSigningKey(secretAccessKey, dateStamp) {
  const dateKey = hmacBytes(`AWS4${secretAccessKey}`, dateStamp);
  const regionKey = hmacBytes(dateKey, AWS_REGION);
  const serviceKey = hmacBytes(regionKey, AWS_SERVICE);
  return hmacBytes(serviceKey, "aws4_request");
}

function hmacBytes(key, value) {
  return crypto.createHmac("sha256", key).update(value).digest();
}

function hmacHex(key, value) {
  return crypto.createHmac("sha256", key).update(value).digest("hex");
}

function sha256Hex(value) {
  return crypto.createHash("sha256").update(value).digest("hex");
}

function toCanonicalQueryString(entries) {
  return [...entries]
      .sort((left, right) => {
        if (left[0] === right[0]) {
          return left[1].localeCompare(right[1]);
        }

        return left[0].localeCompare(right[0]);
      })
      .map(([key, value]) =>
        `${encodeQueryComponent(key)}=${encodeQueryComponent(value)}`)
      .join("&");
}

function encodeQueryComponent(value) {
  return encodeURIComponent(value)
      .replace(/[!'()*]/g, (character) =>
        `%${character.charCodeAt(0).toString(16).toUpperCase()}`);
}

function encodePathSegment(value) {
  return encodeURIComponent(value)
      .replace(/\+/g, "%20")
      .replace(/%7E/g, "~");
}

function formatAmzDate(value) {
  return `${formatDateStamp(value)}T${padDatePart(value.getUTCHours())}` +
    `${padDatePart(value.getUTCMinutes())}` +
    `${padDatePart(value.getUTCSeconds())}Z`;
}

function formatDateStamp(value) {
  return `${value.getUTCFullYear()}` +
    `${padDatePart(value.getUTCMonth() + 1)}` +
    `${padDatePart(value.getUTCDate())}`;
}

function padDatePart(value) {
  return String(value).padStart(2, "0");
}

function normalizeRequestData(data) {
  if (!data || typeof data !== "object" || Array.isArray(data)) {
    throw new HttpsError(
        "invalid-argument",
        "Storage requests must include a data object.",
    );
  }

  return data;
}

function normalizeLogicalBucket(value) {
  const bucket = normalizeRequiredString(value, "bucket");
  if (bucket !== COMMUNITY_BUCKET && bucket !== CHAT_BUCKET) {
    throw new HttpsError("invalid-argument", "Unsupported storage bucket.");
  }

  return bucket;
}

function normalizeRequiredString(value, fieldName) {
  const normalizedValue = normalizeOptionalString(value);
  if (!normalizedValue) {
    throw new HttpsError(
        "invalid-argument",
        `${fieldName} is required.`,
    );
  }

  return normalizedValue;
}

function normalizeRequiredRelativePath(value, fieldName) {
  const normalizedPath = normalizeRelativePath(
      normalizeRequiredString(value, fieldName),
  );
  if (!normalizedPath) {
    throw new HttpsError(
        "invalid-argument",
        `${fieldName} must not be empty.`,
    );
  }

  return normalizedPath;
}

function normalizeRelativePath(value) {
  return value.trim().replace(/^\/+/, "");
}

function normalizeOptionalString(value) {
  if (typeof value !== "string") {
    return null;
  }

  const normalizedValue = value.trim();
  return normalizedValue.length > 0 ? normalizedValue : null;
}

function parsePositiveInt(value) {
  if (!/^\d+$/.test(value)) {
    return null;
  }

  const parsedValue = Number.parseInt(value, 10);
  return Number.isInteger(parsedValue) && parsedValue > 0 ? parsedValue : null;
}

const prodStorage = buildStorageFunctions("prod");
const devStorage = buildStorageFunctions("dev");

module.exports = {
  createR2UploadUrl: prodStorage.createR2UploadUrl,
  deleteR2Object: prodStorage.deleteR2Object,
  generateR2SignedUrl: prodStorage.generateR2SignedUrl,
  createR2UploadUrlDev: devStorage.createR2UploadUrl,
  deleteR2ObjectDev: devStorage.deleteR2Object,
  generateR2SignedUrlDev: devStorage.generateR2SignedUrl,
};
