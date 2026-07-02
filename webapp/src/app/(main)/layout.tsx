'use client';

import { useState, useEffect } from 'react';
import { usePathname, useRouter } from 'next/navigation';
import { getSessionService } from '@/lib/session';

export default function MainLayout({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const router = useRouter();
  const [sessionReady, setSessionReady] = useState(false);

  useEffect(() => {
    const session = getSessionService();
    if (!session.hasSession) {
      session.init().then(() => setSessionReady(true));
    } else {
      setSessionReady(true);
    }
  }, []);

  const navItems = [
    { path: '/home', icon: '🏠', label: 'Home' },
    { path: '/home?tab=explore', icon: '🔍', label: 'Explore', matchPath: '/home' },
    { path: '/messages', icon: '✉️', label: 'Messages' },
    { path: '/account', icon: '👤', label: 'Account' },
  ];

  const sideNavItems = [
    { path: '/home', icon: '🏠', label: 'Home' },
    { path: '/messages', icon: '✉️', label: 'Messages' },
    { path: '/account', icon: '👤', label: 'Account' },
  ];

  const currentPath = pathname;

  if (!sessionReady) {
    return (
      <div className="splash-screen">
        <div className="splash-loader" />
      </div>
    );
  }

  return (
    <div className="app-layout">
      {/* Desktop Sidebar — Icon Only */}
      <aside className="sidebar">
        <div className="sidebar-brand">
          <img src="/logo.png" alt="CaffeinaTv" className="sidebar-brand-logo" />
        </div>
        <nav className="sidebar-nav">
          {sideNavItems.map((item) => (
            <a
              key={item.path}
              className={currentPath.startsWith(item.path) ? 'active' : ''}
              onClick={() => router.push(item.path)}
            >
              <span className="nav-icon">{item.icon}</span>
              {item.label}
            </a>
          ))}
        </nav>
        <div className="sidebar-footer">
          <span className="dot" />
        </div>
      </aside>

      {/* Main Content */}
      <div className="main-content">
        {children}
      </div>

      {/* Mobile Bottom Nav */}
      <nav className="bottom-nav">
        <div className="bottom-nav-items">
          {navItems.map((item) => (
            <button
              key={item.path}
              className={`bottom-nav-item ${currentPath.startsWith(item.matchPath ?? item.path) ? 'active' : ''}`}
              onClick={() => router.push(item.path)}
            >
              <span className="nav-icon">{item.icon}</span>
              <span className="nav-label">{item.label}</span>
            </button>
          ))}
        </div>
      </nav>
    </div>
  );
}
