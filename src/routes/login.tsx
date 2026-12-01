import { createFileRoute } from '@tanstack/react-router';
import { AuthPage } from '@/components/placement/auth';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/login')({ head: () => pageHead('Login', 'Access your student, admin, or recruiter placement portal with sample data.'), component: AuthPage });
