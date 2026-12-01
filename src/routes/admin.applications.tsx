import { createFileRoute } from '@tanstack/react-router';
import { ApplicationManagement } from '@/components/placement/application-management';
import { pageHead } from '@/lib/page-head';
export const Route = createFileRoute('/admin/applications')({ head: () => pageHead('Manage Applications', 'Review campus candidates and their recruitment progress.'), component: ApplicationManagement });
