import { createFileRoute } from '@tanstack/react-router';
import { LandingPage } from '@/components/placement/public';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/')({ head: () => pageHead('Your Career Starts Here', 'Discover campus jobs, connect with top recruiting companies, and start your career with Smart Placement Management System.'), component: LandingPage });
