import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the last selected tab and the active pet on the phone
/// with SharedPreferences, so the app opens where the user left it
///
/// Both keys contain the user id, so another user on the same phone
/// never gets this user's tab or pet
/// Saving is best effort: if the storage fails or holds broken data,
/// the app simply starts from the first tab and the first pet
class LastSelectionService {
  static String tabKey(String uid) => 'lastTab_$uid';
  static String activePetKey(String uid) => 'activePetId_$uid';

  /// The saved tab index of this user, or 0 if it is missing,
  /// broken or out of range
  Future<int> loadTab(String uid, int tabCount) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.get(tabKey(uid));
      if (value is int && value >= 0 && value < tabCount) return value;
    } catch (_) {
      // Storage could not be read: start from the first tab
    }
    return 0;
  }

  Future<void> saveTab(String uid, int index) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(tabKey(uid), index);
    } catch (_) {
      // Best effort
    }
  }

  /// The saved active pet id of this user, or null if there is none
  Future<String?> loadActivePetId(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.get(activePetKey(uid));
      if (value is String && value.isNotEmpty) return value;
    } catch (_) {
      // Storage could not be read: the first pet is used
    }
    return null;
  }

  Future<void> saveActivePetId(String uid, String petId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(activePetKey(uid), petId);
    } catch (_) {
      // Best effort
    }
  }

  /// Removes the saved active pet of this user (on sign out)
  Future<void> clearActivePetId(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(activePetKey(uid));
    } catch (_) {
      // Best effort
    }
  }
}