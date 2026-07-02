'use client';

import { useAuth } from '@/lib/auth';
import ChatWindow from '@/components/messages/ChatWindow';
import { useParams } from 'next/navigation';

export default function MessageChatPage() {
  const { user } = useAuth();
  const params = useParams();
  const id = params?.id as string;

  if (!user) {
    return (
      <div className="dm-chat-page dm-empty">
        <p className="dm-empty-title">Sign in to open this conversation</p>
        <p className="dm-empty-subtitle">
          Please sign in to view this conversation.
        </p>
      </div>
    );
  }

  return (
    <div className="dm-chat-page">
      <ChatWindow conversationId={id} currentUserId={user.id} />
    </div>
  );
}
