import React, { useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { formatDistanceToNow } from 'date-fns';
import { MessagingService } from '@/lib/services/messaging';
import { ConversationModel } from '@/lib/types';
import { supabase } from '@/lib/supabase';
import NewMessageDialog from './NewMessageDialog';
import { MessageSquareMore, PlusIcon, Search } from 'lucide-react';

interface Props {
  currentUserId: string | null;
}

export default function ConversationsList({ currentUserId }: Props) {
  const [conversations, setConversations] = useState<ConversationModel[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [isNewMessageOpen, setIsNewMessageOpen] = useState(false);
  const [query, setQuery] = useState('');
  const pathname = usePathname();

  const messagingService = useMemo(() => {
    return currentUserId ? new MessagingService(currentUserId) : null;
  }, [currentUserId]);

  useEffect(() => {
    if (!messagingService) {
      setTimeout(() => setIsLoading(false), 0);
      return;
    }

    const loadConversations = async () => {
      const data = await messagingService.getConversations();
      setConversations(data);
      setIsLoading(false);
    };

    void loadConversations();

    const channel = supabase
      .channel('conversations_list')
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'conversations' },
        () => {
          void loadConversations();
        }
      )
      .subscribe();

    return () => {
      supabase.removeChannel(channel);
    };
  }, [messagingService]);

  const getInitials = (name: string) => {
    const parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return `${parts[0][0]}${parts[1][0]}`.toUpperCase();
    }
    return name ? name[0].toUpperCase() : '?';
  };

  const filteredConversations = useMemo(() => {
    const normalizedQuery = query.trim().toLowerCase();

    if (!normalizedQuery) {
      return conversations;
    }

    return conversations.filter((conversation) => {
      const haystack = [
        conversation.otherUserName,
        conversation.lastMessageText ?? '',
      ]
        .join(' ')
        .toLowerCase();

      return haystack.includes(normalizedQuery);
    });
  }, [conversations, query]);

  if (!currentUserId) {
    return (
      <div className="dm-empty">
        <p className="dm-empty-subtitle">Please log in to view messages.</p>
      </div>
    );
  }

  return (
    <>
      <div className="dm-header">
        <div className="dm-header-copy">
          <p className="dm-overline">Inbox</p>
          <div className="dm-header-title-row">
            <h2>Messages</h2>
            {!isLoading && conversations.length > 0 ? (
              <span className="dm-count-pill">{conversations.length}</span>
            ) : null}
          </div>
          <p className="dm-header-subtitle">Keep track of conversations and jump back in quickly.</p>
        </div>

        <button
          onClick={() => setIsNewMessageOpen(true)}
          className="dm-icon-btn"
          aria-label="Start a new message"
        >
          <PlusIcon size={20} />
        </button>
      </div>

      <div className="dm-search-shell">
        <Search size={16} />
        <input
          type="search"
          value={query}
          onChange={(event) => setQuery(event.target.value)}
          placeholder="Search conversations"
          aria-label="Search conversations"
        />
      </div>

      <div className="dm-list">
        {isLoading ? (
          <div className="dm-loader">
            <div className="dm-spinner"></div>
          </div>
        ) : conversations.length === 0 ? (
          <div className="dm-empty">
            <div className="dm-empty-icon">
              <MessageSquareMore size={28} strokeWidth={1.8} />
            </div>
            <p className="dm-empty-title">No conversations yet</p>
            <p className="dm-empty-subtitle">Start your first chat with the compose button above.</p>
          </div>
        ) : filteredConversations.length === 0 ? (
          <div className="dm-empty">
            <div className="dm-empty-icon">
              <Search size={24} strokeWidth={1.8} />
            </div>
            <p className="dm-empty-title">No matches found</p>
            <p className="dm-empty-subtitle">Try a different name or keyword from the conversation preview.</p>
          </div>
        ) : (
          <div className="dm-convo-stack">
            {filteredConversations.map((convo) => {
              const isActive = pathname === `/messages/${convo.id}`;
              const previewText = convo.lastMessageText || 'Say hello to start the conversation';
              
              return (
                <Link
                  key={convo.id}
                  href={`/messages/${convo.id}`}
                  className={`dm-convo-item ${isActive ? 'active' : ''}`}
                >
                  <div className="dm-avatar">
                    {convo.otherAvatarUrl ? (
                      <img src={convo.otherAvatarUrl} alt={convo.otherUserName} />
                    ) : (
                      getInitials(convo.otherUserName)
                    )}
                  </div>
                  <div className="dm-convo-info">
                    <div className="dm-convo-header">
                      <div className="dm-convo-name-row">
                        <h3 className="dm-convo-name">{convo.otherUserName}</h3>
                        <span className="dm-convo-status">Direct message</span>
                      </div>
                      {convo.lastMessageAt && (
                        <span className="dm-convo-time">
                          {formatDistanceToNow(new Date(convo.lastMessageAt), { addSuffix: true })}
                        </span>
                      )}
                    </div>
                    <p className="dm-convo-msg">{previewText}</p>
                  </div>
                </Link>
              );
            })}
          </div>
        )}
      </div>

      <NewMessageDialog
        isOpen={isNewMessageOpen}
        onClose={() => setIsNewMessageOpen(false)}
        currentUserId={currentUserId}
      />
    </>
  );
}
