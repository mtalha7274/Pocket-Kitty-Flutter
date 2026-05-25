/* eslint-disable require-jsdoc */

const {defineSecret} = require("firebase-functions/params");
const {
  RUNTIME_DEV,
  RUNTIME_LOCAL,
  RUNTIME_PROD,
  isEmulator,
} = require("./config");

const CLOUDFLARE_ACCESS_KEY_ID =
  defineSecret("CLOUDFLARE_ACCESS_KEY_ID");
const CLOUDFLARE_SECRET_ACCESS_KEY =
  defineSecret("CLOUDFLARE_SECRET_ACCESS_KEY");
const CLOUDFLARE_S3_API = defineSecret("CLOUDFLARE_S3_API");
const CLOUDFLARE_ACCOUNT_API_TOKEN =
  defineSecret("CLOUDFLARE_ACCOUNT_API_TOKEN");
const SUPABASE_SECRET_KEY_DEV = defineSecret("SUPABASE_SECRET_KEY_DEV");
const SUPABASE_SECRET_KEY_PROD = defineSecret("SUPABASE_SECRET_KEY_PROD");
const SUPABASE_URL_DEV = defineSecret("SUPABASE_URL_DEV");
const SUPABASE_URL_PROD = defineSecret("SUPABASE_URL_PROD");

const supabaseSecrets = [
  SUPABASE_SECRET_KEY_DEV,
  SUPABASE_SECRET_KEY_PROD,
  SUPABASE_URL_DEV,
  SUPABASE_URL_PROD,
];

const storageSecrets = [
  ...supabaseSecrets,
  CLOUDFLARE_ACCESS_KEY_ID,
  CLOUDFLARE_SECRET_ACCESS_KEY,
  CLOUDFLARE_S3_API,
  CLOUDFLARE_ACCOUNT_API_TOKEN,
];

function resolveRuntimeMode(environment) {
  if (isEmulator) return RUNTIME_LOCAL;
  return environment === "prod" ? RUNTIME_PROD : RUNTIME_DEV;
}

function getSupabaseUrl(environment) {
  const mode = resolveRuntimeMode(environment);
  if (mode === RUNTIME_LOCAL) {
    return readRequiredEnvValue("SUPABASE_URL_DEV");
  }
  const urlSecret = mode === RUNTIME_PROD ?
    SUPABASE_URL_PROD :
    SUPABASE_URL_DEV;
  return readRequiredSecretValue(urlSecret);
}

function getSupabaseServiceRoleKey(environment) {
  const mode = resolveRuntimeMode(environment);
  if (mode === RUNTIME_LOCAL) {
    return readRequiredEnvValue("SUPABASE_SECRET_KEY_DEV");
  }
  const serviceRoleSecret = mode === RUNTIME_DEV ?
    SUPABASE_SECRET_KEY_DEV :
    SUPABASE_SECRET_KEY_PROD;
  return readRequiredSecretValue(serviceRoleSecret);
}

function getCloudflareAccessKeyId() {
  if (isEmulator) {
    return readRequiredEnvValue("CLOUDFLARE_ACCESS_KEY_ID");
  }
  return readRequiredSecretValue(CLOUDFLARE_ACCESS_KEY_ID);
}

function getCloudflareSecretAccessKey() {
  if (isEmulator) {
    return readRequiredEnvValue("CLOUDFLARE_SECRET_ACCESS_KEY");
  }
  return readRequiredSecretValue(CLOUDFLARE_SECRET_ACCESS_KEY);
}

function getCloudflareS3Api() {
  if (isEmulator) {
    return readRequiredEnvValue("CLOUDFLARE_S3_API");
  }
  return readRequiredSecretValue(CLOUDFLARE_S3_API);
}

function getCloudflareAccountApiToken() {
  if (isEmulator) {
    return readRequiredEnvValue("CLOUDFLARE_ACCOUNT_API_TOKEN");
  }
  return readRequiredSecretValue(CLOUDFLARE_ACCOUNT_API_TOKEN);
}

function resolveR2BucketName(logicalBucket, environment) {
  const isDev = resolveRuntimeMode(environment) !== RUNTIME_PROD;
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

function readRequiredSecretValue(secretParam) {
  const value = secretParam.value()?.trim();
  if (!value) {
    throw new Error(`Missing Secret Manager value for ${secretParam.name}.`);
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
  resolveR2BucketName,
  resolveRuntimeMode,
  storageSecrets,
  supabaseSecrets,
};
