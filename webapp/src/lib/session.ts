'use client';

import { v4 as uuidv4 } from 'uuid';
import { supabase } from './supabase';

const SESSION_KEY = 'guest_session_id';

export class GuestSessionService {
  private sessionId: string = '';

  get id(): string {
    return this.sessionId;
  }

  get hasSession(): boolean {
    return this.sessionId.length > 0;
  }

  async init(): Promise<void> {
    if (typeof window === 'undefined') return;

    let stored = localStorage.getItem(SESSION_KEY);

    if (!stored) {
      stored = uuidv4();
      localStorage.setItem(SESSION_KEY, stored);

      // Register in Supabase
      try {
        await supabase.from('guest_sessions').upsert({
          id: stored,
          device_id: stored,
        });
      } catch (e) {
        console.warn('GuestSession: Failed to register:', e);
      }
    } else {
      // Update last active
      try {
        await supabase
          .from('guest_sessions')
          .update({ last_active_at: new Date().toISOString() })
          .eq('id', stored);
      } catch (e) {
        console.warn('GuestSession: Failed to update last_active:', e);
      }
    }

    this.sessionId = stored;
  }
}

// Singleton
let instance: GuestSessionService | null = null;

export function getSessionService(): GuestSessionService {
  if (!instance) {
    instance = new GuestSessionService();
  }
  return instance;
}
