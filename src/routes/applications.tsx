import { createFileRoute } from '@tanstack/react-router';
import { ApplicationsPage } from '@/components/placement/student';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/applications')({ head: () => pageHead('Application Tracking', 'Track the status and interview details of your job applications.'), component: ApplicationsPage });
