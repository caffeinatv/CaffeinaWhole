'use client';

import { useState, useEffect } from 'react';
import { useRouter } from 'next/navigation';
import { getSessionService } from '@/lib/session';

export default function SplashPage() {
  const router = useRouter();
  const [opacity, setOpacity] = useState(1);

  useEffect(() => {
    const init = async () => {
      const sessionService = getSessionService();
      await sessionService.init();

      // Minimum splash display
      await new Promise((resolve) => setTimeout(resolve, 1500));

      // Fade out then navigate
      setOpacity(0);
      await new Promise((resolve) => setTimeout(resolve, 400));
      router.replace('/home');
    };

    init();
  }, [router]);

  return (
    <div className="splash-screen" style={{ opacity, transition: 'opacity 0.4s ease' }}>
      <img src="/logo.png" alt="CaffeinaTv" className="splash-logo-img" />
      <div className="splash-title">CaffeinaTv</div>
      <div className="splash-tagline">Notizie in 60 secondi</div>
      <div className="splash-loader" />
    </div>
  );
}
