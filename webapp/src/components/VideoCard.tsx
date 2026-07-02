'use client';

import { useState, useCallback, useEffect, useRef } from 'react';
import { VideoModel } from '@/lib/types';
import VideoPlayer from './VideoPlayer';
import CommentsDrawer from './CommentsDrawer';
import FollowTagsModal from './FollowTagsModal';
import { useAuth } from '@/lib/auth';
import {
  likeVideo,
  unlikeVideo,
  isVideoLiked,
  isVideoSaved,
  saveVideo as saveVideoApi,
  unsaveVideo as unsaveVideoApi,
  recordView,
} from '@/lib/services/video-service';

interface VideoCardProps {
  video: VideoModel;
  isActive: boolean;
  sessionId: string;
  dataIndex?: number;
}

// Simple toast helper
function showToast(message: string) {
  // Remove existing toast
  const existing = document.getElementById('action-toast');
  if (existing) existing.remove();

  const el = document.createElement('div');
  el.id = 'action-toast';
  el.className = 'toast';
  el.textContent = message;
  document.body.appendChild(el);

  setTimeout(() => {
    el.style.opacity = '0';
    el.style.transition = 'opacity 0.3s ease';
    setTimeout(() => el.remove(), 300);
  }, 2000);
}

export default function VideoCard({ video: initialVideo, isActive, sessionId, dataIndex }: VideoCardProps) {
  const { user, isLoggedIn } = useAuth();
  const [video, setVideo] = useState(initialVideo);
  const [showComments, setShowComments] = useState(false);
  const [showFollowTags, setShowFollowTags] = useState(false);
  const [viewRecorded, setViewRecorded] = useState(false);
  const [heartAnimate, setHeartAnimate] = useState(false);
  const [likeChecked, setLikeChecked] = useState(false);
  const [saveChecked, setSaveChecked] = useState(false);

  // Check like status on mount (once per video)
  useEffect(() => {
    if (likeChecked) return;
    (async () => {
      const liked = await isVideoLiked(video.id, user?.id ?? null, sessionId);
      setVideo((v) => ({ ...v, isLiked: liked }));
      setLikeChecked(true);
    })();
  }, [video.id, user?.id, sessionId, likeChecked]);

  // Check save status on mount (once per video, only if logged in)
  useEffect(() => {
    if (saveChecked || !isLoggedIn || !user) return;
    (async () => {
      const saved = await isVideoSaved(video.id, user.id);
      setVideo((v) => ({ ...v, isSaved: saved }));
      setSaveChecked(true);
    })();
  }, [video.id, user, isLoggedIn, saveChecked]);

  // Record view after 2s of watching (same behavior as Flutter)
  const handleWatchProgress = useCallback((durationMs: number) => {
    if (!viewRecorded && durationMs > 2000) {
      setViewRecorded(true);
      recordView(
        video.id,
        user?.id ?? null,
        sessionId,
        durationMs,
        durationMs > video.duration_seconds * 800
      );
    }
  }, [viewRecorded, video.id, video.duration_seconds, user?.id, sessionId]);

  // ─── LIKE ──────────────────────────────
  const toggleLike = async () => {
    const wasLiked = video.isLiked;

    // Optimistic update
    setVideo((v) => ({
      ...v,
      isLiked: !wasLiked,
      like_count: wasLiked ? v.like_count - 1 : v.like_count + 1,
    }));

    if (!wasLiked) {
      setHeartAnimate(true);
      setTimeout(() => setHeartAnimate(false), 600);
    }

    // Call Supabase
    const success = wasLiked
      ? await unlikeVideo(video.id, user?.id ?? null, sessionId)
      : await likeVideo(video.id, user?.id ?? null, sessionId);

    // Revert on failure
    if (!success) {
      setVideo((v) => ({
        ...v,
        isLiked: wasLiked,
        like_count: wasLiked ? v.like_count + 1 : v.like_count - 1,
      }));
      showToast('Failed to update like');
    }
  };

  // ─── SAVE ──────────────────────────────
  const toggleSave = async () => {
    // Must be logged in (same as Flutter — shows snackbar)
    if (!isLoggedIn || !user) {
      showToast('Login to save videos');
      return;
    }

    const wasSaved = video.isSaved;

    // Optimistic update
    setVideo((v) => ({ ...v, isSaved: !wasSaved }));

    const success = wasSaved
      ? await unsaveVideoApi(video.id, user.id)
      : await saveVideoApi(video.id, user.id);

    if (success) {
      showToast(wasSaved ? 'Video unsaved' : 'Video saved ✓');
    } else {
      // Revert on failure
      setVideo((v) => ({ ...v, isSaved: wasSaved }));
      showToast('Failed to save video');
    }
  };

  // ─── SHARE ─────────────────────────────
  const shareVideo = async () => {
    const shareText = `Check out this video on CaffeinaTv! 🎬\n${video.playbackUrl}`;
    try {
      if (navigator.share) {
        await navigator.share({ text: shareText });
      } else {
        await navigator.clipboard.writeText(shareText);
        showToast('Link copied to clipboard ✓');
      }
    } catch {
      // User cancelled share dialog — do nothing
    }
  };

  const formatCount = (count: number) => {
    if (count >= 1000000) return `${(count / 1000000).toFixed(1)}M`;
    if (count >= 1000) return `${(count / 1000).toFixed(1)}K`;
    return count.toString();
  };

  return (
    <div className="video-card-wrapper" data-index={dataIndex}>
      {/* Reel viewport — constrained to 9:16 on desktop, full-bleed on mobile */}
      <div className="reel-viewport">
        <VideoPlayer
          playbackUrl={video.playbackUrl}
          thumbnailUrl={video.thumbnailUrl}
          shouldPlay={isActive}
          onWatchProgress={handleWatchProgress}
        />

        {/* Gradient overlay */}
        <div className="video-overlay-gradient" />

        {/* Bottom left: Caption + Creator + Tags */}
        <div className="video-info-overlay">
          {video.creator_name && (
            <div className="video-creator">@{video.creator_name}</div>
          )}
          {video.caption && (
            <div className="video-caption">{video.caption}</div>
          )}
          {video.tags.length > 0 && (
            <div className="video-tags">
              {video.tags.map((tag) => (
                <span key={tag} className="video-tag">#{tag}</span>
              ))}
            </div>
          )}
        </div>

        {/* Right side: Action buttons */}
        <div className="action-buttons">
          {/* Follow Tags (+) — matches Flutter's red + button */}
          <button className="action-btn" onClick={() => setShowFollowTags(true)}>
            <span className="action-icon large" style={{ color: 'var(--primary)' }}>⊕</span>
            <span className="action-label">Follow</span>
          </button>

          {/* Like — heart with optimistic update + animation */}
          <button className={`action-btn ${video.isLiked ? 'liked' : ''}`} onClick={toggleLike}>
            <span className={`action-icon ${heartAnimate ? 'heart-animate' : ''}`}>
              {video.isLiked ? '❤️' : '🤍'}
            </span>
            <span className="action-label">{formatCount(video.like_count)}</span>
          </button>

          {/* Comments — opens drawer */}
          <button className="action-btn" onClick={() => setShowComments(true)}>
            <span className="action-icon">💬</span>
            <span className="action-label">{formatCount(video.comment_count)}</span>
          </button>

          {/* Save — auth-required, matches Flutter's bookmark behavior */}
          <button className={`action-btn ${video.isSaved ? 'saved' : ''}`} onClick={toggleSave}>
            <span className="action-icon">{video.isSaved ? '🔖' : '🔗'}</span>
            <span className="action-label">Save</span>
          </button>

          {/* Share — native share or clipboard fallback */}
          <button className="action-btn" onClick={shareVideo}>
            <span className="action-icon">↗</span>
            <span className="action-label">Share</span>
          </button>
        </div>
      </div>

      {/* Comments Drawer — slides up from bottom */}
      {showComments && (
        <CommentsDrawer
          videoId={video.id}
          sessionId={sessionId}
          onClose={() => setShowComments(false)}
          onCommentAdded={() => {
            setVideo((v) => ({ ...v, comment_count: v.comment_count + 1 }));
          }}
        />
      )}

      {/* Follow Tags Modal */}
      {showFollowTags && (
        <FollowTagsModal
          videoTags={video.tags}
          sessionId={sessionId}
          onClose={() => setShowFollowTags(false)}
        />
      )}
    </div>
  );
}
