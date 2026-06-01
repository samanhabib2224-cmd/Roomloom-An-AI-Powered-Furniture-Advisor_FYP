// ignore_for_file: unnecessary_type_check

import 'dart:io' show File;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:roomloom/models/profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path/path.dart' as path;

class ProfileProvider with ChangeNotifier {
  final SupabaseClient supabase;
  Profile? _profile;

  ProfileProvider({required this.supabase});

  Profile? get profile => _profile;

  Future<void> fetchProfile() async {
    try {
      final user = supabase.auth.currentUser;
      debugPrint('[ProfileProvider] fetchProfile - user: ${user?.id}');
      if (user == null) {
        _profile = null;
        notifyListeners();
        return;
      }
      final profileData = await supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .limit(50)
          .maybeSingle();
      debugPrint('[ProfileProvider] fetchProfile - raw: $profileData');
      if (profileData != null && profileData is Map<String, dynamic>) {
        _profile = Profile.fromMap(profileData);
      } else {
        _profile = null;
      }
      notifyListeners();
    } catch (e, st) {
      debugPrint('[ProfileProvider] fetchProfile error: $e\n$st');
    }
  }

  /// Mobile/Desktop: call this with a dart:io File
  Future<bool> uploadProfileImageFile(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final originalName = path.basename(file.path);
      return await uploadProfileImageBytes(bytes, originalName);
    } catch (e, st) {
      debugPrint(
        '[ProfileProvider] uploadProfileImageFile error reading file: $e\n$st',
      );
      return false;
    }
  }

  /// Web (or bytes-based) upload entrypoint.
  /// originalName should include extension if possible (e.g., picked.name).
  Future<bool> uploadProfileImageBytes(
    Uint8List bytes,
    String originalName,
  ) async {
    final user = supabase.auth.currentUser;
    debugPrint(
      '[ProfileProvider] uploadProfileImageBytes start - user: ${user?.id}',
    );
    if (user == null) {
      debugPrint('[ProfileProvider] no auth user');
      return false;
    }

    try {
      // derive extension from originalName; fallback to .jpg
      String ext = path.extension(originalName);
      if (ext.isEmpty) ext = '.jpg';
      final fileName =
          '${user.id}/avatar_${DateTime.now().millisecondsSinceEpoch}$ext';

      debugPrint(
        '[ProfileProvider] uploading fileName: $fileName, bytes:${bytes.length}',
      );

      // Use uploadBinary (works for mobile & web)
      await supabase.storage
          .from('avatars')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: const FileOptions(upsert: true),
          );

      // public URL (string)
      final publicUrl = supabase.storage.from('avatars').getPublicUrl(fileName);
      debugPrint('[ProfileProvider] publicUrl: $publicUrl');

      // update profiles table and fetch updated record
      final updated = await supabase
          .from('profiles')
          .update({'profile_image': publicUrl})
          .eq('id', user.id)
          .select()
          .limit(50)
          .maybeSingle();

      debugPrint('[ProfileProvider] profile update response: $updated');

      if (updated != null && updated is Map<String, dynamic>) {
        _profile = Profile.fromMap(updated);
        notifyListeners();
        return true;
      } else {
        debugPrint(
          '[ProfileProvider] profile update returned null or not a map',
        );
        return false;
      }
    } catch (e, st) {
      debugPrint('[ProfileProvider] uploadProfileImageBytes error: $e\n$st');
      return false;
    }
  }

  /// Remove image (works same as before)
  Future<bool> removeProfileImage() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return false;

      final currentImageUrl = _profile?.profileImage;
      debugPrint(
        '[ProfileProvider] removeProfileImage currentUrl: $currentImageUrl',
      );

      if (currentImageUrl != null && currentImageUrl.isNotEmpty) {
        final segments = Uri.parse(currentImageUrl).pathSegments;
        if (segments.isNotEmpty) {
          final fileName = segments.last;
          debugPrint('[ProfileProvider] removing fileName: $fileName');
          await supabase.storage.from('avatars').remove([fileName]);
        }
      }

      final updated = await supabase
          .from('profiles')
          .update({'profile_image': null})
          .eq('id', user.id)
          .select()
          .limit(50)
          .maybeSingle();

      debugPrint('[ProfileProvider] profile null update response: $updated');

      if (updated != null) {
        _profile = Profile.fromMap(updated);
        notifyListeners();
        return true;
      }
    } catch (e, st) {
      debugPrint('[ProfileProvider] removeProfileImage error: $e\n$st');
    }
    return false;
  }
}
