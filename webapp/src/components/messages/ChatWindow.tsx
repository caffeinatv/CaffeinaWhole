import React, { useEffect, useState, useRef } from 'react';
import { MessagingService } from '@/lib/services/messaging';
import { DmModel } from '@/lib/types';
import { supabase } from '@/lib/supabase';
import { ArrowLeft, Send } from 'lucide-react';
import { format, isSameDay, isToday, isYesterday } from 'date-fns';
import { useRouter } from 'next/navigation';

interface Props {
  conversationId: string;
  currentUserId: string;
}

export default function ChatWindow({ conversationId, currentUserId }: Props) {
  const [messages, setMessages] = useState<DmModel[]>([]);
  const [newMessage, setNewMessage] = useState('');
  const [isLoading, setIsLoading] = useState(true);
  const [isSending, setIsSending] = useState(false);
  const [sendError, setSendError] = useState<string | null>(null);
  const [otherUser, setOtherUser] = useState<{ name: string; avatar?: string | null }>({ name: 'Chat' });
  
  const bottomRef = useRef<HTMLDivElement>(null);
  const textareaRef = useRef<HTMLTextAreaElement>(null);
  const router = useRouter();
  
  const messagingService = React.useMemo(() => {
    return new MessagingService(currentUserId);
  }, [currentUserId]);

  // Scroll to bottom helper
  const scrollToBottom = () => {
    bottomRef.current?.scrollIntoView({ behavior: 'smooth' });
  };

  useEffect(() => {
    if (!textareaRef.current) {
      return;
    }

    textareaRef.current.style.height = '0px';
    textareaRef.current.style.height = `${Math.min(textareaRef.current.scrollHeight, 140)}px`;
  }, [newMessage]);

  useEffect(() => {
    // 1. Fetch initial data
    const loadChat = async () => {
      setIsLoading(true);
      // Get conversation details for the header
      const { data: convData } = await supabase
        .from('conversations')
        .select('*')
        .eq('id', conversationId)
        .single();
        
      if (convData) {
        const otherId = convData.user_one === currentUserId ? convData.user_two : convData.user_one;
        const { data: profile } = await supabase
          .from('profiles')
          .select('display_name, avatar_url')
          .eq('id', otherId)
          .single();
          
        if (profile) {
          setOtherUser({
            name: profile.display_name || 'User',
            avatar: profile.avatar_url
          });
        }
      }

      // Get messages
      const msgs = await messagingService.getMessages(conversationId);
      setMessages(msgs);
      setIsLoading(false);
      setTimeout(scrollToBottom, 100);
    };

    void loadChat();

    // 2. Subscribe to realtime messages
    const channel = supabase
      .channel(`dm:${conversationId}`)
      .on(
        'postgres_changes',
        {
          event: 'INSERT',
          schema: 'public',
          table: 'direct_messages',
          filter: `conversation_id=eq.${conversationId}`,
        },
        (payload: {
          new: {
            id: string;
            conversation_id: string;
            sender_id: string;
            content: string;
            created_at: string;
          };
        }) => {
          const newRecord = payload.new;
          // Only add if it's not ours (we add ours optimistically)
          if (newRecord.sender_id !== currentUserId) {
            setMessages((prev) => [
              ...prev,
              {
                id: newRecord.id,
                conversationId: newRecord.conversation_id,
                senderId: newRecord.sender_id,
                content: newRecord.content,
                createdAt: newRecord.created_at,
                isMine: false,
              },
            ]);
            setTimeout(scrollToBottom, 100);
          }
        }
      )
      .subscribe();

    return () => {
      supabase.removeChannel(channel);
    };
  }, [conversationId, currentUserId, messagingService]);

  const handleSend = async (e?: React.FormEvent) => {
    e?.preventDefault();
    const text = newMessage.trim();
    if (!text || isSending) return;

    setSendError(null);
    setNewMessage('');
    setIsSending(true);

    const sentMsg = await messagingService.sendMessage(conversationId, text);
    if (sentMsg) {
      setMessages((prev) => [...prev, sentMsg]);
      setTimeout(scrollToBottom, 50);
    } else {
      setSendError('Message failed to send. Please try again.');
      setNewMessage(text);
    }
    setIsSending(false);
  };

  const formatMessageTime = (dateString: string) => {
    return format(new Date(dateString), 'h:mm a');
  };

  const formatDayLabel = (dateString: string) => {
    const date = new Date(dateString);

    if (isToday(date)) {
      return 'Today';
    }

    if (isYesterday(date)) {
      return 'Yesterday';
    }

    return format(date, 'EEEE, MMM d');
  };

  if (isLoading) {
    return (
      <div className="dm-loader dm-chat-page">
        <div className="dm-spinner"></div>
      </div>
    );
  }

  return (
    <div className="dm-chat-shell">
      <div className="dm-chat-header">
        <button
          type="button"
          className="dm-chat-back"
          onClick={() => router.push('/messages')}
          aria-label="Back to messages"
        >
          <ArrowLeft size={18} />
        </button>

        <div className="dm-chat-header-info">
          <div className="dm-avatar dm-avatar-sm">
            {otherUser.avatar ? (
              <img src={otherUser.avatar} alt={otherUser.name} />
            ) : (
              otherUser.name.charAt(0).toUpperCase()
            )}
          </div>
          <div>
            <h2 className="dm-chat-title">{otherUser.name}</h2>
            <p className="dm-chat-subtitle">Direct conversation</p>
          </div>
        </div>
      </div>

      <div className="dm-chat-messages">
        {messages.length === 0 ? (
          <div className="dm-thread-empty">
            <span className="dm-thread-empty-badge">New conversation</span>
            <h3 className="dm-thread-empty-title">Say hi to {otherUser.name}</h3>
            <p className="dm-thread-empty-copy">Start with a quick intro, question, or follow-up. Your first message sets the tone.</p>
          </div>
        ) : (
          messages.map((msg, index) => {
            const showDayDivider =
              index === 0 ||
              !isSameDay(new Date(messages[index - 1].createdAt), new Date(msg.createdAt));

            return (
              <React.Fragment key={msg.id}>
                {showDayDivider ? (
                  <div className="dm-day-divider">
                    <span>{formatDayLabel(msg.createdAt)}</span>
                  </div>
                ) : null}

                <div className={`dm-msg-bubble-wrapper ${msg.isMine ? 'mine' : 'theirs'}`}>
                  <div className={`dm-msg-bubble ${msg.isMine ? 'mine' : 'theirs'}`}>
                    <p className="dm-msg-content">{msg.content}</p>
                  </div>
                  <span className="dm-msg-time">
                    {formatMessageTime(msg.createdAt)}
                  </span>
                </div>
              </React.Fragment>
            );
          })
        )}
        <div ref={bottomRef} />
      </div>

      <div className="dm-chat-input-area">
        {sendError ? (
          <div className="dm-thread-error" role="status">
            {sendError}
          </div>
        ) : null}

        <form onSubmit={handleSend} className="dm-chat-composer">
          <div className="dm-chat-input-wrapper">
            <textarea
              ref={textareaRef}
              value={newMessage}
              onChange={(e) => setNewMessage(e.target.value)}
              onKeyDown={(e) => {
                if (e.key === 'Enter' && !e.shiftKey) {
                  e.preventDefault();
                  handleSend();
                }
              }}
              placeholder={`Message ${otherUser.name}`}
              className="dm-chat-input"
              rows={1}
            />
          </div>
          
          <button
            type="submit"
            disabled={!newMessage.trim() || isSending}
            className="dm-chat-send-btn"
            aria-label="Send message"
          >
            {isSending ? <div className="dm-spinner dm-spinner-sm"></div> : <Send size={18} />}
          </button>
        </form>

        <div className="dm-composer-meta">
          <span>Press Enter to send and Shift+Enter for a new line.</span>
        </div>
      </div>
    </div>
  );
}
