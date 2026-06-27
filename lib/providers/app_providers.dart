import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;
import '../core/constants.dart';

// ─── SharedPreferences ────────────────────────────────────────────────────────
final sharedPreferencesProvider = FutureProvider<SharedPreferences>((ref) {
  return SharedPreferences.getInstance();
});

// ─── Onboarding ───────────────────────────────────────────────────────────────
final isOnboardedProvider = Provider<bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return prefs.whenOrNull(data: (p) => p.getBool(kPrefOnboardingDone) ?? false) ?? false;
});

// ─── Device ID ────────────────────────────────────────────────────────────────
final deviceIdProvider = FutureProvider<String>((ref) async {
  final prefs = await ref.watch(sharedPreferencesProvider.future);
  final saved = prefs.getString(kPrefDeviceId);
  if (saved != null && saved.isNotEmpty) return saved;

  final deviceInfo = DeviceInfoPlugin();
  String id;
  try {
    final android = await deviceInfo.androidInfo;
    id = android.id;
  } catch (_) {
    id = DateTime.now().millisecondsSinceEpoch.toString();
  }

  await prefs.setString(kPrefDeviceId, id);
  return id;
});

// ─── User Profile ─────────────────────────────────────────────────────────────
class UserProfile {
  final String gender;
  final bool showGender;
  final List<String> aboutTags;
  final List<String> interestTags;
  final List<String> lookingForTags;

  const UserProfile({
    this.gender = 'Prefer not to say',
    this.showGender = false,
    this.aboutTags = const [],
    this.interestTags = const [],
    this.lookingForTags = const [],
  });

  UserProfile copyWith({
    String? gender,
    bool? showGender,
    List<String>? aboutTags,
    List<String>? interestTags,
    List<String>? lookingForTags,
  }) {
    return UserProfile(
      gender: gender ?? this.gender,
      showGender: showGender ?? this.showGender,
      aboutTags: aboutTags ?? this.aboutTags,
      interestTags: interestTags ?? this.interestTags,
      lookingForTags: lookingForTags ?? this.lookingForTags,
    );
  }

  Map<String, dynamic> toJson() => {
        'gender': gender,
        'showGender': showGender,
        'aboutTags': aboutTags,
        'interestTags': interestTags,
        'lookingForTags': lookingForTags,
      };
}

class UserProfileNotifier extends Notifier<UserProfile> {
  @override
  UserProfile build() {
    _loadFromPrefs();
    return const UserProfile();
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    state = UserProfile(
      gender: prefs.getString(kPrefGender) ?? 'Prefer not to say',
      showGender: prefs.getBool(kPrefShowGender) ?? false,
      aboutTags: _decodeList(prefs.getString(kPrefAboutTags)),
      interestTags: _decodeList(prefs.getString(kPrefInterestTags)),
      lookingForTags: _decodeList(prefs.getString(kPrefLookingForTags)),
    );
  }

  List<String> _decodeList(String? json) {
    if (json == null || json.isEmpty) return [];
    try {
      return List<String>.from(jsonDecode(json));
    } catch (_) {
      return [];
    }
  }

  /// Update profile in memory, SharedPreferences, and Firestore (via server API).
  Future<void> update(UserProfile profile) async {
    state = profile;

    // Write to SharedPreferences
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(kPrefGender, profile.gender);
    await prefs.setBool(kPrefShowGender, profile.showGender);
    await prefs.setString(kPrefAboutTags, jsonEncode(profile.aboutTags));
    await prefs.setString(kPrefInterestTags, jsonEncode(profile.interestTags));
    await prefs.setString(kPrefLookingForTags, jsonEncode(profile.lookingForTags));

    // Sync to Firestore via server REST API (Fix 2)
    _syncToFirestore(profile);
  }

  /// Fire-and-forget Firestore sync — never blocks the UI.
  Future<void> _syncToFirestore(UserProfile profile) async {
    try {
      final deviceId = await ref.read(deviceIdProvider.future);
      final response = await http.post(
        Uri.parse('$kServerUrl/api/user/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'deviceId': deviceId,
          ...profile.toJson(),
        }),
      );
      if (response.statusCode == 200) {
        debugPrint('[UserProfile] Firestore sync OK');
      } else {
        debugPrint('[UserProfile] Firestore sync HTTP ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[UserProfile] Firestore sync failed (offline?): $e');
    }
  }

  /// Load profile from Firestore and update local state + prefs.
  /// Call this on Settings screen load and Home screen load. (Fix 2)
  Future<void> loadFromFirestore() async {
    try {
      final deviceId = await ref.read(deviceIdProvider.future);
      final response = await http.get(
        Uri.parse('$kServerUrl/api/user/$deviceId/profile'),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final firestoreProfile = UserProfile(
          gender:         data['gender']         as String? ?? 'Prefer not to say',
          showGender:     data['showGender']      as bool?   ?? false,
          aboutTags:      List<String>.from((data['aboutTags']      as List?) ?? []),
          interestTags:   List<String>.from((data['interestTags']   as List?) ?? []),
          lookingForTags: List<String>.from((data['lookingForTags'] as List?) ?? []),
        );

        // Only update if Firestore has non-empty data (prefer Firestore over stale prefs)
        final hasData = firestoreProfile.aboutTags.isNotEmpty ||
            firestoreProfile.interestTags.isNotEmpty ||
            firestoreProfile.lookingForTags.isNotEmpty ||
            firestoreProfile.gender != 'Prefer not to say';

        if (hasData) {
          state = firestoreProfile;
          // Keep prefs in sync
          final prefs = await ref.read(sharedPreferencesProvider.future);
          await prefs.setString(kPrefGender, firestoreProfile.gender);
          await prefs.setBool(kPrefShowGender, firestoreProfile.showGender);
          await prefs.setString(kPrefAboutTags, jsonEncode(firestoreProfile.aboutTags));
          await prefs.setString(kPrefInterestTags, jsonEncode(firestoreProfile.interestTags));
          await prefs.setString(kPrefLookingForTags, jsonEncode(firestoreProfile.lookingForTags));
          debugPrint('[UserProfile] Loaded from Firestore OK');
        }
      }
    } catch (e) {
      debugPrint('[UserProfile] Firestore load failed (offline?): $e');
    }
  }

  Future<void> setOnboardingDone() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setBool(kPrefOnboardingDone, true);
  }
}

final userProfileProvider = NotifierProvider<UserProfileNotifier, UserProfile>(
  UserProfileNotifier.new,
);

// ─── Reputation ───────────────────────────────────────────────────────────────
class ReputationData {
  final String? ratingAvg;
  final int ratingCount;
  final String vibeScore; // 'trusted' | 'neutral' | 'flagged'
  final List<Map<String, dynamic>> recentReports;

  const ReputationData({
    this.ratingAvg,
    this.ratingCount = 0,
    this.vibeScore = 'neutral',
    this.recentReports = const [],
  });
}

final reputationProvider = StateProvider<ReputationData>((ref) {
  return const ReputationData();
});
