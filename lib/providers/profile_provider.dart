import 'package:flutter/material.dart';
import '../models/profile.dart';
import '../services/database_service.dart';

class ProfileProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  List<Profile> _profiles = [];

  List<Profile> get profiles => _profiles;
  List<Profile> get sortedProfiles {
    final sorted = List<Profile>.from(_profiles);
    sorted.sort((a, b) {
      if (a.isFavorite && !b.isFavorite) return -1;
      if (!a.isFavorite && b.isFavorite) return 1;
      return b.createdAt.compareTo(a.createdAt);
    });
    return sorted;
  }

  Future<void> loadProfiles() async {
    _profiles = await _db.getProfiles();
    notifyListeners();
  }

  Future<void> addProfile(Profile profile) async {
    final id = await _db.insertProfile(profile);
    _profiles.add(Profile(
      id: id,
      name: profile.name,
      members: profile.members,
      isFavorite: profile.isFavorite,
      createdAt: profile.createdAt,
    ));
    notifyListeners();
  }

  Future<void> updateProfile(Profile profile) async {
    await _db.updateProfile(profile);
    final index = _profiles.indexWhere((p) => p.id == profile.id);
    if (index >= 0) {
      _profiles[index] = profile;
      notifyListeners();
    }
  }

  Future<void> deleteProfile(int id) async {
    await _db.deleteProfile(id);
    _profiles.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  Future<void> toggleFavorite(Profile profile) async {
    final updated = profile.copyWith(isFavorite: !profile.isFavorite);
    await _db.updateProfile(updated);
    final index = _profiles.indexWhere((p) => p.id == profile.id);
    if (index >= 0) {
      _profiles[index] = updated;
      notifyListeners();
    }
  }
}
