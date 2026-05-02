import 'package:freezed_annotation/freezed_annotation.dart';

part 'company_settings.freezed.dart';
part 'company_settings.g.dart';

@freezed
class CompanySettings with _$CompanySettings {
  const factory CompanySettings({
    required String id,
    @JsonKey(name: 'company_name')      required String companyName,
    @JsonKey(name: 'company_name_en')   String? companyNameEn,
    String? description,
    @JsonKey(name: 'description_en')    String? descriptionEn,
    String? phone,
    String? email,
    String? address,
    String? website,
    @JsonKey(name: 'logo_url')          String? logoUrl,
    @JsonKey(name: 'line_official')     String? lineOfficial,
    @JsonKey(name: 'facebook_url')      String? facebookUrl,
    @JsonKey(name: 'instagram_url')     String? instagramUrl,
    @JsonKey(name: 'bank_name')         String? bankName,
    @JsonKey(name: 'bank_account_number') String? bankAccountNumber,
    @JsonKey(name: 'bank_account_name') String? bankAccountName,
  }) = _CompanySettings;

  factory CompanySettings.fromJson(Map<String, dynamic> json) => _$CompanySettingsFromJson(json);
}

@freezed
class Profile with _$Profile {
  const factory Profile({
    required String id,
    @JsonKey(name: 'full_name')    String? fullName,
    @JsonKey(name: 'avatar_url')   String? avatarUrl,
    String? phone,
    String? email,
    @JsonKey(name: 'fcm_token')    String? fcmToken,
  }) = _Profile;

  factory Profile.fromJson(Map<String, dynamic> json) => _$ProfileFromJson(json);
}
