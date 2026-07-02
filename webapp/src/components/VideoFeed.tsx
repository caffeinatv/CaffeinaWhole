'use client';

import { useState, useEffect, useRef, useCallback } from 'react';
import { VideoModel } from '@/lib/types';
import VideoCard from './VideoCard';

interface VideoFeedProps {
  videos: VideoModel[];
  sessionId: string;
  onLoadMore?: () => void;
  isTabActive?: boolean;
  emptyMessage?: string;
  emptyIcon?: string;
}

export default function VideoFeed({
  videos,
  sessionId,
  onLoadMore,
  isTabActive = true,
  emptyMessage = 'No videos yet',
  emptyIcon = '▶️',
}: VideoFeedProps) {
  const [currentIndex, setCurrentIndex] = useState(0);
  const containerRef = useRef<HTMLDivElement>(null);
  const observerRef = useRef<IntersectionObserver | null>(null);

  // IntersectionObserver to detect which video is in view
  useEffect(() => {
    const container = containerRef.current;
    if (!container) return;

    observerRef.current = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (entry.isIntersecting && entry.intersectionRatio > 0.5) {
            const idx = Number(entry.target.parentElement?.getAttribute('data-index'));
            if (!isNaN(idx)) {
              setCurrentIndex(idx);
            }
          }
        }
      },
      { root: container, threshold: 0.5 }
    );

    const items = container.querySelectorAll('.video-card-wrapper');
    items.forEach((item) => observerRef.current?.observe(item));

    return () => observerRef.current?.disconnect();
  }, [videos.length]);

  // Auto-load more when near end
  useEffect(() => {
    if (currentIndex >= videos.length - 3 && onLoadMore) {
      onLoadMore();
    }
  }, [currentIndex, videos.length, onLoadMore]);

  if (videos.length === 0) {
    return (
      <div className="page-empty">
        <div className="empty-icon">{emptyIcon}</div>
        <div className="empty-title">{emptyMessage}</div>
        <div className="empty-subtitle">Videos will appear here once available</div>
      </div>
    );
  }

  return (
    <div className="feed-container" ref={containerRef}>
      {videos.map((video, index) => (
        <div key={video.id} data-index={index} style={{ width: '100%' }}>
          <VideoCard
            video={video}
            isActive={index === currentIndex && isTabActive}
            sessionId={sessionId}
          />
        </div>
      ))}
    </div>
  );
}
