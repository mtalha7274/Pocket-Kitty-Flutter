/* eslint-disable require-jsdoc */

const {createClient} = require("@supabase/supabase-js");

const {
  getSupabaseServiceRoleKey,
  getSupabaseUrl,
} = require("./runtimeConfig");

const clientCache = {};

function getSupabaseClient(environment) {
  if (clientCache[environment]) {
    return clientCache[environment];
  }

  clientCache[environment] = createClient(
      getSupabaseUrl(environment),
      getSupabaseServiceRoleKey(environment),
      {
        auth: {
          autoRefreshToken: false,
          persistSession: false,
        },
      },
  );
  return clientCache[environment];
}

module.exports = {
  getSupabaseClient,
};
