import { createFileRoute } from '@tanstack/react-router';
import { ManageJobs } from '@/components/placement/admin';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/admin/jobs')({ head: () => pageHead('Manage Jobs', 'Create, edit, and remove campus job openings.'), component: ManageJobs });
