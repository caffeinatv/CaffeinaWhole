'use client';

import React, { createContext, useContext, useEffect, useState, useCallback } from 'react';
import { supabase } from './supabase';
import type { User } from '@supabase/supabase-js';

interface AuthContextType {
  user: User | null;
  isLoggedIn: boolean;
  displayName: string | null;
  email: string | null;
  loading: boolean;
  signInWithApple: () => Promise<void>;
  signOut: () => Promise<void>;
  migrateGuestData: (sessionId: string) => Promise<void>;
}

const AuthContext = createContext<AuthContextType>({
  user: null,
  isLoggedIn: false,
  displayName: null,
  email: null,
  loading: true,
  signInWithApple: async () => {},
  signOut: async () => {},
  migrateGuestData: async () => {},
});

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = useState<User | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    // Get initial session
    supabase.auth.getSession().then(({ data: { session } }) => {
      setUser(session?.user ?? null);
      setLoading(false);
    });

    // Listen for changes
    const { data: { subscription } } = supabase.auth.onAuthStateChange((_event, session) => {
      setUser(session?.user ?? null);
    });

    return () => subscription.unsubscribe();
  }, []);

  const signInWithApple = useCallback(async () => {
    const { error } = await supabase.auth.signInWithOAuth({
      provider: 'apple',
      options: {
        redirectTo: typeof window !== 'undefined' ? `${window.location.origin}/auth/callback` : undefined,
      },
    });
    if (error) throw error;
  }, []);

  const signOut = useCallback(async () => {
    await supabase.auth.signOut();
  }, []);

  const migrateGuestData = useCallback(async (sessionId: string) => {
    if (!user) return;
    try {
      await supabase.rpc('migrate_guest_to_user', {
        p_session_id: sessionId,
        p_user_id: user.id,
      });
    } catch (e) {
      console.warn('AuthService: Migration failed (non-critical):', e);
    }
  }, [user]);

  const displayName = user?.user_metadata?.full_name ?? user?.user_metadata?.given_name ?? user?.email ?? null;
  const email = user?.email ?? null;

  return (
    <AuthContext.Provider
      value={{
        user,
        isLoggedIn: !!user,
        displayName,
        email,
        loading,
        signInWithApple,
        signOut,
        migrateGuestData,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  return useContext(AuthContext);
}
