import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/friends/domain/friendship.dart';

void main() {
  group('Friendship Domain Unit Tests', () {
    test('Constructs, serializes toMap, and deserializes fromMap', () {
      final now = DateTime(2026, 11, 2, 11, 0, 0);
      final friendship = Friendship(
        id: 'rel_userA_userB',
        senderId: 'userA',
        senderDisplayName: 'Sender Artist',
        receiverId: 'userB',
        receiverDisplayName: 'Receiver Photographer',
        status: FriendshipStatus.pending,
        createdAt: now,
        updatedAt: now,
      );

      final map = friendship.toMap();
      expect(map['id'], 'rel_userA_userB');
      expect(map['sender_id'], 'userA');
      expect(map['receiver_id'], 'userB');
      expect(map['status'], 'pending');

      final fromMap = Friendship.fromMap(map, docId: 'rel_userA_userB');
      expect(fromMap.id, friendship.id);
      expect(fromMap.senderId, friendship.senderId);
      expect(fromMap.receiverId, friendship.receiverId);
      expect(fromMap.status, FriendshipStatus.pending);
      expect(fromMap.isPending, isTrue);
      expect(fromMap.isAccepted, isFalse);
    });

    test('Status transitions and helper getters work correctly', () {
      final now = DateTime.now();
      final f = Friendship(
        id: 'f1',
        senderId: 'u1',
        senderDisplayName: 'User 1',
        receiverId: 'u2',
        receiverDisplayName: 'User 2',
        status: FriendshipStatus.accepted,
        createdAt: now,
        updatedAt: now,
      );

      expect(f.isAccepted, isTrue);
      expect(f.isPending, isFalse);
      expect(f.isBlocked, isFalse);

      final blocked = f.copyWith(status: FriendshipStatus.blocked);
      expect(blocked.isBlocked, isTrue);
      expect(blocked.isAccepted, isFalse);
    });

    test('Equality and hash code are based on relationship identity', () {
      final now = DateTime(2026, 11, 2);
      final a = Friendship(
        id: 'f1',
        senderId: 'u1',
        senderDisplayName: 'U1',
        receiverId: 'u2',
        receiverDisplayName: 'U2',
        status: FriendshipStatus.accepted,
        createdAt: now,
        updatedAt: now,
      );

      final b = Friendship(
        id: 'f1',
        senderId: 'u1',
        senderDisplayName: 'U1',
        receiverId: 'u2',
        receiverDisplayName: 'U2',
        status: FriendshipStatus.accepted,
        createdAt: now,
        updatedAt: now,
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });
  });
}
