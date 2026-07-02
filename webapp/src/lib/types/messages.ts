export interface ConversationModel {
  id: string;
  otherUserId: string;
  otherUserName: string;
  otherAvatarUrl?: string | null;
  lastMessageText?: string | null;
  lastMessageAt?: string | null;
  createdAt: string;
}

export interface DmModel {
  id: string;
  conversationId: string;
  senderId: string;
  content: string;
  createdAt: string;
  isMine: boolean;
}
