import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../shared/models/company_settings.dart';

final profileProvider = FutureProvider.autoDispose<Profile?>((ref) async {
  final user = supabase.auth.currentUser;
  if (user == null) return null;
  final data = await supabase.from('profiles').select().eq('id', user.id).maybeSingle();
  if (data == null) return null;
  return Profile.fromJson({...data, 'email': user.email});
});

final companySettingsProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  return await supabase.from('company_settings').select().maybeSingle();
});
