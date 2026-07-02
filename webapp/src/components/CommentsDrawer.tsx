'use client';

import { useState, useEffect, useRef } from 'react';
import { format } from 'timeago.js';
import { CommentModel } from '@/lib/types';
import { getComments, postComment, reportComment } from '@/lib/services/video-service';
import { useAuth } from '@/lib/auth';

interface CommentsDrawerProps {
  videoId: string;
  sessionId: string;
  onClose: () => void;
  onCommentAdded?: () => void;
}

// Blocked session IDs stored in localStorage (same as Flutter's SharedPreferences)
function getBlockedSessions(): string[] {
  if (typeof window === 'undefined') return [];
  try {
    const stored = localStorage.getItem('blocked_sessions');
    return stored ? JSON.parse(stored) : [];
  } catch {
    return [];
  }
}

function blockSession(sessionId: string) {
  const blocked = getBlockedSessions();
  if (!blocked.includes(sessionId)) {
    blocked.push(sessionId);
    localStorage.setItem('blocked_sessions', JSON.stringify(blocked));
  }
}

export default function CommentsDrawer({ videoId, sessionId, onClose, onCommentAdded }: CommentsDrawerProps) {
  const { user, isLoggedIn, displayName } = useAuth();
  const [comments, setComments] = useState<CommentModel[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [input, setInput] = useState('');
  const [isPosting, setIsPosting] = useState(false);
  const [blockedSessions, setBlockedSessions] = useState<string[]>([]);
  const inputRef = useRef<HTMLInputElement>(null);

  // Load comments + blocked sessions
  useEffect(() => {
    setBlockedSessions(getBlockedSessions());
    (async () => {
      const data = await getComments(videoId);
      setComments(data);
      setIsLoading(false);
    })();
  }, [videoId]);

  // Filter out blocked sessions
  const visibleComments = comments.filter(
    (c) => !c.session_id || !blockedSessions.includes(c.session_id)
  );

  const handlePost = async () => {
    const text = input.trim();
    if (!text || isPosting) return;

    // Content filter (same list as Flutter)
    const blocked = ['kill yourself', 'kys', 'buy followers', 'click here'];
    if (blocked.some((b) => text.toLowerCase().includes(b))) {
      return;
    }

    setIsPosting(true);
    setInput('');

    const comment = await postComment(
      videoId,
      text,
      user?.id ?? null,
      sessionId,
      isLoggedIn ? (displayName ?? 'User') : 'Guest'
    );

    setIsPosting(false);

    if (comment) {
      setComments((prev) => [comment, ...prev]);
      onCommentAdded?.();
    }
  };

  const handleReport = async (comment: CommentModel) => {
    // Confirmation dialog (same as Flutter's AlertDialog)
    const action = window.confirm(
      'Report this comment as objectionable? You can also block this user to hide all their comments.'
    );

    if (!action) return;

    // Report to Supabase
    await reportComment(comment.id, comment.session_id, sessionId);

    // Block the user + hide their comment
    if (comment.session_id) {
      blockSession(comment.session_id);
      setBlockedSessions((prev) => [...prev, comment.session_id!]);
    }

    // Remove from visual list
    setComments((prev) => prev.filter((c) => c.id !== comment.id));
  };

  const handleKeyDown = (e: React.KeyboardEvent) => {
    if (e.key === 'Enter' && !e.shiftKey) {
      e.preventDefault();
      handlePost();
    }
  };

  return (
    <div className="comments-overlay" onClick={onClose}>
      <div className="comments-drawer" onClick={(e) => e.stopPropagation()}>
        <div className="comments-handle" />
        <div className="comments-header">Comments ({visibleComments.length})</div>
        <div style={{ height: 1, background: 'var(--divider)' }} />

        <div className="comments-list">
          {isLoading ? (
            <div className="page-empty" style={{ minHeight: '200px' }}>
              <div className="splash-loader" />
            </div>
          ) : visibleComments.length === 0 ? (
            <div className="page-empty" style={{ minHeight: '200px' }}>
              <div style={{ fontSize: 40 }}>💬</div>
              <div className="empty-title">No comments yet</div>
              <div className="empty-subtitle">Be the first to comment!</div>
            </div>
          ) : (
            visibleComments.map((comment) => (
              <div key={comment.id} className="comment-item">
                <div className="comment-avatar">
                  {comment.display_name?.[0]?.toUpperCase() ?? 'G'}
                </div>
                <div className="comment-content">
                  <div className="comment-meta">
                    <span className="comment-name">{comment.display_name}</span>
                    <span className="comment-time">{format(comment.created_at)}</span>
                  </div>
                  <div className="comment-text">{comment.content}</div>
                </div>
                {/* Show report button for other users' comments (same as Flutter) */}
                {comment.session_id !== sessionId && (
                  <button
                    className="comment-more"
                    onClick={() => handleReport(comment)}
                    title="Report / Block"
                  >
                    ⋮
                  </button>
                )}
              </div>
            ))
          )}
        </div>

        <div className="comments-input">
          <div className="comment-avatar" style={{ background: isLoggedIn ? 'var(--primary)' : 'var(--divider)' }}>
            {isLoggedIn ? (displayName?.[0]?.toUpperCase() ?? '?') : '👤'}
          </div>
          <input
            ref={inputRef}
            type="text"
            placeholder="Add a comment..."
            value={input}
            onChange={(e) => setInput(e.target.value)}
            onKeyDown={handleKeyDown}
            disabled={isPosting}
          />
          <button onClick={handlePost} disabled={!input.trim() || isPosting}>
            {isPosting ? '...' : '➤'}
          </button>
        </div>
      </div>
    </div>
  );
}
