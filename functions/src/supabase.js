/* eslint-disable require-jsdoc */

const {createClient} = require("@supabase/supabase-js");

const {
  getSupabaseServiceRoleKey,
  getSupabaseUrl,
  isDev,
} = require("./runtimeConfig");

let cachedClient = null;
let cachedEnvironment = null;

function getSupabaseClient() {
  const environment = isDev ? "dev" : "prod";
  if (cachedClient && cachedEnvironment === environment) {
    return cachedClient;
  }

  cachedClient = createClient(
      getSupabaseUrl(),
      getSupabaseServiceRoleKey(),
      {
        auth: {
          autoRefreshToken: false,
          persistSession: false,
        },
      },
  );
  cachedEnvironment = environment;
  return cachedClient;
}

module.exports = {
  getSupabaseClient,
};
