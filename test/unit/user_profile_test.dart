import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/auth/domain/user_profile.dart';

void main() {
  group('UserProfile Domain Unit Tests', () {
    test('Constructs, serializes toMap and deserializes fromMap', () {
      final now = DateTime(2026, 11, 2, 10, 0, 0);
      final profile = UserProfile(
        uid: 'user_123',
        isAnonymous: false,
        createdAt: now,
        email: 'photographer@shotti.app',
        displayName: 'Shotti Shooter',
        avatarUrl: 'https://cloudinary.com/avatar.jpg',
        bio: 'Street and architecture photographer',
      );

      final map = profile.toMap();
      expect(map['uid'], 'user_123');
      expect(map['is_anonymous'], false);
      expect(map['email'], 'photographer@shotti.app');
      expect(map['display_name'], 'Shotti Shooter');

      final fromMap = UserProfile.fromMap(map);
      expect(fromMap.uid, profile.uid);
      expect(fromMap.isAnonymous, profile.isAnonymous);
      expect(fromMap.email, profile.email);
      expect(fromMap.displayName, profile.displayName);
      expect(fromMap.avatarUrl, profile.avatarUrl);
      expect(fromMap.bio, profile.bio);
    });

    test('effectiveName fallback hierarchy works as specified', () {
      final now = DateTime.now();

      final withName = UserProfile(
        uid: '1',
        isAnonymous: false,
        createdAt: now,
        displayName: 'Lens Master',
      );
      expect(withName.effectiveName, 'Lens Master');

      final withEmail = UserProfile(
        uid: '2',
        isAnonymous: false,
        createdAt: now,
        email: 'lensmaster@gmail.com',
      );
      expect(withEmail.effectiveName, 'lensmaster');

      final anonymous = UserProfile(
        uid: '3',
        isAnonymous: true,
        createdAt: now,
      );
      expect(anonymous.effectiveName, 'Guest Photographer');
    });

    test('copyWith produces updated instance preserving untouched fields', () {
      final now = DateTime.now();
      final original = UserProfile(
        uid: 'uid_abc',
        isAnonymous: true,
        createdAt: now,
      );

      final updated = original.copyWith(
        isAnonymous: false,
        displayName: 'Verified Creator',
      );

      expect(updated.uid, 'uid_abc');
      expect(updated.isAnonymous, false);
      expect(updated.displayName, 'Verified Creator');
      expect(updated.createdAt, now);
    });
  });
}
