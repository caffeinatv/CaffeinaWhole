'use client';

import { useState, useEffect, useCallback } from 'react';
import { getSessionService } from '@/lib/session';
import { getForYouFeed, getFollowingFeed } from '@/lib/services/feed-engine';
import { hasFollowedTags } from '@/lib/services/tag-service';
import { useAuth } from '@/lib/auth';
import { VideoModel } from '@/lib/types';
import VideoFeed from '@/components/VideoFeed';
import ExploreGrid from '@/components/ExploreGrid';

type TabType = 'following' | 'foryou' | 'explore';

export default function HomePage() {
  const { user } = useAuth();
  const [activeTab, setActiveTab] = useState<TabType>('foryou');
  const [forYouVideos, setForYouVideos] = useState<VideoModel[]>([]);
  const [followingVideos, setFollowingVideos] = useState<VideoModel[]>([]);
  const [hasFollowed, setHasFollowed] = useState(false);
  const [isLoadingFY, setIsLoadingFY] = useState(true);
  const [isLoadingF, setIsLoadingF] = useState(true);
  const [fyPage, setFyPage] = useState(0);
  const [fPage, setFPage] = useState(0);
  const sessionService = getSessionService();

  // Check followed tags
  useEffect(() => {
    if (!sessionService.hasSession) return;
    hasFollowedTags(user?.id ?? null, sessionService.id).then(setHasFollowed);
  }, [user?.id, sessionService.id, sessionService.hasSession]);

  // Load For You feed
  useEffect(() => {
    if (!sessionService.hasSession) return;
    (async () => {
      const videos = await getForYouFeed(sessionService.id, user?.id ?? null, 10, 0);
      setForYouVideos(videos);
      setIsLoadingFY(false);
      setFyPage(1);
    })();
  }, [sessionService.id, sessionService.hasSession, user?.id]);

  // Load Following feed
  useEffect(() => {
    if (!sessionService.hasSession || !hasFollowed) {
      setIsLoadingF(false);
      return;
    }
    (async () => {
      const videos = await getFollowingFeed(sessionService.id, user?.id ?? null, 10, 0);
      setFollowingVideos(videos);
      setIsLoadingF(false);
      setFPage(1);
    })();
  }, [sessionService.id, sessionService.hasSession, hasFollowed, user?.id]);

  const loadMoreFY = useCallback(async () => {
    const videos = await getForYouFeed(sessionService.id, user?.id ?? null, 10, fyPage * 10);
    if (videos.length > 0) {
      setForYouVideos((prev) => [...prev, ...videos]);
      setFyPage((p) => p + 1);
    }
  }, [fyPage, sessionService.id, user?.id]);

  const loadMoreF = useCallback(async () => {
    const videos = await getFollowingFeed(sessionService.id, user?.id ?? null, 10, fPage * 10);
    if (videos.length > 0) {
      setFollowingVideos((prev) => [...prev, ...videos]);
      setFPage((p) => p + 1);
    }
  }, [fPage, sessionService.id, user?.id]);

  const renderContent = () => {
    switch (activeTab) {
      case 'following':
        if (!hasFollowed) {
          return (
            <div className="page-empty">
              <div className="empty-icon" style={{ background: 'var(--surface)' }}>
                <span style={{ fontSize: 32 }}>#</span>
              </div>
              <div className="empty-title">Follow topics you love</div>
              <div className="empty-subtitle">Tap the + on any video to follow its topics</div>
            </div>
          );
        }
        if (isLoadingF) {
          return (
            <div className="page-empty">
              <div className="splash-loader" />
            </div>
          );
        }
        return (
          <VideoFeed
            videos={followingVideos}
            sessionId={sessionService.id}
            onLoadMore={loadMoreF}
            isTabActive={activeTab === 'following'}
            emptyMessage="Follow topics to see videos here"
            emptyIcon="#"
          />
        );

      case 'foryou':
        if (isLoadingFY) {
          return (
            <div className="page-empty">
              <div className="splash-loader" />
            </div>
          );
        }
        return (
          <VideoFeed
            videos={forYouVideos}
            sessionId={sessionService.id}
            onLoadMore={loadMoreFY}
            isTabActive={activeTab === 'foryou'}
          />
        );

      case 'explore':
        return <ExploreGrid sessionId={sessionService.id} />;
    }
  };

  return (
    <div style={{ flex: 1, display: 'flex', flexDirection: 'column', overflow: 'hidden', position: 'relative' }}>
      {/* Top Tabs */}
      <div className="top-tabs">
        <button
          className={activeTab === 'following' ? 'active' : ''}
          onClick={() => setActiveTab('following')}
          style={{ opacity: hasFollowed ? 1 : 0.5 }}
        >
          Following
        </button>
        <button
          className={activeTab === 'foryou' ? 'active' : ''}
          onClick={() => setActiveTab('foryou')}
        >
          For You
        </button>
        <button
          className={activeTab === 'explore' ? 'active' : ''}
          onClick={() => setActiveTab('explore')}
        >
          Explore
        </button>
      </div>

      {/* Tab Content */}
      {renderContent()}
    </div>
  );
}
