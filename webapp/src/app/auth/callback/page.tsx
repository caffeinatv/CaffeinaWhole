'use client';

import { useEffect } from 'react';
import { useRouter } from 'next/navigation';
import { supabase } from '@/lib/supabase';

export default function AuthCallbackPage() {
  const router = useRouter();

  useEffect(() => {
    const handleCallback = async () => {
      // Supabase handles the hash fragment automatically
      const { data: { session }, error } = await supabase.auth.getSession();
      
      if (error) {
        console.error('Auth callback error:', error);
      }
      
      // Redirect to home regardless
      router.replace('/home');
    };

    handleCallback();
  }, [router]);

  return (
    <div className="splash-screen">
      <div className="splash-logo">☕</div>
      <div className="splash-title">Signing in...</div>
      <div className="splash-loader" />
    </div>
  );
}
