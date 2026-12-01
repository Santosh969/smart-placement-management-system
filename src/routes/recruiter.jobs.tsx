import { createFileRoute } from '@tanstack/react-router';
import { ManageJobs } from '@/components/placement/admin';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/recruiter/jobs')({ head: () => pageHead('Posted Jobs', 'Create and manage your campus recruitment openings.'), component: () => <ManageJobs role='Recruiter'/> });
