'use client';

import { useRef, useEffect, useState, useCallback } from 'react';
import Hls from 'hls.js';

interface VideoPlayerProps {
  playbackUrl: string;
  thumbnailUrl?: string | null;
  shouldPlay: boolean;
  onWatchProgress?: (durationMs: number) => void;
}

export default function VideoPlayer({ playbackUrl, thumbnailUrl, shouldPlay, onWatchProgress }: VideoPlayerProps) {
  const videoRef = useRef<HTMLVideoElement>(null);
  const hlsRef = useRef<Hls | null>(null);
  const watchStartRef = useRef(0);
  const [isInitialized, setIsInitialized] = useState(false);
  const [isPaused, setIsPaused] = useState(false);
  const [progress, setProgress] = useState(0);

  // Initialize HLS player
  useEffect(() => {
    const video = videoRef.current;
    if (!video) return;

    if (Hls.isSupported()) {
      const hls = new Hls({
        enableWorker: true,
        lowLatencyMode: true,
        maxBufferLength: 10,
        maxMaxBufferLength: 30,
      });
      hls.loadSource(playbackUrl);
      hls.attachMedia(video);
      hls.on(Hls.Events.MANIFEST_PARSED, () => {
        setIsInitialized(true);
      });
      hlsRef.current = hls;

      return () => {
        hls.destroy();
        hlsRef.current = null;
      };
    } else if (video.canPlayType('application/vnd.apple.mpegurl')) {
      // Safari native HLS support
      video.src = playbackUrl;
      video.addEventListener('loadedmetadata', () => setIsInitialized(true));
      return () => {
        video.src = '';
      };
    }
  }, [playbackUrl]);

  // Play/Pause based on shouldPlay prop
  useEffect(() => {
    const video = videoRef.current;
    if (!video || !isInitialized) return;

    if (shouldPlay && !isPaused) {
      video.play().catch(() => {});
      watchStartRef.current = Date.now();
    } else {
      reportWatch();
      video.pause();
    }
  }, [shouldPlay, isInitialized, isPaused]);

  // Progress tracking
  useEffect(() => {
    const video = videoRef.current;
    if (!video) return;

    const onTimeUpdate = () => {
      if (video.duration) {
        setProgress((video.currentTime / video.duration) * 100);
      }
    };
    video.addEventListener('timeupdate', onTimeUpdate);
    return () => video.removeEventListener('timeupdate', onTimeUpdate);
  }, []);

  const reportWatch = useCallback(() => {
    if (watchStartRef.current > 0 && onWatchProgress) {
      const duration = Date.now() - watchStartRef.current;
      onWatchProgress(duration);
      watchStartRef.current = 0;
    }
  }, [onWatchProgress]);

  const togglePlayPause = () => {
    const video = videoRef.current;
    if (!video) return;

    if (video.paused) {
      video.play().catch(() => {});
      setIsPaused(false);
    } else {
      video.pause();
      setIsPaused(true);
    }
  };

  return (
    <div className="video-player-container" onClick={togglePlayPause}>
      {!isInitialized && (
        <div className="shimmer" style={{
          position: 'absolute',
          inset: 0,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
        }}>
          {thumbnailUrl && (
            <img
              src={thumbnailUrl}
              alt=""
              style={{ width: '100%', height: '100%', objectFit: 'cover', opacity: 0.5 }}
            />
          )}
        </div>
      )}

      <video
        ref={videoRef}
        loop
        muted={false}
        playsInline
        poster={thumbnailUrl || undefined}
        style={{ opacity: isInitialized ? 1 : 0 }}
      />

      {isPaused && (
        <div className="video-pause-overlay" style={{ position: 'absolute', inset: 0 }}>
          <div className="video-pause-icon">▶</div>
        </div>
      )}

      {isInitialized && (
        <div className="video-progress-bar">
          <div className="video-progress-fill" style={{ width: `${progress}%` }} />
        </div>
      )}
    </div>
  );
}
