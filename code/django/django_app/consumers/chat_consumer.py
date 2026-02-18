<<<<<<< HEAD
import json
import logging
from channels.generic.websocket import AsyncWebsocketConsumer
from channels.db import database_sync_to_async
from django_app.models import GroupChat, Message, Membership

logger = logging.getLogger(__name__)

class ChatConsumer(AsyncWebsocketConsumer):
    async def connect(self):
        self.chat_id = self.scope['url_route']['kwargs']['chat_id']
        self.room_group_name = f'chat_{self.chat_id}'
        self.user = self.scope['user']
        
        logger.info(f"Connecting: User {self.user} to Chat {self.chat_id}")
        
        if not self.user.is_authenticated:
            logger.warning(f"Connection rejected: User is not authenticated")
            await self.close()
            return
        
        is_member = await self.check_membership()
        if not is_member:
            logger.warning(f"Connection rejected: User {self.user.id} is not a member of Chat {self.chat_id}")
            await self.close()
            return
        
        await self.channel_layer.group_add(
            self.room_group_name,
            self.channel_name
        )
        
        await self.accept()
        logger.info(f"Connection accepted: User {self.user.id} joined {self.room_group_name}")
    
    async def disconnect(self, close_code):
        logger.info(f"Disconnecting: User {self.user} from Chat {self.chat_id} with code {close_code}")
        await self.channel_layer.group_discard(
            self.room_group_name,
            self.channel_name
        )
    
    async def receive(self, text_data):
        logger.debug(f"Raw data received from {self.user.id}: {text_data}")
        
        try:
            data = json.loads(text_data)
        except json.JSONDecodeError as e:
            logger.error(f"Invalid JSON received from User {self.user.id}: {e}")
            return

        message_type = data.get('type', 'message')
        
        if message_type == 'message':
            content = data.get('content', '').strip()
            if not content:
                logger.debug(f"Empty message received from User {self.user.id} - ignoring")
                return
            
            logger.info(f"Message received from {self.user.id}: {content[:20]}...")
            message = await self.save_message(content)
            
            await self.channel_layer.group_send(
                self.room_group_name,
                {
                    'type': 'chat_message',
                    'message': {
                        'id': message.id,
                        'content': message.content,
                        'sender': self.user.firebase_uid, 
                        'sender_name': self.user.display_name,
                        'created_at': message.created_at.isoformat(),
                    }
                }
            )
        
        elif message_type == 'typing':
            logger.debug(f"Typing indicator from User {self.user.id}")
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
        logger.debug(f"Sending message to WebSocket for User {self.user.id}")
        await self.send(text_data=json.dumps({
            'type': 'message',
            'message': event['message']
        }))
    
    async def user_typing(self, event):
        if event['user']['firebase_uid'] != self.user.firebase_uid:
            logger.debug(f"Forwarding typing notification to User {self.user.id}")
            await self.send(text_data=json.dumps({
                'type': 'typing',
                'user': event['user']
            }))
    
    @database_sync_to_async
    def check_membership(self):
        try:
            try:
                chat = GroupChat.objects.get(id=self.chat_id)
            except GroupChat.DoesNotExist:
                from django_app.models import Group
                group = Group.objects.get(id=self.chat_id)
                chat, created = GroupChat.objects.get_or_create(group=group)
                if created:
                    logger.info(f"Auto-created GroupChat {chat.id} for group {group.id}")
            
            return Membership.objects.filter(
                user=self.user,
                group=chat.group
            ).exists()
        except Exception as e:
            logger.error(f"Membership check failed: {e}", exc_info=True)
            return False

    @database_sync_to_async
    def save_message(self, content):
        try:
            try:
                chat = GroupChat.objects.get(id=self.chat_id)
            except GroupChat.DoesNotExist:
                from django_app.models import Group
                group = Group.objects.get(id=self.chat_id)
                chat, created = GroupChat.objects.get_or_create(group=group)
                if created:
                    logger.info(f"Auto-created GroupChat {chat.id} for group {group.id}")
            
            message = Message.objects.create(
                chat=chat,
                sender=self.user,
                content=content
            )
            return message
        except Exception as e:
            logger.error(f"Failed to save message to DB: {e}", exc_info=True)
