'use client';

import { useEffect, useState } from 'react';
import { supabase } from '@/lib/supabase';

export default function DashboardPage() {
  const [stats, setStats] = useState({ videos: 0, views: 0, likes: 0, comments: 0 });
  const [isLoading, setIsLoading] = useState(true);

  useEffect(() => {
    loadStats();
  }, []);

  const loadStats = async () => {
    try {
      const { count: videoCount } = await supabase.from('videos').select('*', { count: 'exact', head: true });
      const { data: viewData } = await supabase.from('videos').select('view_count, like_count, comment_count');

      let totalViews = 0, totalLikes = 0, totalComments = 0;
      if (viewData) {
        for (const v of viewData) {
          totalViews += v.view_count ?? 0;
          totalLikes += v.like_count ?? 0;
          totalComments += v.comment_count ?? 0;
        }
      }

      setStats({
        videos: videoCount ?? 0,
        views: totalViews,
        likes: totalLikes,
        comments: totalComments,
      });
    } catch (e) {
      console.warn('Dashboard: Failed to load stats:', e);
    }
    setIsLoading(false);
  };

  const formatCount = (n: number) => {
    if (n >= 1000000) return `${(n / 1000000).toFixed(1)}M`;
    if (n >= 1000) return `${(n / 1000).toFixed(1)}K`;
    return n.toLocaleString();
  };

  return (
    <div style={{
      minHeight: '100vh',
      background: 'var(--bg)',
      color: 'var(--text-primary)',
      padding: '40px',
      fontFamily: "'Inter', sans-serif",
      overflow: 'auto',
    }}>
      {/* Header */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 16, marginBottom: 32 }}>
        <div style={{
          width: 44,
          height: 44,
          borderRadius: 12,
          background: 'linear-gradient(135deg, var(--primary), #CC0033)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          fontSize: 20,
          boxShadow: 'var(--shadow-glow)',
        }}>☕</div>
        <div>
          <h1 style={{ fontSize: 24, fontWeight: 800, letterSpacing: -0.5 }}>CaffeinaTv Dashboard</h1>
          <p style={{ fontSize: 14, color: 'var(--text-secondary)', marginTop: 2 }}>Content performance at a glance</p>
        </div>
      </div>

      {/* Stats Grid */}
      {isLoading ? (
        <div className="page-empty" style={{ minHeight: 200 }}>
          <div className="splash-loader" />
        </div>
      ) : (
        <div style={{
          display: 'grid',
          gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))',
          gap: 16,
          marginBottom: 32,
        }}>
          {[
            { label: 'Total Videos', value: formatCount(stats.videos), icon: '🎬', color: 'rgba(99,102,241,0.15)', textColor: '#818cf8' },
            { label: 'Total Views', value: formatCount(stats.views), icon: '👁️', color: 'rgba(16,185,129,0.15)', textColor: '#34d399' },
            { label: 'Total Likes', value: formatCount(stats.likes), icon: '❤️', color: 'rgba(255,45,85,0.15)', textColor: '#ff6b6b' },
            { label: 'Total Comments', value: formatCount(stats.comments), icon: '💬', color: 'rgba(251,191,36,0.15)', textColor: '#fbbf24' },
          ].map((stat) => (
            <div key={stat.label} style={{
              background: 'var(--surface)',
              borderRadius: 16,
              padding: '20px 24px',
              display: 'flex',
              alignItems: 'center',
              gap: 16,
              border: '1px solid var(--divider)',
            }}>
              <div style={{
                width: 48,
                height: 48,
                borderRadius: 14,
                background: stat.color,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                fontSize: 22,
              }}>{stat.icon}</div>
              <div>
                <div style={{ fontSize: 24, fontWeight: 700, color: stat.textColor }}>{stat.value}</div>
                <div style={{ fontSize: 13, color: 'var(--text-secondary)', marginTop: 2 }}>{stat.label}</div>
              </div>
            </div>
          ))}
        </div>
      )}

      {/* Quick Info */}
      <div style={{
        background: 'var(--surface)',
        borderRadius: 16,
        padding: 24,
        border: '1px solid var(--divider)',
      }}>
        <h3 style={{ fontSize: 16, fontWeight: 600, marginBottom: 16 }}>📊 Quick Info</h3>
        <p style={{ fontSize: 14, color: 'var(--text-secondary)', lineHeight: 1.6 }}>
          This is the CaffeinaTv web dashboard. For full admin features (upload, tags, algorithm tuning),
          visit the <a href="/dashboard-admin" style={{ color: 'var(--primary)', textDecoration: 'none' }}>
          dedicated admin dashboard</a> or use the original dashboard interface.
        </p>
        <div style={{ marginTop: 16, display: 'flex', gap: 8 }}>
          <div style={{
            padding: '6px 12px',
            background: 'rgba(52,199,89,0.15)',
            color: 'var(--success)',
            borderRadius: 8,
            fontSize: 12,
            fontWeight: 600,
            display: 'flex',
            alignItems: 'center',
            gap: 6,
          }}>
            <span style={{ width: 6, height: 6, borderRadius: 3, background: 'var(--success)' }} />
            Supabase Connected
          </div>
          <div style={{
            padding: '6px 12px',
            background: 'rgba(99,102,241,0.15)',
            color: '#818cf8',
            borderRadius: 8,
            fontSize: 12,
            fontWeight: 600,
          }}>
            {stats.videos} Videos Published
          </div>
        </div>
      </div>
    </div>
  );
}
