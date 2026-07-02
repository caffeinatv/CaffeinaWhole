'use client';

import { useAuth } from '@/lib/auth';
import { getSessionService } from '@/lib/session';

export default function AccountPage() {
  const { user, isLoggedIn, displayName, email, signInWithApple, signOut, migrateGuestData } = useAuth();

  const handleSignIn = async () => {
    try {
      await signInWithApple();
      // After sign in, migrate guest data
      const session = getSessionService();
      if (session.hasSession) {
        await migrateGuestData(session.id);
      }
    } catch (e) {
      const msg = String(e);
      if (!msg.includes('cancel')) {
        console.error('Sign in failed:', e);
      }
    }
  };

  const handleSignOut = async () => {
    if (window.confirm('Sign out? You\'ll continue as a guest. Your data is safe.')) {
      await signOut();
    }
  };

  const getInitials = (name: string | null) => {
    if (!name) return '?';
    const parts = name.trim().split(' ');
    if (parts.length >= 2) return `${parts[0][0]}${parts[parts.length - 1][0]}`.toUpperCase();
    return parts[0][0].toUpperCase();
  };

  if (isLoggedIn) {
    return (
      <div className="account-page">
        <div className="page-title" style={{ alignSelf: 'flex-start', width: '100%', maxWidth: 320, marginBottom: 24, padding: 0 }}>
          Account
        </div>

        <div className="avatar-circle logged-in">
          {getInitials(displayName)}
        </div>

        <div className="account-name">{displayName ?? 'CaffeinaTv User'}</div>
        {email && <div className="account-email">{email}</div>}

        <div style={{ width: '100%', maxWidth: 320 }}>
          <div className="info-tile">
            <span className="info-icon">▶️</span>
            <span className="info-label">App Version</span>
            <span className="info-value">1.0.0</span>
          </div>
          <div className="info-tile">
            <span className="info-icon">ℹ️</span>
            <span className="info-label">About CaffeinaTv</span>
            <span className="info-value">Notizie in 60 secondi</span>
          </div>
        </div>

        <button className="sign-out-btn" onClick={handleSignOut}>
          Sign Out
        </button>
      </div>
    );
  }

  return (
    <div className="account-page">
      <div className="page-title" style={{ alignSelf: 'flex-start', width: '100%', maxWidth: 320, marginBottom: 24, padding: 0 }}>
        Account
      </div>

      <div className="avatar-circle guest">👤</div>

      <div className="account-name">Sign in to unlock</div>
      <div className="account-subtitle">
        Keep your likes, follows, and bookmarks<br />across all your devices
      </div>

      <button className="apple-signin-btn" onClick={handleSignIn}>
        <svg viewBox="0 0 24 24" fill="currentColor">
          <path d="M17.05 20.28c-.98.95-2.05.88-3.08.4-1.09-.5-2.08-.48-3.24 0-1.44.62-2.2.44-3.06-.4C2.79 15.25 3.51 7.59 9.05 7.31c1.35.07 2.29.74 3.08.8 1.18-.24 2.31-.93 3.57-.84 1.51.12 2.65.72 3.4 1.8-3.12 1.87-2.38 5.98.48 7.13-.57 1.5-1.31 2.99-2.54 4.09zM12.03 7.25c-.15-2.23 1.66-4.07 3.74-4.25.29 2.58-2.34 4.5-3.74 4.25z"/>
        </svg>
        Sign in with Apple
      </button>

      <div className="benefits-list">
        <div className="benefit-item">
          <span className="benefit-icon">❤️</span>
          Persistent likes across devices
        </div>
        <div className="benefit-item">
          <span className="benefit-icon">🔖</span>
          Save & bookmark videos
        </div>
        <div className="benefit-item">
          <span className="benefit-icon">#</span>
          Sync followed topics
        </div>
        <div className="benefit-item">
          <span className="benefit-icon">💬</span>
          Comment with your name
        </div>
      </div>
    </div>
  );
}