=======
import json
import logging
from channels.generic.websocket import AsyncWebsocketConsumer
from channels.db import database_sync_to_async
from django_app.models import GroupChat, Message, Membership

logger = logging.getLogger(__name__)

class ChatConsumer(AsyncWebsocketConsumer):
    async def connect(self):
        self.chat_id = self.scope['url_route']['kwargs']['chat_id']
        self.room_group_name = f'chat_{self.chat_id}'
        self.user = self.scope['user']
        
        logger.info(f"Connecting: User {self.user} to Chat {self.chat_id}")
        
        if not self.user.is_authenticated:
            logger.warning(f"Connection rejected: User is not authenticated")
            await self.close()
            return
        
        is_member = await self.check_membership()
        if not is_member:
            logger.warning(f"Connection rejected: User {self.user.id} is not a member of Chat {self.chat_id}")
            await self.close()
            return
        
        await self.channel_layer.group_add(
            self.room_group_name,
            self.channel_name
        )
        
        await self.accept()
        logger.info(f"Connection accepted: User {self.user.id} joined {self.room_group_name}")
    
    async def disconnect(self, close_code):
        logger.info(f"Disconnecting: User {getattr(self, 'user', None)} from Chat {getattr(self, 'chat_id', None)} with code {close_code}")
        if hasattr(self, 'room_group_name'):
            await self.channel_layer.group_discard(
                self.room_group_name,
                self.channel_name
            )
    
    async def receive(self, text_data):
        logger.debug(f"Raw data received from {self.user.id}: {text_data}")
        
        try:
            data = json.loads(text_data)
        except json.JSONDecodeError as e:
            logger.error(f"Invalid JSON received from User {self.user.id}: {e}")
            return

        message_type = data.get('type', 'message')
        
        if message_type == 'message':
            content = data.get('content', '').strip()
            if not content:
                logger.debug(f"Empty message received from User {self.user.id} - ignoring")
                return
            
            logger.info(f"Message received from {self.user.id}: {content[:20]}...")
            message = await self.save_message(content)
            
            await self.channel_layer.group_send(
                self.room_group_name,
                {
                    'type': 'chat_message',
                    'message': {
                        'id': message.id,
                        'content': message.content,
                        'sender': self.user.firebase_uid, 
                        'sender_name': self.user.display_name,
                        'created_at': message.created_at.isoformat(),
                    }
                }
            )
        
        elif message_type == 'typing':
            logger.debug(f"Typing indicator from User {self.user.id}")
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
        logger.debug(f"Sending message to WebSocket for User {self.user.id}")
        await self.send(text_data=json.dumps({
            'type': 'message',
            'message': event['message']
        }))
    
    async def user_typing(self, event):
        if event['user']['firebase_uid'] != self.user.firebase_uid:
            logger.debug(f"Forwarding typing notification to User {self.user.id}")
            await self.send(text_data=json.dumps({
                'type': 'typing',
                'user': event['user']
            }))
    
    @database_sync_to_async
    def check_membership(self):
        try:
            try:
                chat = GroupChat.objects.get(id=self.chat_id)
            except GroupChat.DoesNotExist:
                from django_app.models import Group
                group = Group.objects.get(id=self.chat_id)
                chat, created = GroupChat.objects.get_or_create(group=group)
                if created:
                    logger.info(f"Auto-created GroupChat {chat.id} for group {group.id}")
            
            return Membership.objects.filter(
                user=self.user,
                group=chat.group
            ).exists()
        except Exception as e:
            logger.error(f"Membership check failed: {e}", exc_info=True)
            return False

    @database_sync_to_async
    def save_message(self, content):
        try:
            try:
                chat = GroupChat.objects.get(id=self.chat_id)
            except GroupChat.DoesNotExist:
                from django_app.models import Group
                group = Group.objects.get(id=self.chat_id)
                chat, created = GroupChat.objects.get_or_create(group=group)
                if created:
                    logger.info(f"Auto-created GroupChat {chat.id} for group {group.id}")
            
            message = Message.objects.create(
                chat=chat,
                sender=self.user,
                content=content
            )
            return message
        except Exception as e:
            logger.error(f"Failed to save message to DB: {e}", exc_info=True)
>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
            raise e