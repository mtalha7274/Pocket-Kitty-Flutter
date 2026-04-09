const { createClient } = require("@supabase/supabase-js");
const functions = require("firebase-functions");

const supabaseUrl = functions.config().supabase.url;
const supabaseKey = functions.config().supabase.secret;

const supabase = createClient(supabaseUrl, supabaseKey);

module.exports = supabase;

