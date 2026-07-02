import React, { useState, useEffect } from 'react';
import { X, Search } from 'lucide-react';
import { MessagingService } from '@/lib/services/messaging';
import { useRouter } from 'next/navigation';

interface Props {
  isOpen: boolean;
  onClose: () => void;
  currentUserId: string;
}

export default function NewMessageDialog({ isOpen, onClose, currentUserId }: Props) {
  const [query, setQuery] = useState('');
  const [results, setResults] = useState<{ id: string; display_name: string; avatar_url?: string | null }[]>([]);
  const [isSearching, setIsSearching] = useState(false);
  const [pendingUserId, setPendingUserId] = useState<string | null>(null);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const router = useRouter();

  useEffect(() => {
    if (!isOpen) {
      setTimeout(() => {
        setQuery('');
        setResults([]);
        setPendingUserId(null);
        setErrorMessage(null);
      }, 0);
    }
  }, [isOpen]);

  useEffect(() => {
    if (!isOpen) {
      return;
    }

    const handleEscape = (event: KeyboardEvent) => {
      if (event.key === 'Escape') {
        onClose();
      }
    };

    window.addEventListener('keydown', handleEscape);
    return () => window.removeEventListener('keydown', handleEscape);
  }, [isOpen, onClose]);

  useEffect(() => {
    const searchUsers = async () => {
      if (!query.trim()) {
        setResults([]);
        setErrorMessage(null);
        return;
      }

      setIsSearching(true);
      setErrorMessage(null);
      const service = new MessagingService(currentUserId);
      const users = await service.searchUsers(query);
      setResults(users);
      setIsSearching(false);
    };

    const debounce = setTimeout(searchUsers, 300);
    return () => clearTimeout(debounce);
  }, [query, currentUserId]);

  const handleStartChat = async (otherUserId: string) => {
    setPendingUserId(otherUserId);
    setErrorMessage(null);
    const service = new MessagingService(currentUserId);
    const conversationId = await service.getOrCreateConversation(otherUserId);
    
    if (conversationId) {
      onClose();
      router.push(`/messages/${conversationId}`);
    } else {
      setErrorMessage('We could not start that conversation. Please try again.');
    }

    setPendingUserId(null);
  };

  if (!isOpen) return null;

  return (
    <div className="dm-dialog-overlay" onClick={onClose}>
      <div
        className="dm-dialog"
        onClick={(event) => event.stopPropagation()}
        role="dialog"
        aria-modal="true"
        aria-labelledby="new-message-title"
      >
        <div className="dm-dialog-header">
          <div className="dm-dialog-title-wrap">
            <h2 id="new-message-title" className="dm-dialog-title">New message</h2>
            <p className="dm-dialog-subtitle">Search for a person to start a direct conversation.</p>
          </div>
          <button onClick={onClose} className="dm-dialog-close" aria-label="Close dialog">
            <X size={20} />
          </button>
        </div>

        <div className="dm-dialog-search">
          <div className="dm-search-input-wrap">
            <Search size={16} />
            <input
              type="text"
              placeholder="Search users by display name"
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              className="dm-search-input"
              autoFocus
            />
          </div>
        </div>

        {errorMessage ? (
          <div className="dm-dialog-error" role="status">
            {errorMessage}
          </div>
        ) : null}

        <div className="dm-dialog-results">
          {isSearching ? (
            <div className="dm-loader">
              <div className="dm-spinner"></div>
            </div>
          ) : query.trim() === '' ? (
            <div className="dm-empty">
              <p className="dm-empty-title">Find someone to message</p>
              <p className="dm-empty-subtitle">Type a display name and we’ll show matching profiles here.</p>
            </div>
          ) : results.length === 0 ? (
            <div className="dm-empty">
              <p className="dm-empty-title">No users found</p>
              <p className="dm-empty-subtitle">Try a shorter name or a different spelling.</p>
            </div>
          ) : (
            <div>
              {results.map((user) => (
                <button
                  key={user.id}
                  onClick={() => handleStartChat(user.id)}
                  className="dm-user-item"
                  disabled={pendingUserId === user.id}
                >
                  <div className="dm-avatar dm-avatar-sm">
                    {user.avatar_url ? (
                      <img src={user.avatar_url} alt={user.display_name} />
                    ) : (
                      user.display_name.charAt(0).toUpperCase()
                    )}
                  </div>
                  <div className="dm-user-copy">
                    <span className="dm-user-name">{user.display_name}</span>
                    <span className="dm-user-meta">Start a direct conversation</span>
                  </div>
                  <span className="dm-user-action">
                    {pendingUserId === user.id ? 'Opening...' : 'Chat'}
                  </span>
                </button>
              ))}
            </div>
          )}
        </div>

        <div className="dm-dialog-hint">Press Enter after typing to narrow results faster, or Esc to close.</div>
      </div>
    </div>
  );
}
