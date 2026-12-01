import { createContext, useContext, useEffect, useState, type ReactNode } from 'react';
import type { Session, User } from '@supabase/supabase-js';
import { supabase, type AppRole, type Profile, type StudentDetails } from './supabase';
import type { Company } from './supabase';

type AuthState = {
  session: Session | null;
  user: User | null;
  profile: Profile | null;
  studentDetails: StudentDetails | null;
  company: Company | null;
  loading: boolean;
  refreshProfile: () => Promise<void>;
  signOut: () => Promise<void>;
};

const AuthContext = createContext<AuthState | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Session | null>(null);
  const [profile, setProfile] = useState<Profile | null>(null);
  const [studentDetails, setStudentDetails] = useState<StudentDetails | null>(null);
  const [company, setCompany] = useState<Company | null>(null);
  const [loading, setLoading] = useState(true);

  const loadProfile = async (userId: string) => {
    const { data } = await supabase.from('profiles').select('*').eq('id', userId).maybeSingle();
    setProfile(data as Profile | null);
    if (data?.role === 'student') {
      const { data: details } = await supabase
        .from('student_details')
        .select('*')
        .eq('user_id', userId)
        .maybeSingle();
      setStudentDetails(details as StudentDetails | null);
    } else {
      setStudentDetails(null);
    }
    if (data?.company_id) {
      const { data: co } = await supabase.from('companies').select('*').eq('id', data.company_id).maybeSingle();
      setCompany(co as Company | null);
    } else {
      setCompany(null);
    }
  };

  const refreshProfile = async () => {
    if (session?.user) await loadProfile(session.user.id);
  };

  useEffect(() => {
    supabase.auth.getSession().then(({ data }) => {
      setSession(data.session);
      if (data.session?.user) loadProfile(data.session.user.id);
      else setLoading(false);
    });

    const { data: sub } = supabase.auth.onAuthStateChange((event, nextSession) => {
      setSession(nextSession);
      if (nextSession?.user) {
        (async () => {
          await loadProfile(nextSession.user.id);
          setLoading(false);
        })();
      } else {
        setProfile(null);
        setStudentDetails(null);
        setCompany(null);
        setLoading(false);
      }
    });

    return () => sub.subscription.unsubscribe();
  }, []);

  const signOut = async () => {
    await supabase.auth.signOut();
    setProfile(null);
    setStudentDetails(null);
    setCompany(null);
  };

  return (
    <AuthContext.Provider value={{ session, user: session?.user ?? null, profile, studentDetails, company, loading, refreshProfile, signOut }}>
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used inside AuthProvider');
  return ctx;
}

export function dashboardPathForRole(role: AppRole | undefined): string {
  if (role === 'admin') return '/admin';
  if (role === 'recruiter') return '/recruiter';
  return '/dashboard';
}
