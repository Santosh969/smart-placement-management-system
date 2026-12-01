import { createFileRoute } from '@tanstack/react-router';
import { StudentDashboard } from '@/components/placement/student';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/dashboard')({ head: () => pageHead('Student Dashboard', 'Track your placement eligibility, applications, and recommended jobs.'), component: StudentDashboard });
