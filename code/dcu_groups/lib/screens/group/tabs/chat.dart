import 'package:flutter/material.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';

class ChatTab extends StatelessWidget {
  final Group group;
  final InMemoryChatController controller;

  const ChatTab({super.key, required this.group, required this.controller});

  @override
  Widget build(BuildContext context) {
    final String myId = Auth.serverUser?.firebaseUid.toString() ?? "user1";

    return Chat(
      chatController: controller,
      currentUserId: myId,
      onMessageSend: (text) {
        // TODO: Integrate with your backend API here
        controller.insertMessage(
          TextMessage(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            authorId: myId, //firebaseuid
            createdAt: DateTime.now().toUtc(),
            text: text,
          ),
        );
      },
      resolveUser: (String id) async {
        if (id == myId) {
          return User(
            id: myId,
            name: Auth.serverUser?.displayName ?? "Me",
            imageSource:
                "https://ui-avatars.com/api/?name=${Auth.serverUser?.displayName}",
          );
        }
        final member = group.members.firstWhere(
          (m) => m.userId.toString() == id,
          orElse: () => group.members.first,
        );

        return User(
          id: id,
          name: member.userDisplayName,
          imageSource:
              "https://ui-avatars.com/api/?name=${member.userDisplayName}",
        );
      },
      theme: ChatTheme.fromThemeData(Theme.of(context)),
    );
  }
}
