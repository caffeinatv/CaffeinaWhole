'use client';

import { useState, useEffect } from 'react';
import { TagModel } from '@/lib/types';
import { getAllTags, getFollowedTagIds, followTag, unfollowTag } from '@/lib/services/tag-service';
import { useAuth } from '@/lib/auth';

interface FollowTagsModalProps {
  videoTags: string[];
  sessionId: string;
  onClose: () => void;
}

export default function FollowTagsModal({ videoTags, sessionId, onClose }: FollowTagsModalProps) {
  const { user } = useAuth();
  const [tags, setTags] = useState<TagModel[]>([]);
  const [isLoading, setIsLoading] = useState(true);

  useEffect(() => {
    (async () => {
      const allTags = await getAllTags();
      const followedIds = await getFollowedTagIds(user?.id ?? null, sessionId);
      const followedSet = new Set(followedIds);

      // Filter to video tags or show all
      let displayTags = allTags.filter((t) => videoTags.includes(t.name));
      if (displayTags.length === 0) displayTags = allTags;

      displayTags.forEach((t) => {
        t.isFollowed = followedSet.has(t.id);
      });

      setTags(displayTags);
      setIsLoading(false);
    })();
  }, [videoTags, sessionId, user?.id]);

  const toggleTag = async (tag: TagModel) => {
    if (tag.isFollowed) {
      await unfollowTag(tag.id, user?.id ?? null, sessionId);
    } else {
      await followTag(tag.id, user?.id ?? null, sessionId);
    }
    setTags((prev) =>
      prev.map((t) =>
        t.id === tag.id ? { ...t, isFollowed: !t.isFollowed } : t
      )
    );
  };

  return (
    <div className="modal-overlay" onClick={onClose}>
      <div className="tags-modal" onClick={(e) => e.stopPropagation()}>
        <div className="comments-handle" />
        <div className="comments-header">Follow Topics</div>
        <div style={{ height: 1, background: 'var(--divider)' }} />

        <div className="tags-list">
          {isLoading ? (
            <div className="page-empty" style={{ minHeight: '200px' }}>
              <div className="splash-loader" />
            </div>
          ) : tags.length === 0 ? (
            <div className="page-empty" style={{ minHeight: '200px' }}>
              <div className="empty-subtitle">No tags available</div>
            </div>
          ) : (
            tags.map((tag) => (
              <div key={tag.id} className="tag-item">
                <div className="tag-icon-box">#</div>
                <div className="tag-name">{tag.name}</div>
                <button
                  className={`tag-follow-btn ${tag.isFollowed ? 'following' : 'not-following'}`}
                  onClick={() => toggleTag(tag)}
                >
                  {tag.isFollowed ? 'Following' : 'Follow'}
                </button>
              </div>
            ))
          )}
        </div>
      </div>
    </div>
  );
}
