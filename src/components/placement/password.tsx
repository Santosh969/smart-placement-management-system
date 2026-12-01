import { useState, type FormEvent } from 'react';
import { Link, useNavigate, useSearch } from '@tanstack/react-router';
import { ArrowRight, Eye, EyeOff, GraduationCap, Loader2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { PublicLayout } from './public';
import { supabase } from '@/lib/supabase';
import { toast } from 'sonner';
import campus from '@/assets/campus-careers.jpg';

export function ForgotPasswordPage() {
  const navigate = useNavigate();
  const [submitting, setSubmitting] = useState(false);
  const [formError, setFormError] = useState<string | null>(null);

  const submit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setFormError(null);
    setSubmitting(true);
    const email = String(new FormData(e.currentTarget).get('email') ?? '').trim();
    try {
      const { error } = await supabase.auth.resetPasswordForEmail(email, {
        redirectTo: `${window.location.origin}/reset-password`,
      });
      if (error) throw error;
      toast.success('Password reset email sent. Check your inbox.');
      navigate({ to: '/login' });
    } catch (err) {
      const message = err instanceof Error ? err.message : 'Could not send the reset email.';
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
            <span className="eyebrow mb-4">Account recovery</span>
            <h1>Reset your password.</h1>
            <p>Enter your account email and we’ll send you a reset link.</p>
            <div className="field">
              <label htmlFor="email">Email address</label>
              <input className="field-input" type="email" id="email" name="email" placeholder="you@college.edu" autoComplete="email" required />
            </div>
            {formError && (
              <div className="text-sm text-destructive bg-destructive/10 border border-destructive/20 rounded-md px-4 py-3" role="alert">{formError}</div>
            )}
            <Button type="submit" className="w-full h-11" disabled={submitting}>
              {submitting ? <><Loader2 className="animate-spin" /> Sending…</> : <>Send reset link <ArrowRight /></>}
            </Button>
            <div className="auth-bottom"><Link to="/login">Back to login</Link></div>
          </form>
        </div>
      </main>
    </PublicLayout>
  );
}

export function ResetPasswordPage() {
  const navigate = useNavigate();
  const [showPassword, setShowPassword] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [formError, setFormError] = useState<string | null>(null);

  const submit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setFormError(null);
    const data = new FormData(e.currentTarget);
    const password = String(data.get('password') ?? '');
    const confirm = String(data.get('confirm') ?? '');
    if (password !== confirm) {
      setFormError('Passwords do not match.');
      return;
    }
    setSubmitting(true);
    try {
      const { error } = await supabase.auth.updateUser({ password });
      if (error) throw error;
      toast.success('Password updated. Please sign in with your new password.');
      await supabase.auth.signOut();
      navigate({ to: '/login' });
    } catch (err) {
      const message = err instanceof Error ? err.message : 'Could not update the password.';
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
            <p>Choose a new password for your account.</p>
            <span className="badge mt-8">Campus recruitment · 2026–27</span>
          </div>
        </div>
        <div className="auth-form-wrap">
          <form className="auth-form" onSubmit={submit}>
            <span className="eyebrow mb-4">Account recovery</span>
            <h1>Choose a new password.</h1>
            <p>Your new password must be at least 6 characters.</p>
            <div className="field">
              <label htmlFor="password">New password</label>
              <div className="relative">
                <input
                  className="field-input pr-11"
                  type={showPassword ? 'text' : 'password'}
                  id="password"
                  name="password"
                  minLength={6}
                  autoComplete="new-password"
                  required
                />
                <button type="button" className="absolute right-3 top-1/2 -translate-y-1/2 text-muted-foreground hover:text-foreground" aria-label={showPassword ? 'Hide password' : 'Show password'} onClick={() => setShowPassword(!showPassword)}>
                  {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                </button>
              </div>
            </div>
            <div className="field">
              <label htmlFor="confirm">Confirm new password</label>
              <input className="field-input" type={showPassword ? 'text' : 'password'} id="confirm" name="confirm" minLength={6} autoComplete="new-password" required />
            </div>
            {formError && (
              <div className="text-sm text-destructive bg-destructive/10 border border-destructive/20 rounded-md px-4 py-3" role="alert">{formError}</div>
            )}
            <Button type="submit" className="w-full h-11" disabled={submitting}>
              {submitting ? <><Loader2 className="animate-spin" /> Updating…</> : <>Update password <ArrowRight /></>}
            </Button>
            <div className="auth-bottom"><Link to="/login">Back to login</Link></div>
          </form>
        </div>
      </main>
    </PublicLayout>
  );
}
