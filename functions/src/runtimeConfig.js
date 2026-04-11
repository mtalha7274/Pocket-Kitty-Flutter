/* eslint-disable require-jsdoc */

const {defineSecret} = require("firebase-functions/params");

const CLOUDFLARE_ACCESS_KEY_ID =
  defineSecret("CLOUDFLARE_ACCESS_KEY_ID");
const CLOUDFLARE_SECRET_ACCESS_KEY =
  defineSecret("CLOUDFLARE_SECRET_ACCESS_KEY");
const CLOUDFLARE_S3_API = defineSecret("CLOUDFLARE_S3_API");
const CLOUDFLARE_ACCOUNT_API_TOKEN =
  defineSecret("CLOUDFLARE_ACCOUNT_API_TOKEN");
const SUPABASE_SECRET_KEY_DEV = defineSecret("SUPABASE_SECRET_KEY_DEV");
const SUPABASE_SECRET_KEY_PROD = defineSecret("SUPABASE_SECRET_KEY_PROD");

const isDev = process.env.FUNCTIONS_EMULATOR === "true";

const supabaseSecrets = [
  SUPABASE_SECRET_KEY_DEV,
  SUPABASE_SECRET_KEY_PROD,
  "SUPABASE_URL_DEV",
  "SUPABASE_URL_PROD",
];

const storageSecrets = [
  ...supabaseSecrets,
  CLOUDFLARE_ACCESS_KEY_ID,
  CLOUDFLARE_SECRET_ACCESS_KEY,
  CLOUDFLARE_S3_API,
  CLOUDFLARE_ACCOUNT_API_TOKEN,
];

function getSupabaseUrl() {
  return readRequiredEnvValue(isDev ? "SUPABASE_URL_DEV" : "SUPABASE_URL_PROD");
}

function getSupabaseServiceRoleKey() {
  return readRequiredSecretValue(
      isDev ? SUPABASE_SECRET_KEY_DEV : SUPABASE_SECRET_KEY_PROD,
      isDev ? "SUPABASE_SECRET_KEY_DEV" : "SUPABASE_SECRET_KEY_PROD",
  );
}

function getCloudflareAccessKeyId() {
  return readRequiredSecretValue(
      CLOUDFLARE_ACCESS_KEY_ID,
      "CLOUDFLARE_ACCESS_KEY_ID",
  );
}

function getCloudflareSecretAccessKey() {
  return readRequiredSecretValue(
      CLOUDFLARE_SECRET_ACCESS_KEY,
      "CLOUDFLARE_SECRET_ACCESS_KEY",
  );
}

function getCloudflareS3Api() {
  return readRequiredSecretValue(CLOUDFLARE_S3_API, "CLOUDFLARE_S3_API");
}

function getCloudflareAccountApiToken() {
  return readRequiredSecretValue(
      CLOUDFLARE_ACCOUNT_API_TOKEN,
      "CLOUDFLARE_ACCOUNT_API_TOKEN",
  );
}

function resolveR2BucketName(logicalBucket) {
  switch (logicalBucket) {
    case "community":
      return isDev ? "community-dev" : "community";
    case "chat":
      return isDev ? "chats-dev" : "chats";
    default:
      throw new Error(`Unsupported R2 bucket: ${logicalBucket}`);
  }
}

function readRequiredEnvValue(envKey) {
  const value = process.env[envKey]?.trim();
  if (!value) {
    throw new Error(
        `Missing ${envKey}. Use functions/.secret.local locally or ` +
        `firebase functions:secrets:set in production.`,
    );
  }

  return value;
}

function readRequiredSecretValue(secretParam, secretName) {
  const value = secretParam.value()?.trim();
  if (!value) {
    throw new Error(`Missing Secret Manager value for ${secretName}.`);
  }

  return value;
}

module.exports = {
  getCloudflareAccessKeyId,
  getCloudflareAccountApiToken,
  getCloudflareS3Api,
  getCloudflareSecretAccessKey,
  getSupabaseServiceRoleKey,
  getSupabaseUrl,
  isDev,
  resolveR2BucketName,
  storageSecrets,
  supabaseSecrets,
};
