'use client';

import { useAuth } from '@/lib/auth';
import { MessageSquareMore, Sparkles, Search } from 'lucide-react';

export default function MessagesIndex() {
  const { user } = useAuth();

  return (
    <div className="dm-empty dm-empty-state">
      <div className="dm-empty-icon">
        <MessageSquareMore size={30} strokeWidth={1.8} />
      </div>

      <p className="dm-empty-eyebrow">Direct messages</p>
      <p className="dm-empty-title">Your inbox is ready</p>

      {!user ? (
        <p className="dm-empty-subtitle">
          Sign in to view conversations, reply to creators, and keep chats going across devices.
        </p>
      ) : (
        <p className="dm-empty-subtitle">
          Pick a conversation from the left or start a new one to jump straight into the thread view.
        </p>
      )}

      <div className="dm-empty-highlights">
        <div className="dm-empty-highlight">
          <Sparkles size={16} />
          <span>Cleaner threads with date grouping</span>
        </div>
        <div className="dm-empty-highlight">
          <Search size={16} />
          <span>Search chats faster from the inbox</span>
        </div>
      </div>
    </div>
  );
}
