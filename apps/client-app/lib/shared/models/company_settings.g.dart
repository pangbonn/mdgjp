// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'company_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CompanySettingsImpl _$$CompanySettingsImplFromJson(
  Map<String, dynamic> json,
) => _$CompanySettingsImpl(
  id: json['id'] as String,
  companyName: json['company_name'] as String,
  companyNameEn: json['company_name_en'] as String?,
  description: json['description'] as String?,
  descriptionEn: json['description_en'] as String?,
  phone: json['phone'] as String?,
  email: json['email'] as String?,
  address: json['address'] as String?,
  website: json['website'] as String?,
  logoUrl: json['logo_url'] as String?,
  lineOfficial: json['line_official'] as String?,
  facebookUrl: json['facebook_url'] as String?,
  instagramUrl: json['instagram_url'] as String?,
  bankName: json['bank_name'] as String?,
  bankAccountNumber: json['bank_account_number'] as String?,
  bankAccountName: json['bank_account_name'] as String?,
);

Map<String, dynamic> _$$CompanySettingsImplToJson(
  _$CompanySettingsImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'company_name': instance.companyName,
  'company_name_en': instance.companyNameEn,
  'description': instance.description,
  'description_en': instance.descriptionEn,
  'phone': instance.phone,
  'email': instance.email,
  'address': instance.address,
  'website': instance.website,
  'logo_url': instance.logoUrl,
  'line_official': instance.lineOfficial,
  'facebook_url': instance.facebookUrl,
  'instagram_url': instance.instagramUrl,
  'bank_name': instance.bankName,
  'bank_account_number': instance.bankAccountNumber,
  'bank_account_name': instance.bankAccountName,
};

_$ProfileImpl _$$ProfileImplFromJson(Map<String, dynamic> json) =>
    _$ProfileImpl(
      id: json['id'] as String,
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      fcmToken: json['fcm_token'] as String?,
    );

Map<String, dynamic> _$$ProfileImplToJson(_$ProfileImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'full_name': instance.fullName,
      'avatar_url': instance.avatarUrl,
      'phone': instance.phone,
      'email': instance.email,
      'fcm_token': instance.fcmToken,
    };
