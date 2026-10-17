import 'package:supabase_flutter/supabase_flutter.dart';

const mobileAuthRedirect = 'com.nepalquiz.sochaanaa://login-callback/';

const supabaseProjectUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://zenlhiukpvgvxfqcakok.supabase.co',
);
// A publishable client key, not an administrative/service-role credential.
const supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: 'sb_publishable_z487Z1lS-ViGAAtwo87cBQ_Nz0CZL8r',
);
Future<SupabaseClient> initializeSupabase() async {
  await Supabase.initialize(
    url: supabaseProjectUrl,
    publishableKey: supabasePublishableKey,
  );
  return Supabase.instance.client;
}
