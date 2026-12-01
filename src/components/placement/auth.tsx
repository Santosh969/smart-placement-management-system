import { useState, type FormEvent } from 'react';
import { Link, useNavigate } from '@tanstack/react-router';
import { ArrowRight, GraduationCap, Eye, EyeOff, Loader2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { PublicLayout } from './public';
import { supabase } from '@/lib/supabase';
import { dashboardPathForRole, useAuth } from '@/lib/auth';
import { toast } from 'sonner';
import campus from '@/assets/campus-careers.jpg';

type Mode = 'student' | 'recruiter';

export function AuthPage({ register = false }: { register?: boolean }) {
  const { profile } = useAuth();
  const navigate = useNavigate();
  const [mode, setMode] = useState<Mode>(register ? 'student' : profile?.role === 'recruiter' ? 'recruiter' : 'student');
  const [showPassword, setShowPassword] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [formError, setFormError] = useState<string | null>(null);

  const submit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setFormError(null);
    setSubmitting(true);
    const data = new FormData(e.currentTarget);
    const email = String(data.get('email') ?? '').trim();
    const password = String(data.get('password') ?? '');

    try {
      if (register) {
        const full_name = String(data.get('name') ?? '').trim();
        if (!full_name) throw new Error('Please enter your full name.');
        const meta: Record<string, string> = { full_name, role: mode };

        if (mode === 'student') {
          const enrollment_no = String(data.get('enrollment_no') ?? '').trim();
          const department = String(data.get('department') ?? '').trim();
          const course = String(data.get('course') ?? '').trim();
          const graduation_year = String(data.get('graduation_year') ?? '').trim();
          if (!enrollment_no) throw new Error('Please enter your enrollment number.');
          if (!department) throw new Error('Please select your department.');
          if (!course) throw new Error('Please select your course.');
          if (!graduation_year) throw new Error('Please select your graduation year.');
          Object.assign(meta, { enrollment_no, department, course, graduation_year });
        } else {
          const company_name = String(data.get('company_name') ?? '').trim();
          if (!company_name) throw new Error('Please enter your company name.');
          meta.company_name = company_name;
          meta.designation = String(data.get('designation') ?? '').trim();
        }

        const { error } = await supabase.auth.signUp({ email, password, options: { data: meta } });
        if (error) throw error;
        toast.success('Account created! Welcome to Smart Placement.');
        navigate({ to: mode === 'recruiter' ? '/recruiter' : '/dashboard' });
      } else {
        const { data: result, error } = await supabase.auth.signInWithPassword({ email, password });
        if (error) throw error;
        const role = (result.user?.user_metadata?.role as string) ?? 'student';
        toast.success('Signed in successfully.');
        navigate({ to: dashboardPathForRole(role as 'student' | 'admin' | 'recruiter') });
      }
    } catch (err) {
      const message = err instanceof Error ? err.message : 'Something went wrong. Please try again.';
      setFormError(message);
      toast.error(message);
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <PublicLayout>
      <main className="auth-layout">
        <div className="auth-visual">
          <img src={campus} width={1600} height={912} alt="Future graduates on campus" />
          <div className="auth-visual-content">
            <GraduationCap size={38} className="mb-6" />
            <h2>Big ambitions.<br />Brighter futures.</h2>
            <p>Your next opportunity is closer than you think. Let’s make it happen, together.</p>
            <span className="badge mt-8">Campus recruitment · 2026–27</span>
          </div>
        </div>
        <div className="auth-form-wrap">
          <form className="auth-form" onSubmit={submit}>
            <span className="eyebrow mb-4">{register ? 'Join your campus community' : 'Your campus. Your opportunities.'}</span>
            <h1>{register ? 'Create your account' : 'Welcome back.'}</h1>
            <p>{register ? 'Start your journey towards a career you’ll love.' : 'Sign in to continue your placement journey.'}</p>

            {register ? (
              <div className="role-tabs" aria-label="Select your account type">
                <Button type="button" variant="ghost" aria-pressed={mode === 'student'} onClick={() => setMode('student')}>Student</Button>
                <Button type="button" variant="ghost" aria-pressed={mode === 'recruiter'} onClick={() => setMode('recruiter')}>Recruiter</Button>
              </div>
            ) : (
              <p className="text-xs text-muted-foreground -mt-2">Student, recruiter, and admin accounts all sign in here.</p>
            )}

            {register && (
              <div className="field">
                <label htmlFor="name">Full name</label>
                <input className="field-input" id="name" name="name" placeholder="Your full name" autoComplete="name" required />
              </div>
            )}
            <div className="field">
              <label htmlFor="email">Email address</label>
              <input className="field-input" type="email" id="email" name="email" placeholder="you@college.edu" autoComplete="email" required />
            </div>

            {register && mode === 'student' && (
              <>
                <div className="field">
                  <label htmlFor="enrollment_no">Enrollment number</label>
                  <input className="field-input" id="enrollment_no" name="enrollment_no" placeholder="e.g. SP2023001" required />
                </div>
                <div className="grid grid-cols-2 gap-4">
                  <div className="field">
                    <label htmlFor="department">Department</label>
                    <select className="field-input" id="department" name="department" required defaultValue="Computer Science">
                      {['Computer Science', 'Information Technology', 'Electronics', 'Electrical', 'Mechanical', 'Civil'].map(d => <option key={d}>{d}</option>)}
                    </select>
                  </div>
                  <div className="field">
                    <label htmlFor="course">Course</label>
                    <select className="field-input" id="course" name="course" required defaultValue="B.Tech">
                      {['B.Tech', 'M.Tech', 'B.Sc', 'M.Sc'].map(c => <option key={c}>{c}</option>)}
                    </select>
                  </div>
                </div>
                <div className="field">
                  <label htmlFor="graduation_year">Graduation year</label>
                  <select className="field-input" id="graduation_year" name="graduation_year" required defaultValue="2027">
                    {['2026', '2027', '2028', '2029'].map(y => <option key={y}>{y}</option>)}
                  </select>
                </div>
              </>
            )}

            {register && mode === 'recruiter' && (
              <>
                <div className="field">
                  <label htmlFor="company_name">Company name</label>
                  <input className="field-input" id="company_name" name="company_name" placeholder="e.g. Microsoft" required />
                </div>
                <div className="field">
                  <label htmlFor="designation">Designation</label>
                  <input className="field-input" id="designation" name="designation" placeholder="e.g. Campus Recruiter" />
                </div>
              </>
            )}

            <div className="field">
              <label htmlFor="password">Password</label>
              <div className="relative">
                <input
                  className="field-input pr-11"
                  type={showPassword ? 'text' : 'password'}
                  id="password"
                  name="password"
                  placeholder={register ? 'At least 6 characters' : 'Enter your password'}
                  minLength={6}
                  autoComplete={register ? 'new-password' : 'current-password'}
                  required
                />
                <button
                  type="button"
                  className="absolute right-3 top-1/2 -translate-y-1/2 text-muted-foreground hover:text-foreground"
                  aria-label={showPassword ? 'Hide password' : 'Show password'}
                  onClick={() => setShowPassword(!showPassword)}
                >
                  {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                </button>
              </div>
            </div>

            {formError && (
              <div className="text-sm text-destructive bg-destructive/10 border border-destructive/20 rounded-md px-4 py-3" role="alert">
                {formError}
                {/invalid login/i.test(formError) && (
                  <span className="block mt-1 text-xs">Check your email and password, then try again.</span>
                )}
              </div>
            )}

            {!register && (
              <div className="text-right -mt-2">
                <Link to="/forgot-password" className="text-xs text-primary hover:underline">Forgot password?</Link>
              </div>
            )}

            <Button type="submit" className="w-full h-11" disabled={submitting}>
              {submitting ? <><Loader2 className="animate-spin" /> Please wait…</> : register ? 'Create account' : 'Login'} {!submitting && <ArrowRight />}
            </Button>

            <div className="auth-bottom">
              {register ? 'Already have an account? ' : 'New to Smart Placement? '}
              <Link to={register ? '/login' : '/register'}>{register ? 'Login' : 'Create an account'}</Link>
            </div>
          </form>
        </div>
      </main>
    </PublicLayout>
  );
}
