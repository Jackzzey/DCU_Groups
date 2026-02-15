import json
from channels.generic.websocket import AsyncWebsocketConsumer
from channels.db import database_sync_to_async
from django_app.models import GroupChat, Message, Membership, User


class ChatConsumer(AsyncWebsocketConsumer):
    async def connect(self):
        self.chat_id = self.scope['url_route']['kwargs']['chat_id']
        self.room_group_name = f'chat_{self.chat_id}'
        self.user = self.scope['user']
        
        if not self.user.is_authenticated:
            await self.close()
            return
        
        is_member = await self.check_membership()
        if not is_member:
            await self.close()
            return
        
        await self.channel_layer.group_add(
            self.room_group_name,
            self.channel_name
        )
        
        await self.accept()
    
    async def disconnect(self, close_code):
        await self.channel_layer.group_discard(
            self.room_group_name,
            self.channel_name
        )
    
    async def receive(self, text_data):
        data = json.loads(text_data)
        message_type = data.get('type', 'message')
        
        if message_type == 'message':
            content = data.get('content', '').strip()
            
            if not content:
                return
            
            message = await self.save_message(content)
            
            await self.channel_layer.group_send(
                self.room_group_name,
                {
                    'type': 'chat_message',
                    'message': {
                        'id': message.id,
                        'content': message.content,
                        'sender': {
                            'firebase_uid': message.sender.firebase_uid,
                            'display_name': message.sender.display_name,
                        },
                        'created_at': message.created_at.isoformat(),
                    }
                }
            )
        
        elif message_type == 'typing':
            await self.channel_layer.group_send(
                self.room_group_name,
                {
                    'type': 'user_typing',
                    'user': {
                        'firebase_uid': self.user.firebase_uid,
                        'display_name': self.user.display_name,
                    }
                }
            )
    
    async def chat_message(self, event):
        await self.send(text_data=json.dumps({
            'type': 'message',
            'message': event['message']
        }))
    
    async def user_typing(self, event):
        if event['user']['firebase_uid'] != self.user.firebase_uid:
            await self.send(text_data=json.dumps({
                'type': 'typing',
                'user': event['user']
            }))
    
    @database_sync_to_async
    def check_membership(self):
        try:
            chat = GroupChat.objects.get(id=self.chat_id)
            return Membership.objects.filter(
                user=self.user,
                group=chat.group
            ).exists()
        except GroupChat.DoesNotExist:
            return False
    
    @database_sync_to_async
    def save_message(self, content):
        chat = GroupChat.objects.get(id=self.chat_id)
        message = Message.objects.create(
            chat=chat,
            sender=self.user,
            content=content
        )
        return message