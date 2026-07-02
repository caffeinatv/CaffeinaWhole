'use client';

import { useState, useEffect, useRef, useCallback } from 'react';
import { VideoModel } from '@/lib/types';
import { getExploreVideos } from '@/lib/services/video-service';
import VideoCard from './VideoCard';

interface ExploreGridProps {
  sessionId: string;
}

export default function ExploreGrid({ sessionId }: ExploreGridProps) {
  const [videos, setVideos] = useState<VideoModel[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [page, setPage] = useState(0);
  const [isLoadingMore, setIsLoadingMore] = useState(false);
  const [viewerIndex, setViewerIndex] = useState<number | null>(null);
  const scrollRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    loadVideos();
  }, []);

  const loadVideos = async () => {
    const data = await getExploreVideos(20, 0);
    setVideos(data);
    setIsLoading(false);
    setPage(1);
  };

  const loadMore = useCallback(async () => {
    if (isLoadingMore) return;
    setIsLoadingMore(true);

    const data = await getExploreVideos(20, page * 20);
    if (data.length > 0) {
      setVideos((prev) => {
        // Deduplicate by ID
        const existingIds = new Set(prev.map((v) => v.id));
        const newVideos = data.filter((v) => !existingIds.has(v.id));
        return [...prev, ...newVideos];
      });
      setPage((p) => p + 1);
    }

    setIsLoadingMore(false);
  }, [page, isLoadingMore]);

  const handleScroll = useCallback(() => {
    const el = scrollRef.current;
    if (!el) return;
    if (el.scrollHeight - el.scrollTop - el.clientHeight < 300) {
      loadMore();
    }
  }, [loadMore]);

  const formatCount = (count: number) => {
    if (count >= 1000000) return `${(count / 1000000).toFixed(1)}M`;
    if (count >= 1000) return `${(count / 1000).toFixed(1)}K`;
    return count.toString();
  };

  // ─── Fullscreen viewer ──────────────────────────
  if (viewerIndex !== null) {
    return (
      <div style={{ position: 'relative', flex: 1, overflow: 'hidden' }}>
        {/* Back button */}
        <button
          onClick={() => setViewerIndex(null)}
          style={{
            position: 'absolute',
            top: 16,
            left: 16,
            zIndex: 60,
            background: 'rgba(0,0,0,0.5)',
            border: 'none',
            color: 'white',
            width: 40,
            height: 40,
            borderRadius: 20,
            fontSize: 18,
            cursor: 'pointer',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            backdropFilter: 'blur(8px)',
          }}
        >
          ←
        </button>
        <div className="feed-container">
          {videos.slice(viewerIndex).map((video, idx) => (
            <div key={`viewer-${video.id}`} data-index={idx}>
              <VideoCard
                video={video}
                isActive={idx === 0}
                sessionId={sessionId}
              />
            </div>
          ))}
        </div>
      </div>
    );
  }

  // ─── Loading state ──────────────────────────
  if (isLoading) {
    return (
      <div className="page-empty">
        <div className="splash-loader" />
      </div>
    );
  }

  // ─── Empty state ──────────────────────────
  if (videos.length === 0) {
    return (
      <div className="page-empty">
        <div className="empty-icon">🔍</div>
        <div className="empty-title">Nothing to explore yet</div>
      </div>
    );
  }

  // ─── Grid ──────────────────────────
  return (
    <div className="explore-grid" ref={scrollRef} onScroll={handleScroll}>
      {videos.map((video, index) => (
        <div key={`grid-${video.id}`} className="explore-card" onClick={() => setViewerIndex(index)}>
          <img
            src={video.thumbnailUrl || ''}
            alt={video.caption || 'Video'}
            loading="lazy"
            onError={(e) => {
              const img = e.target as HTMLImageElement;
              img.style.background = 'var(--surface)';
              img.style.opacity = '0';
            }}
          />
          <div className="view-count">
            <span>▶</span>
            <span>{formatCount(video.view_count)}</span>
          </div>
        </div>
      ))}
    </div>
  );
}
