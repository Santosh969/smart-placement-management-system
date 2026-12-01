import { createFileRoute } from '@tanstack/react-router';
import { AdminDashboard } from '@/components/placement/admin';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/admin/')({ head: () => pageHead('Admin Dashboard', 'Monitor campus placement metrics and department-wise outcomes.'), component: AdminDashboard });
