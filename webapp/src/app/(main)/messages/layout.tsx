'use client';

import { useAuth } from '@/lib/auth';
import ConversationsList from '@/components/messages/ConversationsList';
import { usePathname } from 'next/navigation';

export default function MessagesLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const { user } = useAuth();
  const pathname = usePathname();
  const isChatOpen = pathname !== '/messages';

  return (
    <div className={`dm-layout ${isChatOpen ? 'dm-layout-chat-open' : ''}`}>
      {/* Sidebar - Conversations List */}
      <div className="dm-sidebar">
        <ConversationsList currentUserId={user?.id || null} />
      </div>

      {/* Main Content Area - Selected Chat */}
      <div className="dm-main">
        {children}
      </div>
    </div>
  );
}
